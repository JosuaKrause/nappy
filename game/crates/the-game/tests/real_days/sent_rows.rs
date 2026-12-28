//! **A row the director sends ahead of her keeps to its ground for as long as she can see it, with her walking, and never
//! vanishes in her view**: a police patrol or a military convoy is never seen on paving or off the carriageway, never
//! stands two seconds while leaving, and never turns by more than a quarter turn in one step; no sent row, the dog walker
//! included, is gone on a step after one it was in her view; and no sent row still live comes inside the field a placed
//! lethal row keeps clear.
//!
//! The old suite is `tests/test_sent_rows_keep_to_the_road.gd`: its cities and run seeds, day 13, its places found from
//! the map's ground (`places`), its three walks and its bounds. On a walk she keeps her heading; or walks the way of the
//! first row that came toward her and passed her, waiting for it between crossings; or follows it wherever it goes.
//!
//! **What differs from the old suite.** It gave her route's bag one marble of one row, and stood a reversing lorry for the
//! places toward a field. `Play` has no seam for either, so the director sends what the day owes her at its own pace and
//! every row of the three that comes is watched: she goes to and fro about her place until one is in her view. The rule on
//! a lethal field is asked of the day's own plans alone, and the old counts of rows seen leaving toward a field are gone
//! with the lorry. Without `OLD_SWEEPS=all` one place is walked; with it, every place of every city, with the walk the old
//! suite walked there, all three at a plain one.

use crate::rig::{self, STEP};
use base::{Vec2, tuning};
use facts::{CityNow, EventId, Mover, WorldMap};
use ports::{EventPhase, LiveEvents as _};
use std::collections::{BTreeMap, BTreeSet};
use the_game::Play;

mod places;

use places::{Kind, Spot};

/// The cities, and the run's seed for each.
const CITIES: [(i64, i64); 3] = [(4242, 2), (90210, 5), (71, 2)];
/// The day the rows are owed on: one the convoy comes on.
const QUERY: &str = "day=13&invincible";
const TRUCK: &str = "military_convoy";
const CARS: [&str; 2] = ["police_patrol", TRUCK];
const ROWS: [&str; 3] = ["police_patrol", TRUCK, "dog_walker"];
/// How long she goes to and fro about her place for a car to come into her view, and how long each way of it takes, in
/// seconds.
const WAIT_FOR_ONE: f64 = 200.0;
const EACH_WAY: f64 = 2.0;
/// The most one is watched once it has been seen, and toward a field, in seconds.
const WATCH_FOR: f64 = 48.0;
const WATCH_FOR_TOWARD_A_FIELD: f64 = 64.0;
/// Watched longer than this, a car was followed a good while.
const LONG_WATCH: f64 = 15.0;
/// How long a car leaving may stand in her view before it counts as standing.
const STANDS_FOR: f64 = 2.0;
/// Walking after a row, she stands while she is this near it; walking with one, she waits for it once she is this far
/// ahead of it.
const KEEP: f64 = 64.0;
/// A car's middle to either end along the way it faces, and the box about it the view must clear for it not to be seen.
const HALF_LENGTH: f64 = 24.0;
const CAR_BOX: f64 = 48.0;

#[derive(Clone, Copy, Debug, PartialEq)]
enum Walk {
    On,
    WithIt,
    AfterIt,
}

/// The walks the old suite walked from a place of this kind.
fn walks_of(kind: Kind) -> &'static [Walk] {
    match kind {
        Kind::Plain => &[Walk::On, Walk::WithIt, Walk::AfterIt],
        Kind::BeforeAPavedBox | Kind::BeforeAStub | Kind::BeforeACorner => &[Walk::AfterIt],
        Kind::PastAPavedBox => &[Walk::WithIt],
        Kind::TowardAField => &[Walk::WithIt, Walk::AfterIt],
    }
}

/// One watch of the large set in the everyday check: a truck of the director's that passes her short of a street that
/// ends, which she walks after for a good while.
#[test]
fn a_sent_row_keeps_to_its_ground_and_is_never_gone_in_her_view() {
    let play = rig::play(90210, 5, QUERY);
    let spot = places::of(play.city().now())
        .into_iter()
        .find(|spot| spot.kind == Kind::BeforeAStub && spot.her == Vec2::new(6748.0, 3408.0))
        .expect("the place short of a stub");
    let mut tally = Tally::default();
    watch(
        (90210, 5),
        &spot,
        Walk::AfterIt,
        Asked::WhatIsSent,
        &mut tally,
    );
    assert!(
        tally.long_watched > 0,
        "a car was sent and watched: {tally:?}"
    );
    assert!(tally.faults.is_empty(), "{}", tally.faults.join("\n"));
}

/// **It fails in both games.** A truck of day 13's column that comes to the city's south edge starts to leave there,
/// turns on the spot, drives along the sidewalk and is gone in her view, six seconds after it began to leave: city 4242,
/// run seed 2, she walking after it from her place at (4924, 5568). The old game, asked on the same map with the same
/// route and her following, turns it the same way at the edge, off the carriageway, and takes it off in her view.
#[test]
#[ignore = "the column's trucks at the city's edge break the rule in both games"]
fn a_truck_of_the_column_keeps_to_the_road_at_the_citys_edge() {
    let play = rig::play(4242, 2, QUERY);
    let spot = places::of(play.city().now())
        .into_iter()
        .find(|spot| spot.kind == Kind::BeforeACorner && spot.her.y() > 5500.0)
        .expect("the place she walked from");
    let mut tally = Tally::default();
    watch(
        (4242, 2),
        &spot,
        Walk::AfterIt,
        Asked::TheColumn,
        &mut tally,
    );
    assert!(tally.cars_seen > 0, "the column was seen: {tally:?}");
    assert!(tally.faults.is_empty(), "{}", tally.faults.join("\n"));
}

#[test]
fn every_place_of_the_city_of_4242_holds_its_sent_rows() {
    every_place_of(CITIES[0]);
}

#[test]
fn every_place_of_the_city_of_90210_holds_its_sent_rows() {
    every_place_of(CITIES[1]);
}

#[test]
fn every_place_of_the_city_of_71_holds_its_sent_rows() {
    every_place_of(CITIES[2]);
}

fn every_place_of(city: (i64, i64)) {
    if !rig::is_the_large_set_asked_for() {
        return;
    }
    let play = rig::play(city.0, city.1, QUERY);
    let spots = places::of(play.city().now());
    let mut tally = Tally::default();
    for spot in &spots {
        for walk in walks_of(spot.kind) {
            watch(city, spot, *walk, Asked::WhatIsSent, &mut tally);
        }
    }
    let kinds: BTreeSet<String> = spots
        .iter()
        .map(|spot| format!("{:?}", spot.kind))
        .collect();
    println!("{city:?}: {} places of {kinds:?}; {tally:?}", spots.len());
    assert!(
        tally.seen > 0 && tally.cars_seen > 0 && tally.long_watched > 0 && tally.followed > 0,
        "cars are sent and seen, some for long and some walked with or after: {tally:?}"
    );
    assert!(tally.faults.is_empty(), "{}", tally.faults.join("\n"));
}

fn row_is_a_truck(row: &str) -> bool {
    row == TRUCK
}

/// Which army trucks a watch holds: those the director sends her, or those of the column.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Asked {
    WhatIsSent,
    TheColumn,
}

/// What the watches came to.
#[derive(Debug, Default)]
struct Tally {
    seen: usize,
    seen_by_row: BTreeMap<String, usize>,
    cars_seen: usize,
    long_watched: usize,
    followed: usize,
    turned_corners: usize,
    two_boxes: usize,
    faults: Vec<String>,
}

/// One sent row as she sees it: what it did on the steps it was in her view.
struct Watched {
    row: String,
    axis: Vec2,
    last: Option<Vec2>,
    last_axis: Vec2,
    was_seen: bool,
    gone: bool,
    still: f64,
    seen_for: f64,
    /// Whether it turned a corner in her view while it was not leaving.
    turned_a_corner_live: bool,
    in_a_box: bool,
    boxes_left: usize,
    /// What went wrong, each kind once.
    faults: BTreeMap<&'static str, String>,
}

impl Watched {
    fn is_a_car(&self) -> bool {
        CARS.contains(&self.row.as_str())
    }

    fn fault(&mut self, what: &'static str, said: String) {
        self.faults.entry(what).or_insert(said);
    }

    /// What it does on a step it is in her view, at `place`.
    fn look_at(&mut self, city: CityNow<'_>, place: Vec2, facing: Vec2, is_leaving: bool) {
        self.seen_for += STEP;
        let lattice = city.map.lattice();
        let in_a_box = facts::CrowdLanes::corridor_at(lattice.up(), place.x()) >= 0
            && facts::CrowdLanes::corridor_at(lattice.across(), place.y()) >= 0;
        self.boxes_left += usize::from(self.in_a_box && !in_a_box);
        self.in_a_box = in_a_box;
        if !self.is_a_car() {
            return;
        }
        if self.last_axis != Vec2::ZERO && facing.dot(self.last_axis) < 0.0 {
            self.fault(
                "turned",
                format!("turned on the spot at {:?}", city.world_to_tile(place)),
            );
        }
        if facing.dot(self.axis).abs() < 0.5 && !is_leaving {
            self.turned_a_corner_live = true;
        }
        for along in [-HALF_LENGTH, 0.0, HALF_LENGTH] {
            let under = city.world_to_tile(place + facing * along);
            if !city.map.is_driveable_at(true, under) {
                self.fault("paving", format!("on paving at {under:?}"));
            }
        }
        let tile = city.world_to_tile(place);
        if !city.in_bounds(tile) || !city.is_carriageway(tile) {
            self.fault("off", format!("off the carriageway at {tile:?}"));
        }
        if self.last.is_some_and(|last| place.distance_to(last) < 0.01) {
            self.still += STEP;
            if self.still > STANDS_FOR && is_leaving {
                self.fault("stood", format!("stood leaving at {tile:?}"));
            }
        } else {
            self.still = 0.0;
        }
    }
}

/// The plans of the day whose field is kept clear: where each stands and how far it reaches.
fn kept_clear(play: &Play) -> Vec<facts::EventPlan> {
    let plans = play.events().plans().plans();
    plans
        .iter()
        .filter(|plan| plan.is_placed() && plan.keeps_its_field_clear())
        .cloned()
        .collect()
}

/// Whether she may walk `going` from `at`: the ground a step and a little ahead is on the map and hers to walk.
fn may_walk(city: CityNow<'_>, at: Vec2, going: Vec2) -> bool {
    let ahead = city.world_to_tile(at + going * (tuning::WALK_SPEED * STEP + 8.0));
    going != Vec2::ZERO && city.in_bounds(ahead) && city.passable(ahead, Mover::on_foot(0.0))
}

/// Whether, walking `going` with the one at `leader` that faces `faces`, she waits for it: more than `KEEP` ahead of it,
/// on a sidewalk between two crossings, never by a crossing's paint, where a car would wait for her.
fn waits_for(city: CityNow<'_>, at: Vec2, going: Vec2, (leader, faces): (Vec2, Vec2)) -> bool {
    if (at - leader).dot(faces) <= KEEP {
        return false;
    }
    let vertical = going.y().abs() > going.x().abs();
    let along = if vertical { at.y() } else { at.x() };
    let lattice = city.map.lattice();
    [-2.0, 0.0, 2.0].iter().all(|off| {
        let street = lattice.cross_streets(vertical);
        facts::CrowdLanes::corridor_at(street, along + off * tuning::TILE_SIZE as f64) < 0
    })
}

/// The way she walks after the one at `leader`: none while within `KEEP`; otherwise along the axis it lies furthest
/// along, or the other where that way is not hers to walk.
fn after(city: CityNow<'_>, at: Vec2, leader: Vec2) -> Vec2 {
    let to = leader - at;
    if to.length() <= KEEP {
        return Vec2::ZERO;
    }
    let along_x = Vec2::new(base::floats::signf(to.x()), 0.0);
    let along_y = Vec2::new(0.0, base::floats::signf(to.y()));
    let ways = if to.y().abs() >= to.x().abs() {
        [along_y, along_x]
    } else {
        [along_x, along_y]
    };
    ways.into_iter()
        .find(|way| *way != Vec2::ZERO && may_walk(city, at, *way))
        .unwrap_or(Vec2::ZERO)
}

/// One watch: she goes to and fro about the spot until a row of the three is in her view, then walks as `walk` says, and
/// every one of them is watched until all are gone or the watch is over.
fn watch(
    (city_seed, run_seed): (i64, i64),
    spot: &Spot,
    walk: Walk,
    asked: Asked,
    tally: &mut Tally,
) {
    let query = format!("{QUERY}&at={},{}", spot.her.x(), spot.her.y());
    let mut play = rig::play(city_seed, run_seed, &query);
    let watch_for = if spot.kind == Kind::TowardAField {
        WATCH_FOR_TOWARD_A_FIELD
    } else {
        WATCH_FOR
    };
    let mut heading = spot.heading;
    let mut watched: BTreeMap<EventId, Watched> = BTreeMap::new();
    let mut leader: Option<EventId> = None;
    let mut walks_its_way = false;
    let mut since_a_car: Option<f64> = None;
    let mut known: BTreeSet<EventId> = play.events().living().ids().iter().copied().collect();
    let mut sent: BTreeSet<EventId> = BTreeSet::new();
    let mut of_the_column: BTreeSet<EventId> = BTreeSet::new();
    for number in 0..((WAIT_FOR_ONE + watch_for) / STEP).round() as usize {
        let her = rig::her(&play);
        let city = play.city().now();
        let mut going = heading;
        if walks_its_way {
            let led = leader.and_then(|id| play.events().living().now(id));
            if walk == Walk::AfterIt && led.is_some() {
                going = led.map_or(Vec2::ZERO, |led| after(city, her, led.place));
            } else if walk == Walk::WithIt
                && led.is_some_and(|led| waits_for(city, her, heading, (led.place, led.facing)))
            {
                going = Vec2::ZERO;
            }
        } else if (number as f64 * STEP / EACH_WAY) as usize % 2 == 1 {
            // About her place, one way and back.
            going = -going;
        }
        if !may_walk(city, her, going) {
            going = Vec2::ZERO;
        }
        let owed = play.events().owed();
        rig::step(&mut play, going, false);
        let was_sent = play.events().owed() < owed;
        let her = rig::her(&play);
        let picture = rig::picture(&play);
        let plans = kept_clear(&play);
        let city = play.city().now();
        let living = play.events().living();
        // The column of the resistance's story comes three trucks in one step; the director sends one truck at a time.
        let new: Vec<EventId> = living
            .ids()
            .iter()
            .copied()
            .filter(|id| !known.contains(id))
            .collect();
        let trucks = new
            .iter()
            .filter(|id| living.now(**id).is_some_and(|now| now.row.id() == TRUCK))
            .count();
        if trucks > 1 {
            of_the_column.extend(new.iter().copied());
        }
        for id in living.ids() {
            let now = living.now(*id).expect("it is listed");
            if known.insert(*id) && was_sent {
                sent.insert(*id);
            }
            if of_the_column.contains(id) != (asked == Asked::TheColumn)
                && row_is_a_truck(now.row.id())
            {
                continue;
            }
            // A car of these two is held to the road however it came; a dog walker counts where it was sent.
            let row = now.row.id();
            let is_watched = CARS.contains(&row) || (ROWS.contains(&row) && sent.contains(id));
            if is_watched {
                watched.entry(*id).or_insert_with(|| Watched {
                    row: row.to_owned(),
                    axis: now.facing,
                    last: None,
                    last_axis: now.facing,
                    was_seen: false,
                    gone: false,
                    still: 0.0,
                    seen_for: 0.0,
                    turned_a_corner_live: false,
                    in_a_box: false,
                    boxes_left: 0,
                    faults: BTreeMap::new(),
                });
            }
        }
        for (id, one) in &mut watched {
            if one.gone {
                continue;
            }
            let now = living.now(*id).filter(|now| now.phase != EventPhase::Gone);
            let Some(now) = now.filter(|_| living.ids().contains(id)) else {
                one.gone = true;
                if one.was_seen {
                    let last = one.last.unwrap_or_default();
                    one.fault(
                        "gone",
                        format!(
                            "gone in her view at {:?}, {:.0} px from her",
                            city.world_to_tile(last),
                            last.distance_to(her)
                        ),
                    );
                }
                continue;
            };
            let place = now.place;
            if walk != Walk::On
                && leader.is_none()
                && walks_its_way
                && one.axis.dot(heading) < 0.0
                && (place - her).dot(heading) < -16.0
            {
                leader = Some(*id);
                tally.followed += 1;
                heading = -heading;
            }
            let car = base::Rect::new(
                place.x() - CAR_BOX * 0.5,
                place.y() - CAR_BOX * 0.5,
                CAR_BOX,
                CAR_BOX,
            );
            let seen = picture.intersects(car);
            let is_leaving = now.phase == EventPhase::Leaving;
            if seen {
                one.look_at(city, place, now.facing, is_leaving);
            }
            if !is_leaving {
                for plan in &plans {
                    let within = plan.row().field_reach() - 1.0;
                    if plan.distance_from(place) < within {
                        one.fault(
                            "field",
                            format!(
                                "live inside {}'s field at {:?}, {:.0} px from it",
                                plan.row().id(),
                                city.world_to_tile(place),
                                plan.distance_from(place)
                            ),
                        );
                    }
                }
            }
            one.last = Some(place);
            one.last_axis = now.facing;
            one.was_seen = seen;
        }
        walks_its_way |= watched.values().any(|one| one.seen_for > 0.0);
        let cars = || watched.values().filter(|one| one.is_a_car());
        if cars().any(|one| one.seen_for > 0.0) {
            let since = since_a_car.get_or_insert(0.0);
            *since += STEP;
            if *since >= watch_for || cars().all(|one| one.gone) {
                break;
            }
        } else if number as f64 * STEP >= WAIT_FOR_ONE {
            break;
        }
        assert!(play.end().is_none(), "the day ended under the watch");
    }
    for one in watched.values() {
        if one.seen_for > 0.0 {
            *tally.seen_by_row.entry(one.row.clone()).or_insert(0) += 1;
            tally.seen += 1;
            tally.cars_seen += usize::from(one.is_a_car());
            tally.long_watched += usize::from(one.is_a_car() && one.seen_for > LONG_WATCH);
            tally.turned_corners += usize::from(one.turned_a_corner_live);
            tally.two_boxes += usize::from(one.boxes_left >= 2);
        }
        for said in one.faults.values() {
            tally.faults.push(format!(
                "city {city_seed}, {}, {:?}, her at {:?} heading {:?}, {walk:?}: {said}",
                one.row, spot.kind, spot.her, spot.heading
            ));
        }
    }
}
