//! **Her way through a park**: between two solid things there is her way, and her own slide takes it, and she slides by
//! a tree's trunk and is never held by it. Carries her walks of `test_park_lanes.gd` and `test_park_trunks.gd`.
//!
//! The parks are drawn, each from a number of its own, on a block of a hand-drawn city, and their things are stood by the
//! day's own dressing (`street-things`), so their bodies are those the game has.

use crate::past_solids::mother;
use crate::rig;
use base::{
    BlockPurpose, Cell, CellRect, CitySizes, GroundRule, Rect, StreetLattice, TileType, Vec2,
    tuning,
};
use facts::map::world_map::OpenGround;
use facts::{
    BlockLayout, BlockPlan, CityDraft, CityState, ParkLayout, ParkStanding, TrafficSignals,
};
use ports::{HerKeys, SolidNearHer, SolidOf, SolidThings as _};
use rows::park_things;
use slide::BodySlide;
use std::collections::BTreeMap;
use street_things::StreetThings;

const BLOCK: Cell = Cell::ONE;
/// The open ground of the block, a park of one block as the old suite drew them.
const OPEN: CellRect = CellRect::new(20, 20, 10, 12);
/// The parks walked, each a number to draw one from.
const NUMBERS: i64 = 16;
const STEP: f64 = 1.0 / 60.0;
/// How far before the lane she sets off and how far aside of its middle. She leans only once she is in the lane, since a
/// lean held before it leads her past the outside of a thing and never into the lane.
const RUN_IN: f64 = 30.0;
const ASIDE: [f64; 3] = [-10.0, 0.0, 10.0];
/// The longest a half of a walk may take, in seconds.
const LONGEST: f64 = 3.0;
const RADIUS: f64 = tuning::PLAYER_BODY_RADIUS;

struct Park {
    things: StreetThings,
    standings: Vec<ParkStanding>,
    trees: Vec<ParkStanding>,
}

/// The park of `number`: a city drawn with one block of open ground, dressed as a day dresses it.
fn park(number: i64, made: &the_game::Made) -> Park {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let size = lattice.box_origin(Cell::ONE * 3) + lattice.box_size();
    let rows: Vec<String> = (0..size.y)
        .map(|y| {
            (0..size.x)
                .map(|x| {
                    let up = lattice.up().offset_at(i64::from(x));
                    let across = lattice.across().offset_at(i64::from(y));
                    let road = (up >= 0 && lattice.up().is_road(up))
                        || (across >= 0 && lattice.across().is_road(across));
                    if road {
                        '='
                    } else if up >= 0 || across >= 0 {
                        '.'
                    } else {
                        '#'
                    }
                })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice, &rows).expect("it is well drawn");
    draft.lay_main_road(2);
    draft.generated_from(number);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(OPEN);
    draft.fill_rect(OPEN, TileType::Park);
    draft.carve_block(BLOCK, layout);
    draft.plan_block(BLOCK, BlockPlan::of(BlockPurpose::Park));
    let map = draft.laid();
    let sizes = rig::sizes();
    let signals = TrafficSignals::new(map);
    let mut things = StreetThings::new(map, &signals, &sizes, made.pictures());
    things.dress(draft.so_far(), &CityState::new(), &sizes, made.pictures());
    let furniture = map.park_furniture(BLOCK).expect("a park");
    Park {
        things,
        standings: furniture.solids().to_vec(),
        trees: furniture.trees().to_vec(),
    }
}

impl Park {
    /// The bodies of the park's things near `within`.
    fn bodies(&self, within: Rect) -> SolidNearHer {
        let mut found = SolidNearHer::new();
        self.things.solid_within(within, &mut found);
        found.retain(|solid| solid.of == SolidOf::Park);
        found
    }
}

/// The ground between two solid things, `across` it from `near` to `far`, and along it from `from` to `to`.
#[derive(Clone, Copy)]
struct Lane {
    runs_up: bool,
    near: f64,
    far: f64,
    from: f64,
    to: f64,
}

impl Lane {
    fn at(&self, across: f64, along: f64) -> Vec2 {
        if self.runs_up {
            Vec2::new(across, along)
        } else {
            Vec2::new(along, across)
        }
    }

    fn width(&self) -> f64 {
        self.far - self.near
    }

    /// The lane between the feet of two things that face each other across a narrow way.
    fn between(one: &ParkStanding, other: &ParkStanding) -> Option<Self> {
        let (a, b) = (one.foot(), other.foot());
        if one.at() == other.at() || a.encloses(b) || b.encloses(a) {
            return None;
        }
        [true, false].into_iter().find_map(|runs_up| {
            let over = |rect: Rect| {
                if runs_up {
                    (rect.position.x(), rect.end().x())
                } else {
                    (rect.position.y(), rect.end().y())
                }
            };
            let along = |rect: Rect| {
                if runs_up {
                    (rect.position.y(), rect.end().y())
                } else {
                    (rect.position.x(), rect.end().x())
                }
            };
            let lane = Self {
                runs_up,
                near: over(a).1.min(over(b).1),
                far: over(a).0.max(over(b).0),
                from: along(a).0.max(along(b).0),
                to: along(a).1.min(along(b).1),
            };
            let is_narrow = lane.width() > 0.0 && lane.width() < ParkLayout::HER_WAY * 2.0;
            (lane.from < lane.to && is_narrow).then_some(lane)
        })
    }
}

/// What is looked for a lane beside.
const BESIDE: [(&str, &[&str]); 4] = [
    ("a statue", &["statue"]),
    ("a fountain", &["fountain"]),
    ("a bed", &["round_bed", "long_bed"]),
    ("a tree", park_things::TREES),
];

/// The narrowest lane beside each kind of `BESIDE` in the park.
fn narrowest_lanes(park: &Park) -> Vec<(&'static str, Lane)> {
    let standings = &park.standings;
    BESIDE
        .into_iter()
        .filter_map(|(kind, names)| {
            let mut best: Option<Lane> = None;
            for thing in standings
                .iter()
                .filter(|thing| names.contains(&thing.thing()))
            {
                for lane in standings
                    .iter()
                    .filter_map(|other| Lane::between(thing, other))
                {
                    if best.is_none_or(|best| lane.width() < best.width()) {
                        best = Some(lane);
                    }
                }
            }
            best.map(|lane| (kind, lane))
        })
        .collect()
}

/// Whether she comes through `lane`, walking `onward` along it and leaning to the side `lean` once she is in it, from
/// `aside` of its middle. `None` where something stands where she would set off.
fn walks_through(park: &Park, lane: Lane, onward: f64, lean: f64, aside: f64) -> Option<bool> {
    let entry = if onward > 0.0 { lane.from } else { lane.to };
    let start = lane.at(
        (lane.near + lane.far) * 0.5 + aside,
        entry - onward * RUN_IN,
    );
    let ground = Rect::at(lane.at(lane.near, lane.from), Vec2::ZERO)
        .expand(lane.at(lane.far, lane.to))
        .grow(RUN_IN + 60.0);
    let stands_there = |thing: &ParkStanding| thing.foot().grow(RADIUS + 1.0).has_point(start);
    if park.standings.iter().any(stands_there) {
        return None;
    }
    let solid = park.bodies(ground);
    let along = lane.at(0.0, onward);
    let across = lane.at(lean, 0.0);
    let mut her = mother(start, along);
    let world = OpenGround::new(GroundRule::shipped());
    let exit = if onward > 0.0 { lane.to } else { lane.from };
    let middle = (lane.from + lane.to) * 0.5;
    let (mut was_between, mut is_in, mut ticks) = (false, false, 0.0);
    while ticks < 2.0 * LONGEST {
        let way = if is_in { along + across } else { along };
        let keys = HerKeys { way, runs: false };
        let now = her.step(STEP, &keys, &world, &BodySlide, &solid);
        her.end_the_step();
        let (on, over) = if lane.runs_up {
            (now.place.y(), now.place.x())
        } else {
            (now.place.x(), now.place.y())
        };
        is_in = is_in || (on - entry) * onward >= 0.0;
        if !was_between && (on - middle) * onward >= 0.0 {
            was_between = over > lane.near && over < lane.far;
        }
        if was_between && (on - exit) * onward >= 0.0 {
            return Some(true);
        }
        ticks += STEP;
    }
    Some(false)
}

#[test]
fn she_comes_through_the_narrowest_lanes_of_a_park() {
    let made = rig::made();
    let parks: Vec<Park> = (0..NUMBERS).map(|number| park(number, &made)).collect();
    let mut lanes = Vec::new();
    for (number, park) in parks.iter().enumerate() {
        for (kind, lane) in narrowest_lanes(park) {
            lanes.push((number, kind, lane));
        }
    }
    let mut counts: BTreeMap<&str, usize> = BTreeMap::new();
    for (_, kind, _) in &lanes {
        *counts.entry(kind).or_default() += 1;
    }
    assert!(
        BESIDE
            .iter()
            .all(|(kind, _)| counts.get(kind).is_some_and(|&n| n >= 3)),
        "{counts:?}"
    );
    let narrowest = lanes
        .iter()
        .map(|(_, _, lane)| lane.width())
        .fold(f64::INFINITY, f64::min);
    assert!(
        narrowest < ParkLayout::HER_WAY + 0.5,
        "the narrowest is {narrowest}"
    );

    // Every lane is asked for by `OLD_SWEEPS=all`; without it the narrowest beside each kind.
    if !rig::asks_all() {
        lanes.sort_by(|a, b| a.2.width().total_cmp(&b.2.width()));
        let mut taken: BTreeMap<&str, usize> = BTreeMap::new();
        lanes.retain(|(_, kind, _)| {
            let n = taken.entry(kind).or_default();
            *n += 1;
            *n <= 1
        });
    }

    let mut held = Vec::new();
    let mut walked = 0;
    for &(number, kind, lane) in &lanes {
        let park = &parks[number];
        for onward in [1.0, -1.0] {
            for lean in [0.0, 1.0, -1.0] {
                for aside in ASIDE {
                    match walks_through(park, lane, onward, lean, aside) {
                        Some(true) => walked += 1,
                        Some(false) => held.push((number, kind, lane.width(), onward, lean, aside)),
                        None => {}
                    }
                }
            }
        }
    }
    assert!(
        held.is_empty() && walked >= lanes.len(),
        "{walked} come through, not {held:?}"
    );
}

/// How far before the trunk she sets off.
const BEFORE: f64 = 45.0;
/// How far aside of the trunk's middle she walks at it, all of them asked for by `OLD_SWEEPS=all`, and how near its
/// middle is dead on.
const OFFSETS: [f64; 11] = [
    -24.0, -16.0, -12.0, -8.0, -4.0, 0.0, 4.0, 8.0, 12.0, 16.0, 24.0,
];
const A_FEW_OFFSETS: [f64; 3] = [-16.0, 0.0, 16.0];
const DEAD_ON: f64 = 12.0;
/// How far off her line she has to be pushed for the trunk to have met her, when she comes by.
const MET: f64 = 1.0;

/// One tree of each kind, with its own body and nothing else.
fn one_of_each_tree(made: &the_game::Made) -> Vec<(String, Vec2, SolidNearHer)> {
    let mut found: Vec<(String, Vec2, SolidNearHer)> = Vec::new();
    for number in 0..NUMBERS {
        let park = park(number, made);
        for tree in &park.trees {
            if found.iter().any(|(kind, ..)| kind == tree.thing()) {
                continue;
            }
            let trunk = tree.foot().center();
            let mut body = park.bodies(Rect::at(trunk, Vec2::ZERO).grow(1.0));
            body.retain(|solid| solid.at.distance_to(trunk) < 0.01);
            assert_eq!(
                body.len(),
                1,
                "a {} has one body at its trunk",
                tree.thing()
            );
            found.push((tree.thing().to_owned(), trunk, body));
        }
    }
    found
}

/// Dead on, along one axis, she stands at it as at anything solid; anywhere near its middle it is in her way, so she is
/// held or pushed off her line; and no walk at it holds her once she leans.
#[test]
fn she_slides_by_every_trunk_and_is_never_held_by_it() {
    let made = rig::made();
    let trees = one_of_each_tree(&made);
    assert_eq!(
        trees.len(),
        park_things::TREES.len(),
        "every kind of tree stands in some park"
    );
    let world = OpenGround::new(GroundRule::shipped());
    let ways = [
        (1.0, 0.0),
        (-1.0, 0.0),
        (0.0, -1.0),
        (0.0, 1.0),
        (1.0, 1.0),
        (-1.0, 1.0),
        (1.0, -1.0),
        (-1.0, -1.0),
    ];
    for (kind, trunk, body) in &trees {
        for (x, y) in ways {
            let way = Vec2::new(x, y);
            let onward = way.normalized();
            for &aside in if rig::asks_all() {
                &OFFSETS[..]
            } else {
                &A_FEW_OFFSETS[..]
            } {
                let start = *trunk - onward * BEFORE + onward.orthogonal() * aside;
                let mut her = mother(start, way);
                // A lean is one more key where she walks along one axis, and one key fewer where she walks between two.
                let leaned = if x == 0.0 || y == 0.0 {
                    way + Vec2::new(y, x)
                } else {
                    Vec2::new(x, 0.0)
                };
                // Whether she comes by, and how far off her line the trunk pushed her.
                let mut walk = |keys_way: Vec2| {
                    let mut off = 0.0_f64;
                    for _ in 0..(LONGEST / STEP) as u32 {
                        let keys = HerKeys {
                            way: keys_way,
                            runs: false,
                        };
                        let now = her.step(STEP, &keys, &world, &BodySlide, body);
                        her.end_the_step();
                        off = off.max((now.place - start).dot(onward.orthogonal()).abs());
                        if (now.place - *trunk).dot(onward) > BEFORE * 0.8 {
                            return (true, off);
                        }
                    }
                    (false, off)
                };
                let (came_by, off) = walk(way);
                if aside == 0.0 && (x == 0.0 || y == 0.0) {
                    assert!(
                        !came_by,
                        "{kind} walking {way:?} dead on: not held, {off} px off"
                    );
                }
                if aside.abs() <= DEAD_ON {
                    assert!(
                        !came_by || off > MET,
                        "{kind} walking {way:?}: never met it, {aside} px aside"
                    );
                }
                if came_by {
                    continue;
                }
                assert!(
                    aside.abs() <= DEAD_ON,
                    "{kind} walking {way:?}: held {aside} px aside"
                );
                assert!(
                    walk(leaned).0,
                    "{kind} walking {way:?}: held after leaning, {aside} px aside"
                );
            }
        }
    }
}
