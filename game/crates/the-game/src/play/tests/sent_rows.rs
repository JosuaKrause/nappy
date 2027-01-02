//! **A row the director sends ahead of her keeps to its ground for as long as she can see it, with her walking, and never
//! vanishes in her view**: a police patrol or a military convoy is never seen on paving or off the carriageway, never
//! stands two seconds while leaving, and never turns by more than a quarter turn in one step; no sent row, the dog walker
//! included, is gone on a step after one it was in her view; and no sent row still live comes inside the field a placed
//! lethal row keeps clear.
//!
//! The old suite is `tests/test_sent_rows_keep_to_the_road.gd`: its cities and run seeds, day 13, its places found from
//! the map's ground (`places`), its three walks and its bounds, and one row a watch, which the director sends her once.
//! On a walk she keeps her heading; or walks the way of the row once it came toward her and passed her, waiting for it
//! between crossings; or follows it wherever it goes. Toward a field a reversing lorry stands past the second box.
//!
//! **It stands in the root's own tests**, not in `tests/`: handing the director its one row and laying the lorry are
//! no seams of `Play` ([`crate::Events::send_once`], [`crate::Events::lay`]).
//!
//! Without `OLD_SWEEPS=all` three watches are walked, one for each row, two of them toward a field: a truck that leaves
//! where she walks after it, a patrol car at a field kept clear, and a dog walker who leaves. With it, every place of
//! every city with the rows and walks the old suite walked there; a kind of place, row and walk that sees its row at
//! none of its places fails, and so do the old suite's other guards against watching nothing.

use super::STEP;
use super::real_day::{self as rig, is_the_large_set_asked_for};
use crate::Play;
use base::{Vec2, tuning};
use facts::{CityNow, EventId, EventPlan, Mover, WorldMap};
use ports::{EventPhase, LiveEvents as _};
use std::collections::{BTreeMap, BTreeSet};

mod places;

use places::{Kind, Spot};

/// The cities, and the run's seed for each.
const CITIES: [(i64, i64); 3] = [(4242, 2), (90210, 5), (71, 2)];
/// The day the rows are owed on: one the convoy comes on.
const QUERY: &str = "day=13&invincible";
const PATROL: &str = "police_patrol";
const TRUCK: &str = "military_convoy";
const WALKER: &str = "dog_walker";
const CARS: [&str; 2] = [PATROL, TRUCK];
const ROWS: [&str; 3] = [PATROL, TRUCK, WALKER];
const LORRY: &str = "reversing_lorry";
/// Seconds of her walking before the row is due, then how long a watch waits for it to be there, and the most it
/// watches one, and one toward a field, in seconds.
const FIRST_AFTER: f64 = 0.5;
const WAIT_FOR_ONE: f64 = 20.0;
const WATCH_FOR: f64 = 48.0;
const WATCH_FOR_TOWARD_A_FIELD: f64 = 64.0;
/// How long she goes to and fro about her place for the column to come into her view, and how long each way of it takes,
/// in seconds.
const WAIT_FOR_THE_COLUMN: f64 = 200.0;
const EACH_WAY: f64 = 2.0;
/// Watched longer than this, a car was followed a good while.
const LONG_WATCH: f64 = 15.0;
/// How long a car leaving may stand in her view before it counts as standing, and how long one seen leaving is seen
/// longer than the departure's backstop of 6 s.
const STANDS_FOR: f64 = 2.0;
const LONG_LEAVING: f64 = 6.0;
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

/// What a watch is handed.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Sends {
    /// The director sends her this row once, and the watch holds it.
    Once(&'static str),
    /// Nothing is handed to the director: the watch holds the trucks of the column of the resistance's story, which
    /// come three in one step.
    TheColumn,
}

/// The rows and walks the old suite walked from a place of this kind.
fn watches_of(kind: Kind) -> Vec<(&'static str, Walk)> {
    match kind {
        Kind::Plain => ROWS
            .iter()
            .flat_map(|row| [Walk::On, Walk::WithIt, Walk::AfterIt].map(|walk| (*row, walk)))
            .collect(),
        Kind::BeforeAPavedBox | Kind::BeforeAStub | Kind::BeforeACorner => {
            CARS.map(|row| (row, Walk::AfterIt)).to_vec()
        }
        Kind::PastAPavedBox => CARS.map(|row| (row, Walk::WithIt)).to_vec(),
        Kind::TowardAField => vec![
            (PATROL, Walk::WithIt),
            (TRUCK, Walk::AfterIt),
            (WALKER, Walk::AfterIt),
        ],
    }
}

/// One watch of the city of `city`, at the place of `kind` at `her`, as the everyday check asks it: its row is there
/// to be seen, and nothing it does breaks a rule.
fn one_watch(city: (i64, i64), kind: Kind, her: Vec2, row: &'static str, walk: Walk) -> Tally {
    let play = rig::play(city.0, city.1, QUERY);
    let spot = places::of(play.city().now())
        .into_iter()
        .find(|spot| spot.kind == kind && spot.her == her)
        .expect("the place the watch is walked from");
    let mut tally = Tally::default();
    watch(city, &spot, walk, Sends::Once(row), &mut tally);
    assert!(
        tally.of(&tally.seen_as_sent, &format!("{kind:?} {row} {walk:?}")) > 0,
        "a {row} was sent and seen: {tally:?}"
    );
    assert!(tally.faults.is_empty(), "{}", tally.faults.join("\n"));
    tally
}

/// A truck that passes her short of a street that ends, which she walks after for a good while.
#[test]
fn a_sent_truck_keeps_to_its_ground_and_is_never_gone_in_her_view() {
    let her = Vec2::new(6748.0, 3408.0);
    let tally = one_watch((90210, 5), Kind::BeforeAStub, her, TRUCK, Walk::AfterIt);
    assert!(tally.long_watched > 0, "it was watched long: {tally:?}");
}

/// A patrol car that passes her toward a lethal row's field, which refuses it the leg past it.
#[test]
fn a_sent_patrol_car_keeps_out_of_a_field_kept_clear() {
    let her = Vec2::new(4816.0, 4422.0);
    one_watch((71, 2), Kind::TowardAField, her, PATROL, Walk::WithIt);
}

/// A dog walker that comes toward such a field, turns from it and leaves where she watches him, for longer than the
/// departure's backstop.
#[test]
fn a_sent_dog_walker_is_never_gone_in_her_view_as_it_leaves() {
    let her = Vec2::new(560.0, 6918.0);
    let tally = one_watch((4242, 2), Kind::TowardAField, her, WALKER, Walk::AfterIt);
    assert!(
        tally.of(&tally.long_leaving, WALKER) > 0,
        "she watched him leave: {tally:?}"
    );
}

/// A truck of day 13's column comes to the city's south edge with her walking after it, drives on over the bridge as the
/// crowd's cars do, and is gone only out of her sight: city 4242, run seed 2, from her place at (4924, 5568).
#[test]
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
        Sends::TheColumn,
        &mut tally,
    );
    assert!(tally.cars_seen > 0, "the column was seen: {tally:?}");
    assert!(tally.faults.is_empty(), "{}", tally.faults.join("\n"));
}

/// The old suite's large set, every place of every city, with a thread to a city since each takes minutes.
#[test]
fn every_place_of_every_city_holds_its_sent_rows() {
    if !is_the_large_set_asked_for() {
        return;
    }
    let by_city: Vec<(Vec<Spot>, Tally)> = std::thread::scope(|scope| {
        let walks = CITIES.map(|city| scope.spawn(move || every_place_of(city)));
        walks
            .into_iter()
            .map(|walk| walk.join().expect("the city was watched"))
            .collect()
    });
    let mut spots = Vec::new();
    let mut tally = Tally::default();
    for (of_the_city, watched) in by_city {
        spots.extend(of_the_city);
        tally.add(watched);
    }
    println!("{} places; {tally:#?}", spots.len());
    assert_nothing_is_empty(&spots, &tally);
    assert!(tally.faults.is_empty(), "{}", tally.faults.join("\n"));
}

fn every_place_of(city: (i64, i64)) -> (Vec<Spot>, Tally) {
    let play = rig::play(city.0, city.1, QUERY);
    let spots = places::of(play.city().now());
    let mut tally = Tally::default();
    for spot in &spots {
        for (row, walk) in watches_of(spot.kind) {
            watch(city, spot, walk, Sends::Once(row), &mut tally);
        }
    }
    (spots, tally)
}

/// The old suite's guards against watching nothing.
fn assert_nothing_is_empty(spots: &[Spot], tally: &Tally) {
    let kinds = [
        Kind::Plain,
        Kind::BeforeAPavedBox,
        Kind::BeforeAStub,
        Kind::BeforeACorner,
        Kind::PastAPavedBox,
        Kind::TowardAField,
    ];
    let mut empty: Vec<String> = kinds
        .iter()
        .filter(|kind| !spots.iter().any(|spot| spot.kind == **kind))
        .map(|kind| format!("no place {kind:?}"))
        .collect();
    for row in ROWS {
        for vertical in ["up", "across"] {
            if tally.of(&tally.sent_by_axis, &format!("{row} {vertical}")) == 0 {
                empty.push(format!("no {row} sent on a street {vertical}"));
            }
        }
    }
    // A watch is a kind of place, a row and a walk, and it walks every place of its kind: at one place alone the
    // director may find nowhere to send the row from, so it is the watch that has to see one.
    for kind in kinds {
        for (row, walk) in watches_of(kind) {
            if tally.of(&tally.seen_as_sent, &format!("{kind:?} {row} {walk:?}")) == 0 {
                empty.push(format!(
                    "no {row} sent and seen at a place {kind:?}, {walk:?}"
                ));
            }
        }
    }
    for row in CARS {
        if tally.of(&tally.three_legs, row) == 0 {
            empty.push(format!(
                "no {row} watched over three legs before a dead end"
            ));
        }
        if tally.of(&tally.corners, row) == 0 {
            empty.push(format!("no {row} turning a corner live before a dead end"));
        }
    }
    if tally.long_watched == 0 {
        empty.push("no car watched long".to_owned());
    }
    if tally.followed == 0 {
        empty.push("none walked with or after".to_owned());
    }
    // The old suite also saw a patrol leaving for long toward a field, on a map with nothing planned but the lorry; on a
    // day with its plans none does.
    if tally.of(&tally.long_leaving, WALKER) == 0 {
        empty.push(format!("no {WALKER} seen leaving for long toward a field"));
    }
    assert!(empty.is_empty(), "watched nothing: {}", empty.join("; "));
}

/// What the watches came to.
#[derive(Debug, Default)]
struct Tally {
    /// The rows sent for that were in her view, by the kind of place, the row and the walk.
    seen_as_sent: BTreeMap<String, usize>,
    sent_by_axis: BTreeMap<String, usize>,
    cars_seen: usize,
    long_watched: usize,
    followed: usize,
    /// Cars that turned a corner while still live, and that drove out of two boxes, in her view, before a dead end.
    corners: BTreeMap<String, usize>,
    three_legs: BTreeMap<String, usize>,
    /// Rows seen leaving for longer than the departure's backstop, toward a field.
    long_leaving: BTreeMap<String, usize>,
    faults: Vec<String>,
}

impl Tally {
    fn of(&self, map: &BTreeMap<String, usize>, key: &str) -> usize {
        map.get(key).copied().unwrap_or(0)
    }

    fn count(map: &mut BTreeMap<String, usize>, key: &str) {
        *map.entry(key.to_owned()).or_insert(0) += 1;
    }

    /// What another city's watches came to, on top.
    fn add(&mut self, other: Self) {
        for (into, from) in [
            (&mut self.seen_as_sent, other.seen_as_sent),
            (&mut self.sent_by_axis, other.sent_by_axis),
            (&mut self.corners, other.corners),
            (&mut self.three_legs, other.three_legs),
            (&mut self.long_leaving, other.long_leaving),
        ] {
            for (key, count) in from {
                *into.entry(key).or_insert(0) += count;
            }
        }
        self.cars_seen += other.cars_seen;
        self.long_watched += other.long_watched;
        self.followed += other.followed;
        self.faults.extend(other.faults);
    }
}

/// One sent row as she sees it: what it did on the steps it was in her view.
struct Watched {
    row: String,
    /// The row the watch sent for, and not another car of the street.
    is_the_one: bool,
    axis: Vec2,
    last: Option<Vec2>,
    last_axis: Vec2,
    was_seen: bool,
    gone: bool,
    still: f64,
    seen_for: f64,
    seen_leaving_for: f64,
    /// Whether it turned a corner in her view while it was not leaving.
    turned_a_corner_live: bool,
    in_a_box: bool,
    boxes_left: usize,
    /// What went wrong, each kind once.
    faults: BTreeMap<&'static str, String>,
}

impl Watched {
    fn new(row: &str, is_the_one: bool, facing: Vec2) -> Self {
        Self {
            row: row.to_owned(),
            is_the_one,
            axis: facing,
            last: None,
            last_axis: facing,
            was_seen: false,
            gone: false,
            still: 0.0,
            seen_for: 0.0,
            seen_leaving_for: 0.0,
            turned_a_corner_live: false,
            in_a_box: false,
            boxes_left: 0,
            faults: BTreeMap::new(),
        }
    }

    fn is_a_car(&self) -> bool {
        CARS.contains(&self.row.as_str())
    }

    fn fault(&mut self, what: &'static str, said: String) {
        self.faults.entry(what).or_insert(said);
    }

    /// What it does on a step it is in her view, at `place`.
    fn look_at(&mut self, city: CityNow<'_>, place: Vec2, facing: Vec2, is_leaving: bool) {
        self.seen_for += STEP;
        if is_leaving {
            self.seen_leaving_for += STEP;
        }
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
        // Past the map's north and south edge the main road goes on, through the tunnel and over the bridge.
        let is_on_its_way_out = |tile: base::Cell| {
            let in_the_row = base::Cell::new(tile.x, tile.y.clamp(0, city.size_in_tiles().y - 1));
            in_the_row != tile
                && city.in_bounds(in_the_row)
                && city.map.street_kind_at(true, in_the_row) == base::StreetKind::Main
                && city.is_carriageway(in_the_row)
        };
        for along in [-HALF_LENGTH, 0.0, HALF_LENGTH] {
            let under = city.world_to_tile(place + facing * along);
            if !is_on_its_way_out(under) && !city.map.is_driveable_at(true, under) {
                self.fault("paving", format!("on paving at {under:?}"));
            }
        }
        let tile = city.world_to_tile(place);
        if !is_on_its_way_out(tile) && (!city.in_bounds(tile) || !city.is_carriageway(tile)) {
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
fn kept_clear(play: &Play) -> Vec<EventPlan> {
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

/// The rows that came since the walk began, told apart from one that stood as the day dawned: a sent copy says so of
/// its row.
struct Came {
    known: BTreeSet<EventId>,
    of_the_column: BTreeSet<EventId>,
}

impl Came {
    fn of(play: &Play) -> Self {
        Self {
            known: play.events().living().ids().iter().copied().collect(),
            of_the_column: BTreeSet::new(),
        }
    }

    /// Adds what this step brought to what is watched.
    fn take(&mut self, play: &Play, sends: Sends, watched: &mut BTreeMap<EventId, Watched>) {
        let living = play.events().living();
        let ids = living.ids();
        let new: Vec<EventId> = ids
            .iter()
            .copied()
            .filter(|id| !self.known.contains(id))
            .collect();
        let trucks = new
            .iter()
            .filter(|id| living.now(**id).is_some_and(|now| now.row.id() == TRUCK))
            .count();
        if trucks > 1 {
            self.of_the_column.extend(new.iter().copied());
        }
        for id in ids {
            let now = living.now(*id).expect("it is listed");
            let is_new = self.known.insert(*id);
            let row = now.row.id();
            let in_the_column = self.of_the_column.contains(id);
            // The column's trucks are held by their own watch alone, since they break the rules at the city's edge.
            if row == TRUCK && in_the_column != (sends == Sends::TheColumn) {
                continue;
            }
            let is_the_one = match sends {
                Sends::Once(sent) => is_new && row == sent && now.row.is_sent_ahead(),
                Sends::TheColumn => in_the_column,
            };
            // A car of the two is held to the road however it came.
            if is_the_one || CARS.contains(&row) {
                watched
                    .entry(*id)
                    .or_insert_with(|| Watched::new(row, is_the_one, now.facing));
            }
        }
    }
}

/// One watch: she walks from the spot with the row sent to her, and every car of the two rows and the one sent are
/// watched until the one sent is gone or the watch is over.
fn watch(
    (city_seed, run_seed): (i64, i64),
    spot: &Spot,
    walk: Walk,
    sends: Sends,
    tally: &mut Tally,
) {
    let query = format!("{QUERY}&at={},{}", spot.her.x(), spot.her.y());
    let mut play = rig::play(city_seed, run_seed, &query);
    if let Sends::Once(id) = sends {
        let row = rig::row(&play, id);
        rig::send_once(&mut play, &row, FIRST_AFTER);
    }
    if let Some(at) = spot.lorry {
        let lorry = EventPlan::new(&rig::row(&play, LORRY), at, &[]);
        assert!(lorry.keeps_its_field_clear(), "the lorry's field is kept");
        rig::lay(&mut play, lorry);
    }
    let watch_for = if spot.kind == Kind::TowardAField {
        WATCH_FOR_TOWARD_A_FIELD
    } else {
        WATCH_FOR
    };
    let mut heading = spot.heading;
    let mut watched: BTreeMap<EventId, Watched> = BTreeMap::new();
    let mut leader: Option<EventId> = None;
    let mut came = Came::of(&play);
    let mut since: Option<f64> = None;
    let wait = match sends {
        Sends::Once(_) => FIRST_AFTER + WAIT_FOR_ONE,
        Sends::TheColumn => WAIT_FOR_THE_COLUMN,
    };
    for number in 0..((wait + watch_for) / STEP).round() as usize {
        let her = rig::her(&play);
        let city = play.city().now();
        let led = leader.and_then(|id| play.events().living().now(id));
        let mut going = heading;
        if walk == Walk::AfterIt && leader.is_some() {
            going = led.map_or(Vec2::ZERO, |led| after(city, her, led.place));
        } else if walk == Walk::WithIt
            && led.is_some_and(|led| waits_for(city, her, heading, (led.place, led.facing)))
        {
            going = Vec2::ZERO;
        }
        // The column is waited for about her place, one way and back.
        if sends == Sends::TheColumn
            && since.is_none()
            && (number as f64 * STEP / EACH_WAY) as usize % 2 == 1
        {
            going = -going;
        }
        if !may_walk(city, her, going) {
            going = Vec2::ZERO;
        }
        rig::step(&mut play, going, false);
        came.take(&play, sends, &mut watched);
        let her = rig::her(&play);
        let picture = rig::picture(&play);
        let plans = kept_clear(&play);
        let city = play.city().now();
        let living = play.events().living();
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
                && one.is_the_one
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
        let the_ones = || watched.values().filter(|one| one.is_the_one);
        match sends {
            Sends::Once(_) => {
                if the_ones().next().is_some() {
                    let since = since.get_or_insert(0.0);
                    *since += STEP;
                    if *since >= watch_for || the_ones().all(|one| one.gone) {
                        break;
                    }
                } else if number as f64 * STEP >= wait {
                    break;
                }
            }
            Sends::TheColumn => {
                if the_ones().any(|one| one.seen_for > 0.0) {
                    let since = since.get_or_insert(0.0);
                    *since += STEP;
                    if *since >= watch_for || the_ones().all(|one| one.gone) {
                        break;
                    }
                } else if number as f64 * STEP >= wait {
                    break;
                }
            }
        }
        assert!(play.end().is_none(), "the day ended under the watch");
    }
    note(city_seed, spot, walk, &watched, tally);
}

/// Adds what one watch saw to `tally`.
fn note(
    city_seed: i64,
    spot: &Spot,
    walk: Walk,
    watched: &BTreeMap<EventId, Watched>,
    tally: &mut Tally,
) {
    let axis = if spot.heading.y().abs() > spot.heading.x().abs() {
        "up"
    } else {
        "across"
    };
    let dead_end = matches!(
        spot.kind,
        Kind::BeforeAPavedBox | Kind::BeforeAStub | Kind::BeforeACorner
    );
    for one in watched.values() {
        let kind = format!("{:?}", spot.kind);
        if one.is_the_one {
            Tally::count(&mut tally.sent_by_axis, &format!("{} {axis}", one.row));
        }
        if one.seen_for > 0.0 {
            if one.is_the_one {
                Tally::count(
                    &mut tally.seen_as_sent,
                    &format!("{kind} {} {walk:?}", one.row),
                );
            }
            tally.cars_seen += usize::from(one.is_a_car());
            tally.long_watched += usize::from(one.is_a_car() && one.seen_for > LONG_WATCH);
            if dead_end && one.turned_a_corner_live {
                Tally::count(&mut tally.corners, &one.row);
            }
            if dead_end && one.boxes_left >= 2 {
                Tally::count(&mut tally.three_legs, &one.row);
            }
            if spot.kind == Kind::TowardAField && one.seen_leaving_for > LONG_LEAVING {
                Tally::count(&mut tally.long_leaving, &one.row);
            }
        }
        for said in one.faults.values() {
            tally.faults.push(format!(
                "city {city_seed}, {}, {:?}, her at {:?} heading {:?}, {walk:?}: {said}",
                one.row, spot.kind, spot.her, spot.heading
            ));
        }
    }
}
