//! **No step off the curb of a crosswalk is into a moving event car**, whichever way it comes onto it: past a junction
//! straight on, or round its corner, for the patrol, the fire engine and the van, whose driving is one, with the baby
//! awake and asleep. And one that has stopped for her strikes nobody until it drives again. Replaces
//! `tests/test_event_car_step_out.gd`. Without `OLD_SWEEPS=all` the van's sweep is asked, the patrol's onto the main road
//! and the patrol standing; the fire truck's and the patrol's other sweep are left to it.

use crate::events::{Car, Road, STEP, lane_line};
use crate::rig::{
    MAIN_ROAD, eased, is_the_large_set_asked_for, on_a_street, street_map, turned_toward,
};
use crate::step_out::{HOLDS_SECONDS, JUNCTION};
use base::floats::{deg_to_rad, fposmod, lerpf};
use base::{Cell, Touched, Vec2, tuning};
use facts::CityMap;
use rows::EventDef;
use std::rc::Rc;

const ROWS: [&str; 3] = ["police_patrol", "fire_truck", "abduction"];
const ANGLES: [f64; 5] = [0.0, 30.0, -30.0, 45.0, -45.0];
/// How far before the junction the car's nose begins, and from how near to its nose or its tail she counts as close.
const FROM: f64 = 106.0;
const CLOSE: f64 = 86.0;
/// Within how many ticks of standing a car counts as only setting off.
const JUST_STOOD: u32 = 12;
/// How far behind the curb's edge she stands, in px: a little further than she gets while a car notices her, since
/// nearer than that an event's car stands for as long as she does, and is met driving by nobody.
const BEHIND_THE_EDGE: f64 = 2.7;

fn row_of(map: &CityMap, id: &str) -> Rc<EventDef> {
    Road::new(map).row(id)
}

fn way_of(vertical: bool) -> Vec2 {
    on_a_street(vertical, 0.0, 1.0)
}

/// **One that has stopped for her strikes nobody until it drives again**, nor as it sets off: she runs or walks out
/// before its nose on the open street, it stops, and she is still within the reach of a strike as she comes out of its
/// way on the far side. Before a junction it turns at it is over for her by then and comes back onto its line, so its
/// nose points at her longer than its way does.
fn one_that_stands_strikes_nobody(id: &str) {
    let map = street_map(MAIN_ROAD);
    let row = row_of(&map, id);
    let mut struck = Vec::new();
    let mut stood = 0;
    for vertical in [true, false] {
        for before_its_nose in (18..48).step_by(3) {
            stood += she_goes_before(
                &map,
                &row,
                vertical,
                false,
                f64::from(before_its_nose),
                &mut struck,
            );
        }
        for before_its_nose in (60..115).step_by(5) {
            stood += she_goes_before(
                &map,
                &row,
                vertical,
                true,
                f64::from(before_its_nose),
                &mut struck,
            );
        }
    }
    assert!(
        struck.is_empty(),
        "{id} strikes nobody while it stands: {struck:?}"
    );
    assert!(stood > 0, "{id} stood for her there");
}

/// She goes over the street from the curb once the car's nose is `before_its_nose` px short of her, walking and
/// running: just past where it sets off, or before its turn at the next junction. How often it stood for her, and into
/// `struck` each time it struck her then.
fn she_goes_before(
    map: &CityMap,
    row: &Rc<EventDef>,
    vertical: bool,
    before_its_turn: bool,
    before_its_nose: f64,
    struck: &mut Vec<String>,
) -> u32 {
    let street = map.lattice().streets(vertical);
    let crossing = map.lattice().cross_streets(vertical);
    let line = lane_line(map, vertical, 2, 1.0);
    let ground = row.vehicle_ground().expect("a row that drives");
    let half = ground.half_length(vertical);
    let runs = if before_its_turn { 160.0 } else { 60.0 };
    let stands = if before_its_turn {
        crossing.start_px(3) - 50.0
    } else {
        crossing.end_px(2) + 10.0 + 2.0 * half + runs + before_its_nose
    };
    let begins = stands - half - runs - before_its_nose;
    let from = on_a_street(vertical, line, begins);
    let mut path = vec![from, on_a_street(vertical, line, begins + 800.0)];
    if before_its_turn {
        let way = way_of(vertical);
        let out = Vec2::new(way.y(), -way.x());
        let junction = if vertical {
            Cell::new(2, 3)
        } else {
            Cell::new(3, 2)
        };
        path = Road::new(map).way_through(row, junction, from, way, out);
        let last = path[path.len() - 1];
        path.push(last + out * 260.0);
    }
    let mut stood = 0;
    for pace in [tuning::WALK_SPEED, tuning::RUN_SPEED] {
        let mut road = Road::new(map);
        let going = on_a_street(vertical, -(line - street.middle_px(2)).signum() * pace, 0.0);
        let over = -going.normalized() * (street.road_px() * 0.5 + 14.0);
        let mut at = on_a_street(vertical, street.middle_px(2), stands) + over;
        road.put_her(at, going.normalized(), Vec2::ZERO);
        let mut car = road.car(row, &path);
        let (mut still, mut stood_at, mut sets_out) = (0_u32, None::<u32>, None::<u32>);
        for i in 0..900 {
            // It is on its way at its own speed before she sets out.
            if sets_out.is_none() && car.place().distance_to(path[0]) >= runs {
                sets_out = Some(i);
            }
            if sets_out.is_some_and(|out| i > out + 150) {
                break;
            }
            let moves = if sets_out.is_some() {
                going
            } else {
                Vec2::ZERO
            };
            at += moves * STEP;
            road.put_her(at, going.normalized(), moves);
            road.wish_follows(STEP);
            let was = car.place();
            road.step(&mut car);
            still = if car.place() == was { still + 1 } else { 0 };
            stood += u32::from(still == 3 && i > 10);
            if still >= 3 {
                stood_at = Some(i);
            }
            if road.strikes(&car) {
                if stood_at.is_some_and(|stood_at| i - stood_at <= JUST_STOOD) {
                    struck.push(format!(
                        "up {vertical}, {before_its_nose} px before its nose at {pace} px/s"
                    ));
                }
                break;
            }
        }
    }
    stood
}

/// What met her, or nothing, and whether the car was near as she stepped out.
struct Found {
    met: &'static str,
    near: bool,
}

/// The car's way: down its street to the junction, over it or round its corner as `row` drives one, and on.
fn route(road: &Road, row: &EventDef, vertical: bool, turning: f64) -> Vec<Vec2> {
    let map = road.city().map;
    let line = lane_line(map, vertical, 2, 1.0);
    let ground = row.vehicle_ground().expect("a row that drives");
    let from =
        map.lattice().cross_streets(vertical).start_px(2) - FROM - ground.half_length(vertical);
    let way = way_of(vertical);
    let out = if turning == 0.0 {
        way
    } else {
        on_a_street(!vertical, 0.0, turning)
    };
    let mut path = road.way_through(row, JUNCTION, on_a_street(vertical, line, from), way, out);
    let last = path[path.len() - 1];
    path.push(last + out * 300.0);
    path
}

#[derive(Clone, Copy, Debug)]
struct Case {
    vertical: bool,
    turning: f64,
    curb: f64,
    still_waited_for: bool,
    turned: f64,
    number: u32,
}

fn she_steps_out(map: &CityMap, row: &Rc<EventDef>, case: Case) -> Found {
    let mut road = Road::new(map);
    let lattice = map.lattice();
    let over_up = if case.turning == 0.0 {
        case.vertical
    } else {
        !case.vertical
    };
    let street = lattice.streets(over_up);
    let crossing = lattice.cross_streets(over_up);
    let way = if case.turning == 0.0 {
        1.0
    } else {
        case.turning
    };
    let paint = if way > 0.0 {
        crossing.end_px(2) - crossing.sidewalk_px()
    } else {
        crossing.start_px(2)
    };
    let low = street.start_px(2) + street.sidewalk_px();
    let across = if case.curb < 0.0 {
        low - BEHIND_THE_EDGE
    } else {
        low + street.road_px() + BEHIND_THE_EDGE
    };
    let number = f64::from(case.number);
    let mut at = on_a_street(
        over_up,
        across,
        paint + crossing.sidewalk_px() * fposmod(number * 0.382, 1.0),
    );
    let over = on_a_street(over_up, -case.curb, 0.0);
    let steps = over.rotated(deg_to_rad(case.turned));
    let mut faces = if case.number % 2 == 0 {
        over
    } else {
        on_a_street(over_up, 0.0, way)
    };
    road.put_her(at, faces, Vec2::ZERO);
    if !case.still_waited_for {
        road.wish_follows(HOLDS_SECONDS);
    }
    let path = route(&road, row, case.vertical, case.turning);
    let mut car = road.car(row, &path);
    // From its nose at the junction's edge to it well past her, by how far this row drives.
    let long = row
        .vehicle_ground()
        .expect("a row that drives")
        .half_length(false);
    let steps_at = lerpf(70.0, 242.0 + 2.0 * long, fposmod(number * 0.618, 1.0));
    let travel = *map.ground_rule().travel();
    let mut going = Vec2::ZERO;
    let mut after = None::<u32>;
    let mut found = Found {
        met: "",
        near: false,
    };
    let crosses = (street.road_px() / tuning::RUN_SPEED / STEP).ceil() as u32;
    let mut driven = 0.0;
    for i in 0..720 {
        if after.is_none() && (driven >= steps_at || i == 300) {
            after = Some(i);
            found.near = car.place().distance_to(at) < CLOSE + long;
        }
        if let Some(after) = after {
            if i > after + crosses {
                break;
            }
            going = eased(&travel, going, steps, tuning::RUN_SPEED, STEP);
            at += going * STEP;
            faces = turned_toward(faces, steps, STEP);
        }
        road.put_her(at, faces, going);
        road.wish_follows(STEP);
        if !road.is_level_with_a_crosswalk(over_up) {
            break;
        }
        road.wake_the_baby(case.number % 3 != 0);
        let was = car.place();
        road.step(&mut car);
        driven += was.distance_to(car.place());
        if road.strikes(&car) {
            found.met = "struck";
            break;
        }
        if touches(&road, &car) != Touched::None {
            if touches(&road, &car) == Touched::FrontOrSide && !car.place().is_equal_approx(was) {
                found.met = "touched";
            }
            break;
        }
    }
    found
}

fn touches(road: &Road, car: &Car) -> Touched {
    let ground = &road.her().ground;
    car.touch().there(car.place(), car.facing()).side_touched(
        ground,
        ground.middle(),
        ground.stroller(),
    )
}

/// Every step off the curb for one row, on the city whose main road up the screen is `main_road`: with the main road at
/// the junction, only a car that turns onto it gives way on it, so only those are asked.
fn no_step_off_the_curb_meets(id: &str, main_road: i64, onto_the_main_road: bool) {
    let map = street_map(main_road);
    let row = row_of(&map, id);
    let mut met = Vec::new();
    let (mut number, mut close) = (0, 0);
    let verticals: &[bool] = if onto_the_main_road {
        &[false]
    } else {
        &[true, false]
    };
    let turnings: &[f64] = if onto_the_main_road {
        &[-1.0, 1.0]
    } else {
        &[0.0, -1.0, 1.0]
    };
    for &vertical in verticals {
        for &turning in turnings {
            for curb in [-1.0, 1.0] {
                for still_waited_for in [false, true] {
                    for turned in ANGLES {
                        number += 1;
                        let case = Case {
                            vertical,
                            turning,
                            curb,
                            still_waited_for,
                            turned,
                            number,
                        };
                        let found = she_steps_out(&map, &row, case);
                        close += u32::from(found.near);
                        if !found.met.is_empty() {
                            met.push(format!("{}: {case:?}", found.met));
                        }
                    }
                }
            }
        }
    }
    assert!(
        met.is_empty(),
        "{id} meets her on {} steps off the curb:\n{}",
        met.len(),
        met.join("\n")
    );
    // The van stops for its man as it sees her, so it is seldom near her driving.
    let enough = if onto_the_main_road { 5 } else { 15 };
    assert!(
        close >= enough || id == "abduction",
        "she stepped out close to {id} driving {close} of {number} times"
    );
}

#[test]
fn a_patrol_car_that_stands_strikes_nobody() {
    one_that_stands_strikes_nobody(ROWS[0]);
}

#[test]
fn a_fire_truck_that_stands_strikes_nobody() {
    if is_the_large_set_asked_for() {
        one_that_stands_strikes_nobody(ROWS[1]);
    }
}

#[test]
fn no_step_off_the_curb_meets_a_patrol_car() {
    if is_the_large_set_asked_for() {
        no_step_off_the_curb_meets(ROWS[0], MAIN_ROAD, false);
    }
    // The street that runs up is the main road here, which only a car that turns onto it gives way on.
    no_step_off_the_curb_meets(ROWS[0], i64::from(JUNCTION.x), true);
}

#[test]
fn no_step_off_the_curb_meets_a_fire_truck() {
    if is_the_large_set_asked_for() {
        no_step_off_the_curb_meets(ROWS[1], MAIN_ROAD, false);
        no_step_off_the_curb_meets(ROWS[1], i64::from(JUNCTION.x), true);
    }
}

#[test]
fn no_step_off_the_curb_meets_the_van() {
    no_step_off_the_curb_meets(ROWS[2], MAIN_ROAD, false);
    no_step_off_the_curb_meets(ROWS[2], i64::from(JUNCTION.x), true);
}
