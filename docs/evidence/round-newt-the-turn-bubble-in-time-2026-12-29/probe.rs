//! Throwaway: when day 1's turn bubble comes, and what lies where day 1's arrows point. Never committed as a test.
#![allow(dead_code)]
mod rig;

use base::{Cell, Rect, StreetId, Vec2, tuning};
use facts::{CityNow, EventPlan, Mover, Tile, TutorialRoute, WorldMap as _};
use ports::{LessonRoutes as _, Told};
use routes::LaidWalks;
use rows::DaySpec;
use std::collections::VecDeque;
use std::fmt::Write as _;
use the_game::Play;

const G: f64 = 8.0;
const R: f64 = tuning::PLAYER_BODY_RADIUS;
const FOCUS_LEFT_X: f64 = 240.0;
const FOCUS_LEFT_Y: f64 = 480.0;
const RUN: f64 = 49.0;

fn seeds() -> Vec<i64> {
    match std::env::var("DAY_ONE_SEEDS") {
        Ok(text) => text
            .split(',')
            .map(|one| one.parse().expect("a seed"))
            .collect(),
        Err(_) => (1..=20).collect(),
    }
}
fn say(line: &str) {
    use std::io::Write as _;
    let path = std::env::var("DAY_ONE_OUT").expect("DAY_ONE_OUT");
    let mut file = std::fs::OpenOptions::new()
        .create(true)
        .append(true)
        .open(path)
        .expect("out");
    writeln!(file, "{line}").expect("written");
}
/// Which 8 px cells her middle can stand on.
struct Fine {
    size: (usize, usize),
    free: Vec<bool>,
    road: Vec<bool>,
}

impl Fine {
    fn of(city: CityNow<'_>, plans: &[&EventPlan], row_free: bool) -> Self {
        let world = city.world_size();
        let size = ((world.x() / G) as usize, (world.y() / G) as usize);
        let mut free = vec![false; size.0 * size.1];
        let mut road = vec![false; size.0 * size.1];
        let mover = Mover::of(Mover::GROUND | Mover::POSTS | Mover::CLOSED);
        let no = facts_junction();
        for y in 0..size.1 {
            for x in 0..size.0 {
                let at = Vec2::new((x as f64 + 0.5) * G, (y as f64 + 0.5) * G);
                let on = |dx: f64, dy: f64| {
                    let tile = city.world_to_tile(at + Vec2::new(dx, dy));
                    city.in_bounds(tile) && city.passable(tile, mover)
                };
                let i = y * size.0 + x;
                free[i] = on(0.0, 0.0) && on(R, 0.0) && on(-R, 0.0) && on(0.0, R) && on(0.0, -R);
                let tile = city.world_to_tile(at);
                road[i] = city.in_bounds(tile)
                    && Tile::is_road(city.tile_at(tile))
                    && city.map.lattice().junction_at(tile) == no;
            }
        }
        if !row_free {
            for plan in plans
                .iter()
                .filter(|plan| plan.is_placed() && plan.obstructs())
            {
                let b = plan.bounds();
                let reach = R + plan.blocking_radius() + 40.0;
                let (x0, y0) = (
                    ((b.position.x() - reach) / G).max(0.0) as usize,
                    ((b.position.y() - reach) / G).max(0.0) as usize,
                );
                let (x1, y1) = (
                    ((b.end().x() + reach) / G) as usize,
                    ((b.end().y() + reach) / G) as usize,
                );
                for y in y0..y1.min(size.1) {
                    for x in x0..x1.min(size.0) {
                        let at = Vec2::new((x as f64 + 0.5) * G, (y as f64 + 0.5) * G);
                        if plan.keeps_her_off(at) {
                            free[y * size.0 + x] = false;
                        }
                    }
                }
            }
        }
        Self { size, free, road }
    }

    fn cell(&self, at: Vec2) -> usize {
        (at.y() / G) as usize * self.size.0 + (at.x() / G) as usize
    }

    fn place(&self, i: usize) -> Vec2 {
        Vec2::new(
            ((i % self.size.0) as f64 + 0.5) * G,
            ((i / self.size.0) as f64 + 0.5) * G,
        )
    }

    /// The shortest way from `from` to the first cell `to` says yes to, over cells `may` lets.
    fn way(
        &self,
        from: Vec2,
        may: impl Fn(Vec2, bool) -> bool,
        to: impl Fn(Vec2) -> bool,
    ) -> Result<Vec<Vec2>, Vec<Vec2>> {
        let start = self.cell(from);
        let mut came = vec![usize::MAX; self.free.len()];
        let mut queue = VecDeque::from([start]);
        came[start] = start;
        let mut reached = Vec::new();
        while let Some(i) = queue.pop_front() {
            let here = self.place(i);
            reached.push(here);
            if to(here) {
                let mut way = vec![here];
                let mut at = i;
                while came[at] != at {
                    at = came[at];
                    way.push(self.place(at));
                }
                way.reverse();
                return Ok(way);
            }
            for d in [1isize, -1, self.size.0 as isize, -(self.size.0 as isize)] {
                let n = i as isize + d;
                if n < 0 || n as usize >= self.free.len() {
                    continue;
                }
                let n = n as usize;
                if came[n] == usize::MAX && self.free[n] && may(self.place(n), self.road[n]) {
                    came[n] = i;
                    queue.push_back(n);
                }
            }
        }
        Err(reached)
    }
}

fn facts_junction() -> Cell {
    Cell::new(-1, -1)
}
fn band_middles(city: CityNow<'_>, street: StreetId) -> [Vec2; 2] {
    let segment = *city.map.street_network().by_key(street).expect("a street");
    let bands = city
        .map
        .lattice()
        .sidewalk_bands(segment.tile_rect(), segment.is_horizontal());
    [
        city.tile_rect_to_world(bands[0]).center(),
        city.tile_rect_to_world(bands[1]).center(),
    ]
}

fn name(key: StreetId) -> String {
    format!(
        "{},{}{}",
        key.junction.x,
        key.junction.y,
        if key.runs_up { "v" } else { "h" }
    )
}

fn cross(a: Cell, b: Cell) -> i32 {
    a.x * b.y - a.y * b.x
}

/// What a street shows at the mouth she comes to: which of its two sidewalks are blocked in the half nearest `junction`.
fn state(
    city: CityNow<'_>,
    fine: &Fine,
    plans: &[&EventPlan],
    key: StreetId,
    junction: Cell,
) -> String {
    let segment = *city.map.street_network().by_key(key).expect("a street");
    let mover = Mover::of(Mover::CLOSED);
    if segment
        .tile_rect()
        .cells()
        .any(|tile| !city.is_clear_today(tile, mover))
    {
        return "barriers".into();
    }
    let from_start = segment.a() == junction;
    let bands = city
        .map
        .lattice()
        .sidewalk_bands(segment.tile_rect(), segment.is_horizontal());
    let mut free = 0;
    for band in bands {
        let rect = city.tile_rect_to_world(band);
        let along_x = segment.is_horizontal();
        let whole = if along_x {
            rect.size.x()
        } else {
            rect.size.y()
        };
        let depth = |p: Vec2| {
            let d = if along_x {
                p.x() - rect.position.x()
            } else {
                p.y() - rect.position.y()
            };
            if from_start { d } else { whole - d }
        };
        let mut open = false;
        let across = if along_x {
            rect.size.y()
        } else {
            rect.size.x()
        };
        let mut n = R;
        while n < across && !open {
            let d = if from_start { G * 0.5 } else { whole - G * 0.5 };
            let from = if along_x {
                Vec2::new(rect.position.x() + d, rect.position.y() + n)
            } else {
                Vec2::new(rect.position.x() + n, rect.position.y() + d)
            };
            if fine.free[fine.cell(from)] {
                open = fine
                    .way(from, |p, _| rect.has_point(p), |p| depth(p) > whole * 0.55)
                    .is_ok();
            }
            n += G;
        }
        free += usize::from(open);
    }
    let rect = city.tile_rect_to_world(segment.tile_rect());
    let stands: Vec<String> = plans
        .iter()
        .filter(|p| p.is_placed() && p.obstructs() && rect.has_point(p.body_at()))
        .map(|p| p.row_id().to_string())
        .collect();
    format!(
        "{} [{}]",
        ["both sidewalks blocked", "ONE SIDEWALK OPEN", "OPEN"][free],
        stands.join(" ")
    )
}

/// What lies the arrow's way from where she stands, on her own line and a tile to each side of it.
fn lies(
    city: CityNow<'_>,
    fine: &Fine,
    plans: &[&EventPlan],
    route: &TutorialRoute,
    from: Vec2,
    arrow: Cell,
) -> String {
    let way = arrow.to_vec2();
    let lattice = city.map.lattice();
    let j = |c: Cell| city.tile_rect_to_world(lattice.box_rect(c)).center();
    let far =
        (j(Cell::new(5, 5)) - j(Cell::new(3, 3))).dot(Vec2::new(way.x().abs(), way.y().abs()));
    let at = route.junctions();
    let turn_sense = at
        .windows(3)
        .map(|w| cross(w[1] - w[0], w[2] - w[1]))
        .find(|s| *s != 0)
        .unwrap_or(0);
    let mut found: Vec<String> = Vec::new();
    for aside in [0.0, -32.0, 32.0] {
        let from = from + way.orthogonal() * aside;
        let mut last = String::from("on the way for two streets");
        let mut s = G;
        let mut on_the_route = false;
        while s < far {
            let p = from + way * s;
            s += G;
            let tile = city.world_to_tile(p);
            let junction = lattice.junction_at(tile);
            if !city.is_walkable(tile) {
                last = "house".into();
                break;
            }
            if route.has_in_its_park(city, tile) {
                last = "THE PARK".into();
                break;
            }
            on_the_route |= route.runs_over(tile);
            if on_the_route && !route.runs_over(tile) {
                let network = city.map.street_network();
                if let Some(segment) = network.segment_containing(tile) {
                    let key = segment.key();
                    let near = if at.contains(&segment.a()) {
                        segment.a()
                    } else {
                        segment.b()
                    };
                    // Which way she came to the junction it leaves, or, where it goes straight on, the way the route goes on.
                    let k = at.iter().position(|one| *one == near);
                    let side = k.map_or("?", |k| {
                        let home = route.doorstep_street();
                        let came = if k > 0 {
                            at[k] - at[k - 1]
                        } else if home.junction == at[0] {
                            Cell::LEFT
                        } else {
                            Cell::RIGHT
                        };
                        let mut sense = cross(came, arrow);
                        if sense == 0 && k + 1 < at.len() {
                            sense = cross(at[k + 1] - at[k], arrow);
                        }
                        if sense == 0 {
                            "outer"
                        } else if sense == turn_sense {
                            "INNER"
                        } else {
                            "outer"
                        }
                    });
                    last = format!(
                        "street {} at junction {} {side}: {}",
                        name(key),
                        k.map_or(-1, |k| k as i64),
                        state(city, fine, plans, key, near)
                    );
                } else if junction != facts_junction() {
                    last = format!("junction {},{}", junction.x, junction.y);
                } else {
                    last = format!("OPEN GROUND {:?}", city.tile_at(tile));
                }
                break;
            }
            let i = fine.cell(p);
            if !fine.free[i]
                && plans
                    .iter()
                    .any(|plan| plan.is_placed() && plan.obstructs() && plan.keeps_her_off(p))
            {
                last = "a body".into();
                break;
            }
        }
        if !found.contains(&last) {
            found.push(last);
        }
    }
    found.join(" + ")
}

struct Arrow {
    hint: String,
    at: Vec2,
    way: Cell,
    seconds: f64,
}

fn arrows_of(play: &Play, seconds: f64, into: &mut Vec<Arrow>) {
    for told in play.told() {
        if let Told::ThoughtPutUp(thought) = told {
            let new = Arrow {
                hint: thought.hint.to_string(),
                at: rig::her(play),
                way: thought.arrow,
                seconds,
            };
            into.push(new);
        }
    }
}

#[derive(Clone, Copy, PartialEq, Debug)]
enum Walk {
    /// She stays on the sidewalk the truck sends her to.
    Sent,
    /// She goes back to her own sidewalk past the truck.
    Own,
    /// As `Sent`, and turns the way the route goes on the near sidewalk of the crossing street.
    SentTurnsNear,
    OwnTurnsNear,
    /// As `Sent`, and turns at once as a bubble comes up.
    SentObeys,
    OwnObeys,
}

/// Her walk along her own street and on over the crossing street where the route turns.
fn turn_walk(
    seed: i64,
    route: &TutorialRoute,
    walk: Walk,
    covered: bool,
    arrows: &mut Vec<Arrow>,
) -> String {
    let mut play = rig::play(seed, seed, "day=1&invincible");
    if covered {
        let (top, right, left) = (
            FOCUS_LEFT_Y - RUN,
            FOCUS_LEFT_X + RUN,
            1280.0 - FOCUS_LEFT_X - RUN,
        );
        play.cover(&[
            Rect::new(0.0, top, right, 720.0 - top),
            Rect::new(left, top, 1280.0 - left, 720.0 - top),
        ]);
    }
    let bend = route.bend().expect("a bend").clone();
    let (ax, on) = (f64::from(bend.came_by().x), bend.way_on().to_vec2());
    let (own, other, boxed, van_past);
    {
        let city = play.city().now();
        let door = city.map.doorstep_world_position();
        let [one, two] = band_middles(city, route.doorstep_street());
        (own, other) = if one.distance_to(door) < two.distance_to(door) {
            (one.y(), two.y())
        } else {
            (two.y(), one.y())
        };
        boxed = city.tile_rect_to_world(city.map.lattice().box_rect(route.junctions()[1]));
        let first = city
            .map
            .street_network()
            .by_key(route.lesson_streets()[0])
            .expect("a street")
            .tile_rect();
        let first = city.tile_rect_to_world(first);
        van_past = play
            .day()
            .planned()
            .plan()
            .plans()
            .iter()
            .filter(|p| p.is_placed() && p.row_id() == "moving_van" && first.has_point(p.body_at()))
            .map(|p| p.body_at().x() + ax * 150.0)
            .next();
    }
    let near_side = if ax > 0.0 {
        boxed.position.x()
    } else {
        boxed.end().x()
    };
    let along = |p: Vec2| (p.x() - near_side) * ax;
    let back = matches!(walk, Walk::Own | Walk::OwnTurnsNear | Walk::OwnObeys);
    let mut line = own;
    let (mut crossed, mut turned) = (false, false);
    let (mut up, mut gone, mut stuck, mut last, mut spent): (
        Option<(f64, f64, f64)>,
        Option<f64>,
        f64,
        Vec2,
        f64,
    ) = (None, None, 0.0, rig::her(&play), 0.0);
    let mut log = String::new();
    let mut stopped = None;
    while spent < 45.0 {
        spent += rig::STEP;
        let her = rig::her(&play);
        if !crossed && van_past.is_none_or(|v| (v - her.x()) * ax < 420.0) {
            crossed = true;
            line = other;
        }
        if back && crossed && van_past.is_some_and(|v| (her.x() - v) * ax > 0.0) {
            line = own;
        }
        if matches!(walk, Walk::SentTurnsNear | Walk::OwnTurnsNear) && along(her) > 40.0 {
            turned = true;
        }
        let off = line - her.y();
        let way = if turned {
            on
        } else if off.abs() > 4.0 {
            Vec2::new(if off.abs() > 40.0 { 0.0 } else { ax }, off.signum()).normalized()
        } else {
            Vec2::new(ax, 0.0)
        };
        rig::step(&mut play, way, false);
        let her = rig::her(&play);
        let had = arrows.len();
        arrows_of(&play, spent, arrows);
        for arrow in &arrows[had..] {
            let _ = write!(log, " [{} at {:.0}, {:.1}s]", arrow.hint, along(her), spent);
            if arrow.hint == "cross_street" && !crossed {
                crossed = true;
                line = other;
            }
            if arrow.hint == "turn_here" && up.is_none() {
                up = Some((along(her), spent, her.y() - boxed.center().y()));
                if matches!(walk, Walk::SentObeys | Walk::OwnObeys) {
                    turned = true;
                }
            }
        }
        stuck = if her.distance_to(last) < 0.5 {
            stuck + rig::STEP
        } else {
            0.0
        };
        last = her;
        let far = (her.y() - boxed.center().y()).abs();
        if turned && far > boxed.size.y() * 0.5 + 200.0 {
            gone = Some(spent);
            break;
        }
        if along(her) > 40.0 && stuck >= 0.5 - 1e-9 && stopped.is_none() {
            stopped = Some((along(her), spent - 0.5));
        }
        if along(her) > 40.0 && stuck > 1.5 {
            break;
        }
    }
    format!(
        "  {walk:?}{}: bubble {}; stopped {}; {}{log}",
        if covered { " covered" } else { "" },
        up.map_or("never".into(), |(a, t, _)| format!(
            "at {a:.0} px, {:.2} s before she is stopped",
            stopped.map_or(f64::NAN, |s: (f64, f64)| s.1 - t)
        )),
        stopped.map_or("no".into(), |s| format!("at {:.0}", s.0)),
        gone.map_or(String::new(), |_| "she is on the street that is meant;"
            .into()),
    )
}

/// Along the whole route to its park, round what stands on it at dawn.
fn route_walk(seed: i64, route: &TutorialRoute, arrows: &mut Vec<Arrow>) -> String {
    let mut play = rig::play(seed, seed, "day=1&invincible");
    let points: Vec<Vec2>;
    {
        let city = play.city().now();
        let plans: Vec<&EventPlan> = play.day().planned().plan().plans().iter().collect();
        let fine = Fine::of(city, &plans, false);
        let on = |p: Vec2| {
            let t = city.world_to_tile(p);
            route.runs_over(t) || route.has_in_its_park(city, t)
        };
        let park = city.tile_rect_to_world(route.found().park_rect);
        let Ok(way) = fine.way(
            city.map.doorstep_world_position(),
            |p, _| on(p),
            |p| {
                route.has_in_its_park(city, city.world_to_tile(p))
                    && p.distance_to(park.center()) < 200.0
            },
        ) else {
            return "  ROUTE: no way at dawn".into();
        };
        points = way
            .iter()
            .copied()
            .enumerate()
            .filter(|(n, _)| n % 5 == 4 || n + 1 == way.len())
            .map(|(_, p)| p)
            .collect();
    }
    let mut spent = 0.0;
    let mut log = String::new();
    for &point in &points {
        let (mut best, mut since, mut aside) = (f64::INFINITY, 0.0, 0);
        loop {
            let to = point - rig::her(&play);
            if to.length() < 6.0 || (aside > 0 && to.length() < 48.0) {
                break;
            }
            if spent > 120.0 || aside > 12 {
                return format!("  ROUTE: stuck{log}");
            }
            spent += rig::STEP;
            if to.length() < best - 1.0 {
                (best, since) = (to.length(), 0.0);
            } else {
                since += rig::STEP;
            }
            if since > 0.7 {
                (aside, since) = (aside + 1, 0.0);
            }
            let straight = to.normalized();
            let way = if aside > 0 && since < 0.25 + 0.2 * f64::from(aside) {
                straight.orthogonal() * if aside % 2 == 0 { 1.0 } else { -1.0 }
            } else {
                straight
            };
            rig::step(&mut play, way, false);
            let had = arrows.len();
            arrows_of(&play, spent, arrows);
            for arrow in &arrows[had..] {
                let _ = write!(log, " [{} {:.1}s]", arrow.hint, spent);
            }
        }
    }
    format!("  ROUTE: came in {spent:.0} s{log}")
}

/// She stands before her door for a while, or goes round the first corner straight toward the park.
fn short_walk(seed: i64, route: &TutorialRoute, straight: bool, arrows: &mut Vec<Arrow>) {
    let mut play = rig::play(seed, seed, "day=1&invincible");
    let bend = route.bend().expect("a bend").clone();
    let corner = {
        let city = play.city().now();
        city.tile_rect_to_world(city.map.lattice().box_rect(route.junctions()[0]))
            .center()
    };
    let ax = f64::from(bend.came_by().x);
    let mut spent = 0.0;
    while spent < if straight { 14.0 } else { 9.0 } {
        spent += rig::STEP;
        let short = (corner.x() - rig::her(&play).x()) * ax > 104.0;
        let way = match (straight, short) {
            (false, _) => Vec2::ZERO,
            (true, true) => Vec2::new(ax, 0.0),
            (true, false) => bend.way_on().to_vec2(),
        };
        rig::step(&mut play, way, false);
        arrows_of(&play, spent, arrows);
    }
}

fn probe(seed: i64) {
    let play = rig::play(seed, seed, "day=1&invincible");
    let spec = DaySpec::for_day(1, play.config().day_length_for(1));
    let walks = LaidWalks::on(play.city().now());
    let Some(route) = walks.route_for(spec.tutorial_walk()).cloned() else {
        say(&format!("SEED {seed} no walk"));
        return;
    };
    let city = play.city().now();
    let plans: Vec<&EventPlan> = play.day().planned().plan().plans().iter().collect();
    let fine = Fine::of(city, &plans, false);
    let Some(bend) = route.bend() else {
        say(&format!("SEED {seed} no bend"));
        return;
    };
    let at = route.junctions();
    let ahead = StreetId {
        junction: Cell::new(at[1].x.min(at[1].x + bend.came_by().x), at[1].y),
        runs_up: false,
    };
    say(&format!(
        "SEED {seed} came {:?} on {:?} junctions {:?} ahead: {}",
        bend.came_by(),
        bend.way_on(),
        at.iter().map(|c| (c.x, c.y)).collect::<Vec<_>>(),
        state(city, &fine, &plans, ahead, at[1])
    ));
    let mut all: Vec<(String, Arrow)> = Vec::new();
    let quick = std::env::var("QUICK").is_ok();
    for (walk, covered) in [
        (Walk::Sent, false),
        (Walk::Own, false),
        (Walk::Sent, true),
        (Walk::Own, true),
        (Walk::SentTurnsNear, false),
        (Walk::OwnTurnsNear, false),
        (Walk::SentObeys, false),
        (Walk::OwnObeys, false),
    ] {
        if std::env::var("DOOR").is_ok() { continue; }
        if quick && !matches!(walk, Walk::Sent | Walk::Own) {
            continue;
        }
        let mut arrows = Vec::new();
        say(&turn_walk(seed, &route, walk, covered, &mut arrows));
        if !covered && matches!(walk, Walk::Sent | Walk::Own) {
            all.extend(arrows.into_iter().map(|a| (format!("{walk:?}"), a)));
        }
    }
    if quick {
        return;
    }
    let mut arrows = Vec::new();
    if std::env::var("DOOR").is_err() { say(&route_walk(seed, &route, &mut arrows)); }
    all.extend(arrows.into_iter().map(|a| ("Route".to_string(), a)));
    for (straight, called) in [(false, "Door"), (true, "Straight")] {
        let mut arrows = Vec::new();
        short_walk(seed, &route, straight, &mut arrows);
        all.extend(arrows.into_iter().map(|a| (called.to_string(), a)));
    }
    for (walk, arrow) in all {
        if arrow.way == Cell::ZERO {
            continue;
        }
        say(&format!(
            "  ARROW {walk} {} {},{} at {:.0},{:.0} {:.1}s: {}",
            arrow.hint,
            arrow.way.x,
            arrow.way.y,
            arrow.at.x(),
            arrow.at.y(),
            arrow.seconds,
            lies(city, &fine, &plans, &route, arrow.at, arrow.way)
        ));
    }
}

#[test]
fn turn() {
    for seed in seeds() {
        probe(seed);
    }
}
