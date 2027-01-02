//! Where the arrows of day 1's thoughts point, on real days: somebody who at once walks the way an arrow points gets into no
//! street and no alley but the way it means (inbox #3111 in breezy-llama). What leads off there has a thing on each sidewalk,
//! and the straight way to the park, on the inner side of the way's bend, is shut from house to house. It spans the route, what
//! the dawn stands in the streets and when and where each thought comes, so only the whole day can hold it. What is asked is what
//! stands at dawn. With `OLD_SWEEPS=all` a hundred cities are asked.

use super::rig::{self, STEP};
use base::{Cell, CellRect, Rect, TileType, Vec2, tuning};
use facts::map::street_network::Segment;
use facts::{CityNow, EventPlan, Mover, TutorialRoute, WorldMap};
use ports::{LessonRoutes, Told};
use routes::{LaidWalks, routes_for_day};
use std::collections::{BTreeMap, VecDeque};
use the_game::Play;

/// How fine the ground is asked, in px.
const GRAIN: f64 = 8.0;
/// How far an arrow is followed: two streets and the junctions before them.
const FOLLOWED: f64 = 1000.0;
const HER: f64 = tuning::PLAYER_BODY_RADIUS;

/// How much of a street or an alley is shut in the half nearest where she comes to it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
enum Shut {
    Open,
    /// Something on each sidewalk, the road open.
    Sidewalks,
    /// Nobody gets past, on the road either.
    FromHouseToHouse,
}

/// What leads off the walk the way an arrow points.
#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
enum LeadsOff {
    Street {
        junction: usize,
        /// Whether it leaves on the inner side of the way's bend.
        inner: bool,
        shut: Shut,
    },
    Alley(Shut),
    /// The far end of her own street, behind her door: what is to stand there is no matter of the arrows.
    BehindHer,
    Other(String),
}

impl LeadsOff {
    fn is_an_opening(&self) -> bool {
        match self {
            Self::Street { inner, shut, .. } => {
                *shut
                    < if *inner {
                        Shut::FromHouseToHouse
                    } else {
                        Shut::Sidewalks
                    }
            }
            Self::Alley(shut) => *shut < Shut::FromHouseToHouse,
            Self::BehindHer => false,
            Self::Other(_) => true,
        }
    }
}

struct Arrow {
    thought: String,
    at: Vec2,
    way: Cell,
}

/// A dawn of day 1 as it is asked here.
struct AtDawn<'a> {
    city: CityNow<'a>,
    route: &'a TutorialRoute,
    bodies: Vec<&'a EventPlan>,
}

fn first_walk(play: &Play) -> TutorialRoute {
    let walks = LaidWalks::on(play.city().now());
    let walk = rows::DaySpec::for_day(1, play.config().day_length_for(1)).tutorial_walk();
    walks.route_for(walk).expect("the first day's walk").clone()
}

impl<'a> AtDawn<'a> {
    fn of(play: &'a Play, route: &'a TutorialRoute) -> Self {
        let plans = play.day().planned().plan().plans().iter();
        Self {
            city: play.city().now(),
            route,
            bodies: plans
                .filter(|plan| plan.is_placed() && plan.obstructs())
                .collect(),
        }
    }

    fn may_stand(&self, at: Vec2) -> bool {
        let mover = Mover::of(Mover::GROUND | Mover::POSTS | Mover::CLOSED);
        [
            Vec2::ZERO,
            Vec2::new(HER, 0.0),
            Vec2::new(-HER, 0.0),
            Vec2::new(0.0, HER),
            Vec2::new(0.0, -HER),
        ]
        .into_iter()
        .all(|aside| {
            let tile = self.city.world_to_tile(at + aside);
            self.city.in_bounds(tile) && self.city.passable(tile, mover)
        }) && !self.bodies.iter().any(|body| body.keeps_her_off(at))
    }

    /// Whether she gets through `ground` from its end at `from_start` past its middle, without leaving it.
    fn is_a_way_through(&self, ground: CellRect, runs_across: bool, from_start: bool) -> bool {
        let rect = self.city.tile_rect_to_world(ground);
        let (long, wide) = if runs_across {
            (rect.size.x(), rect.size.y())
        } else {
            (rect.size.y(), rect.size.x())
        };
        let (deep, broad) = ((long / GRAIN) as usize, (wide / GRAIN) as usize);
        let place = |(along, across): (usize, usize)| {
            let along = (along as f64 + 0.5) * GRAIN;
            let along = if from_start { along } else { long - along };
            let across = (across as f64 + 0.5) * GRAIN;
            rect.position
                + if runs_across {
                    Vec2::new(along, across)
                } else {
                    Vec2::new(across, along)
                }
        };
        let mut seen = vec![false; deep * broad];
        let mut queue: VecDeque<(usize, usize)> = (0..broad).map(|across| (0, across)).collect();
        while let Some(here) = queue.pop_front() {
            let index = here.0 * broad + here.1;
            if seen[index] || !self.may_stand(place(here)) {
                continue;
            }
            seen[index] = true;
            if here.0 as f64 > deep as f64 * 0.55 {
                return true;
            }
            let (along, across) = here;
            queue.push_back((along + 1, across));
            queue.extend(along.checked_sub(1).map(|back| (back, across)));
            queue.extend(across.checked_sub(1).map(|left| (along, left)));
            queue.extend((across + 1 < broad).then_some((along, across + 1)));
        }
        false
    }

    fn shut_of(&self, ground: CellRect, runs_across: bool, from_start: bool) -> Shut {
        if !self.is_a_way_through(ground, runs_across, from_start) {
            return Shut::FromHouseToHouse;
        }
        let bands = self.city.map.lattice().sidewalk_bands(ground, runs_across);
        let is_open = |band: CellRect| self.is_a_way_through(band, runs_across, from_start);
        if bands.into_iter().any(is_open) {
            Shut::Open
        } else {
            Shut::Sidewalks
        }
    }

    /// The shortest way over the walk's ground from her door into its park, round what stands there, a point every 40 px.
    fn way_to_the_park(&self) -> Vec<Vec2> {
        let (city, route) = (self.city, self.route);
        let cell_of = |at: Vec2| ((at.x() / GRAIN) as i64, (at.y() / GRAIN) as i64);
        let place = |(x, y): (i64, i64)| Vec2::new(x as f64 + 0.5, y as f64 + 0.5) * GRAIN;
        let park = city.tile_rect_to_world(route.found().park_rect).center();
        let start = cell_of(city.map.doorstep_world_position());
        let mut came = BTreeMap::from([(start, start)]);
        let mut queue = VecDeque::from([start]);
        while let Some(here) = queue.pop_front() {
            if place(here).distance_to(park) < 200.0 {
                let way = std::iter::successors(Some(here), |at| {
                    came.get(at).copied().filter(|from| from != at)
                });
                let mut way: Vec<Vec2> = way.map(place).collect();
                way.reverse();
                return way.into_iter().skip(4).step_by(5).collect();
            }
            for (x, y) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                let next = (here.0 + x, here.1 + y);
                let tile = city.world_to_tile(place(next));
                if came.contains_key(&next)
                    || !(route.runs_over(tile) || route.has_in_its_park(city, tile))
                    || !self.may_stand(place(next))
                {
                    continue;
                }
                came.insert(next, here);
                queue.push_back(next);
            }
        }
        panic!("no way to the park at dawn")
    }

    /// What leads off the walk along `way` from `from`, where something does before a house. What stands on the walk
    /// itself is gone round.
    fn leads_off(&self, from: Vec2, way: Cell) -> Option<LeadsOff> {
        let (city, route) = (self.city, self.route);
        let mut was_on_it = false;
        let mut gone = GRAIN;
        while gone < FOLLOWED {
            let at = from + way.to_vec2() * gone;
            gone += GRAIN;
            let tile = city.world_to_tile(at);
            if !city.is_walkable(tile) || route.has_in_its_park(city, tile) {
                return None;
            }
            if route.runs_over(tile) {
                was_on_it = true;
            } else if was_on_it && self.is_behind_her(at) {
                return Some(LeadsOff::BehindHer);
            } else if was_on_it {
                return Some(self.off_the_walk(tile, way));
            }
        }
        None
    }

    fn off_the_walk(&self, tile: Cell, way: Cell) -> LeadsOff {
        let map = self.city.map;
        let from_start = way.x + way.y > 0;
        let on_the_walk = self.route.junctions();
        if let Some(street) = map.street_network().segment_containing(tile) {
            let ends = if from_start {
                [street.a(), street.b()]
            } else {
                [street.b(), street.a()]
            };
            // Along a street she comes to its nearer end; across one, it is a street she is on already.
            let is_along = street.is_horizontal() == (way.x != 0);
            let near = ends.into_iter().take(if is_along { 1 } else { 2 });
            let found = near
                .filter_map(|end| Some((end, on_the_walk.iter().position(|one| *one == end)?)))
                .next();
            if let Some((junction, index)) = found {
                let leads = street.other_end(junction) - junction;
                return LeadsOff::Street {
                    junction: index,
                    inner: self.is_inner(index, leads),
                    shut: self.shut_of(
                        street.tile_rect(),
                        street.is_horizontal(),
                        junction == street.a(),
                    ),
                };
            }
        }
        let alley = map.alley_lots().iter().find(|lot| lot.has_cell(tile));
        match alley {
            Some(lot) if self.city.tile_at(tile) == TileType::Alley => {
                let is_a_way = self.is_a_way_through(*lot, lot.size.x > lot.size.y, from_start);
                LeadsOff::Alley(if is_a_way {
                    Shut::Open
                } else {
                    Shut::FromHouseToHouse
                })
            }
            _ => LeadsOff::Other(format!("{:?}", self.city.tile_at(tile))),
        }
    }

    /// Whether `at` lies past the end of her own street the walk does not go to.
    fn is_behind_her(&self, at: Vec2) -> bool {
        let network = self.city.map.street_network();
        let home = network
            .by_key(self.route.doorstep_street())
            .expect("her street");
        let ground = self.city.tile_rect_to_world(home.tile_rect());
        let came = self.route.bend().expect("the first walk turns").came_by();
        let is_abreast = (ground.position.y()..ground.end().y()).contains(&at.y());
        is_abreast
            && if came.x > 0 {
                at.x() < ground.position.x()
            } else {
                at.x() > ground.end().x()
            }
    }

    /// Whether what leaves the walk's junction `index` along `way` leaves it on the side the walk turns to.
    fn is_inner(&self, index: usize, way: Cell) -> bool {
        let turned = |from: Cell, to: Cell| (from.x * to.y - from.y * to.x).signum();
        let bend = self.route.bend().expect("the first walk turns");
        let came = if index == 0 {
            bend.came_by()
        } else {
            let on_the_walk = self.route.junctions();
            on_the_walk[index] - on_the_walk[index - 1]
        };
        turned(came, way) == turned(bend.came_by(), bend.way_on())
    }
}

/// The arrows told in the last step.
fn arrows_told(play: &Play, into: &mut Vec<Arrow>) {
    let her = rig::her(play);
    into.extend(play.told().iter().filter_map(|told| match told {
        Told::ThoughtPutUp(thought) if thought.arrow != Cell::ZERO => Some(Arrow {
            thought: thought.hint.to_string(),
            at: her,
            way: thought.arrow,
        }),
        _ => None,
    }));
}

/// Along `points`, one after another, going round what is in the way as well as a simple walker can, for `seconds` at the most.
fn walk_along(seed: i64, points: &[Vec2], seconds: f64) -> Vec<Arrow> {
    let mut play = rig::play(seed, seed, "day=1&invincible");
    let mut arrows = Vec::new();
    let mut points = points.iter();
    let mut to = points.next();
    let (mut stood, mut was) = (0.0, rig::her(&play));
    for _ in 0..(seconds / STEP) as u32 {
        let her = rig::her(&play);
        while to.is_some_and(|to| her.distance_to(*to) < 8.0) {
            to = points.next();
        }
        let way = to.map_or(Vec2::ZERO, |to| (*to - her).normalized());
        // Held up by somebody, she goes aside for a moment.
        let is_held = stood > 0.7;
        let heads = if is_held { way.orthogonal() } else { way };
        rig::step(&mut play, heads, false);
        arrows_told(&play, &mut arrows);
        let now = rig::her(&play);
        stood = if is_held || now.distance_to(was) >= 0.5 {
            0.0
        } else {
            stood + STEP
        };
        was = now;
    }
    arrows
}

/// The walks a first-time player may take, each as the points it goes by and the seconds it is given: along the whole way round
/// all that stands on it, along it on the sidewalk she comes to each street by, straight on where the way turns on either
/// sidewalk, and round the first corner straight at the park; and none, before her door.
fn walks(dawn: &AtDawn<'_>) -> Vec<(Vec<Vec2>, f64)> {
    let (city, route) = (dawn.city, dawn.route);
    let map = city.map;
    let bend = route.bend().expect("the first walk turns");
    let (came, on) = (bend.came_by().to_vec2(), bend.way_on().to_vec2());
    let at = route.junctions();
    let boxes: Vec<Rect> = at
        .iter()
        .map(|at| city.tile_rect_to_world(map.lattice().box_rect(*at)))
        .collect();
    let door = map.doorstep_world_position();
    let lines = [0, 1].map(|side| city.tile_rect_to_world(bend.corners[side]).center().y());
    let own = if (door.y() - lines[0]).abs() < (door.y() - lines[1]).abs() {
        0
    } else {
        1
    };
    let sent = lines[1 - own];
    let before_the_truck = boxes[0].center().x() + came.x() * boxes[0].size.x() * 0.4;
    let far = boxes[1].center().x() + came.x() * 500.0;
    let crosses = [
        Vec2::new(before_the_truck, lines[own]),
        Vec2::new(before_the_truck, sent),
    ];
    let straight_on = |line: f64| {
        let mut points = crosses.to_vec();
        points.push(Vec2::new(boxes[1].center().x() - came.x() * 160.0, sent));
        points.push(Vec2::new(boxes[1].center().x() - came.x() * 100.0, line));
        points.push(Vec2::new(far, line));
        points
    };
    let mut on_her_side = crosses.to_vec();
    // On each street past the bend she keeps to the line of the walk.
    let network = map.street_network();
    let middle_of = |street: usize| {
        let segment = network
            .by_key(route.lesson_streets()[street])
            .expect("a street of the walk");
        city.tile_rect_to_world(route.line_sidewalk(segment))
            .center()
    };
    let mut line = sent;
    let corners = boxes.iter().enumerate();
    for (street, corner) in corners.take(route.lesson_streets().len()).skip(1) {
        let next = middle_of(street).x();
        let arrives = corner.center().y() - on.y() * corner.size.y() * 0.35;
        if street > 1 {
            line = arrives;
        }
        let before = on_her_side.last().expect("she has set off").x();
        // The sidewalk she comes by first, as somebody does who has not yet seen what stands on it.
        let far_side = {
            let segment = network
                .by_key(route.lesson_streets()[street])
                .expect("a street of the walk");
            city.tile_rect_to_world(route.far_sidewalk(segment))
                .center()
                .x()
        };
        let comes_by = if street == 1 { far_side } else { before };
        let leaves = corner.center().y() + on.y() * corner.size.y() * 0.4;
        on_her_side.push(Vec2::new(comes_by, line));
        on_her_side.push(Vec2::new(comes_by, leaves));
        on_her_side.push(Vec2::new(next, leaves));
    }
    let straight = vec![
        Vec2::new(boxes[0].center().x() - came.x() * 104.0, lines[own]),
        Vec2::new(
            boxes[0].center().x() - came.x() * 104.0,
            boxes[0].center().y() + on.y() * 1200.0,
        ),
    ];
    vec![
        (dawn.way_to_the_park(), 32.0),
        (on_her_side, 24.0),
        (straight_on(lines[own]), 16.0),
        (straight_on(sent), 14.0),
        (straight, 14.0),
        (Vec::new(), 9.0),
    ]
}

/// What the arrows of day 1 point into in the city of `seed`, and which thought each is of.
fn pointed_into(seed: i64) -> Vec<(String, LeadsOff)> {
    let play = rig::play(seed, seed, "day=1&invincible");
    let route = first_walk(&play);
    let dawn = AtDawn::of(&play, &route);
    let mut found = Vec::new();
    for (points, seconds) in walks(&dawn) {
        for arrow in walk_along(seed, &points, seconds) {
            let aside = arrow.way.to_vec2().orthogonal() * tuning::TILE_SIZE as f64;
            for from in [arrow.at, arrow.at + aside, arrow.at - aside] {
                let leads_off = dawn.leads_off(from, arrow.way);
                found.extend(leads_off.map(|off| (arrow.thought.clone(), off)));
            }
        }
    }
    found.sort();
    found.dedup();
    found
}

/// What day 1 has at the corners of its walk in the city of `seed`, whichever way an arrow points.
fn corners_of(seed: i64) {
    let play = rig::play(seed, seed, "day=1&invincible");
    let route = first_walk(&play);
    let dawn = AtDawn::of(&play, &route);
    let (city, map) = (dawn.city, dawn.city.map);
    let at = route.junctions();
    let bend = route.bend().expect("the first walk turns");
    let (came, on) = (bend.came_by(), bend.way_on());
    let network = map.street_network();
    let leads = |from: Cell, by: Cell| {
        let mut streets = network.segments().iter();
        let ends = [from, from + by];
        *streets
            .find(|one| ends.contains(&one.a()) && ends.contains(&one.b()))
            .expect("the walk keeps off the city's edge")
    };
    let shut = |street: Segment, from: Cell| {
        dawn.shut_of(
            street.tile_rect(),
            street.is_horizontal(),
            street.a() == from,
        )
    };
    let straight = leads(at[0], on);
    assert_eq!(
        shut(straight, at[0]),
        Shut::FromHouseToHouse,
        "seed {seed}: the straight way"
    );
    let over_to_it = leads(at[2], -came);
    assert_eq!(
        shut(over_to_it, at[2]),
        Shut::FromHouseToHouse,
        "seed {seed}: the way over to it"
    );
    let (away, along_the_park) = (leads(at[0], -on), leads(at[4], on));
    assert!(
        shut(away, at[0]) >= Shut::Sidewalks,
        "seed {seed}: the way away from the park"
    );
    assert!(
        shut(along_the_park, at[4]) >= Shut::Sidewalks,
        "seed {seed}: on along the park"
    );

    // She sees that the straight way is shut from the sidewalk of her own street beside it, before she turns in.
    if map.has_street(straight.key()) {
        let ground = city.tile_rect_to_world(straight.tile_rect());
        let corner = city.tile_rect_to_world(map.lattice().box_rect(at[0]));
        let beside_it = map.lattice().streets(false).sidewalk_px() * 0.5;
        let near = if on.y > 0 {
            corner.end().y() - beside_it
        } else {
            corner.position.y() + beside_it
        };
        let half_the_picture = rig::picture(&play).size.y() * 0.5;
        let is_seen = |body: &&EventPlan| {
            let round = body.shut_ground().bounds(0.0);
            let first = if on.y > 0 {
                round.position.y() - near
            } else {
                near - round.end().y()
            };
            ground.has_point(body.body_at()) && first < half_the_picture
        };
        let is_barred = straight
            .mouth_rect(straight.a() == at[0])
            .cells()
            .any(|tile| !city.is_clear_today(tile, Mover::of(Mover::CLOSED)));
        assert!(
            is_barred || dawn.bodies.iter().any(is_seen),
            "seed {seed}: nothing is seen from the corner"
        );
    }

    // Another park has a way, and none of the ways of the day but her own runs down the straight one.
    let bare = rig::city(seed, "day=1");
    let routes = routes_for_day(bare.now(), 1, Some(&route));
    let others = routes
        .branches()
        .iter()
        .filter(|branch| branch.area != route.park_block());
    let count = others.count();
    assert!(count > 0, "seed {seed}: no other park is reached");
    let mut from = at[0];
    for _ in 0..3 {
        let street = leads(from, on);
        if !map.has_street(street.key()) {
            // A dead end leads to no park.
            break;
        }
        assert!(
            !routes.walks_the_street(&street),
            "seed {seed}: a way runs down {:?}",
            street.key()
        );
        from += on;
    }
}

fn cities() -> Vec<i64> {
    if rig::is_the_large_set_asked_for() {
        (1..=100).collect()
    } else {
        vec![4242, 1, 2]
    }
}

#[test]
fn the_straight_way_is_shut_and_seen_to_be_and_another_park_is_reached() {
    for seed in cities() {
        corners_of(seed);
    }
}

#[test]
fn nothing_opens_where_an_arrow_points_but_the_way_it_means() {
    let mut by_kind: BTreeMap<(String, LeadsOff), Vec<i64>> = BTreeMap::new();
    for seed in cities() {
        for pointed in pointed_into(seed) {
            by_kind.entry(pointed).or_default().push(seed);
        }
    }
    let mut openings = 0;
    for ((thought, off), seeds) in &by_kind {
        let is_open = off.is_an_opening();
        openings += u32::from(is_open);
        let word = if is_open { "OPENING" } else { "shut" };
        println!(
            "{word}: {thought} into {off:?} in {}: {seeds:?}",
            seeds.len()
        );
    }
    // The first corner and the last are pointed at on every day 1.
    for junction in [0, 4] {
        let is_there = |off: &LeadsOff| matches!(off, LeadsOff::Street { junction: at, .. } if *at == junction);
        assert!(
            by_kind.keys().any(|(_, off)| is_there(off)),
            "no arrow at junction {junction}"
        );
    }
    assert_eq!(openings, 0, "each is named above with its cities");
}
