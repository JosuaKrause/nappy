//! How fast a car may go: one answer out of everything before it, and how it comes to that speed. Each case changes one
//! thing of a car that drives at 100 px a second on a clear road.

use super::lent::{Lent, Round};
use super::*;
use crate::cars::tests::a_crosswalk::JUNCTION;
use crate::cars::tests::bare_streets;
use ports::{PastHerAnswer, RoadBefore};

const STEP: f64 = 1.0 / 30.0;
const EASES_UP: f64 = CAR_ACCELERATE * STEP;
const BRAKES: f64 = tuning::CAR_BRAKE * STEP;

/// The car has stood a second at this junction, and what it is told of her is what the case says.
fn given(change: impl FnOnce(&mut Car, &mut LaneNow)) -> (Car, f64, f64) {
    let mut car = car();
    car.run_along(true);
    car.stood_at = Some(JUNCTION);
    car.has_stood = 1.0;
    let mut lane = lane(true, 700.0, 1.0);
    change(&mut car, &mut lane);
    let mut body = Lent::new(lane);
    let mut round = Round::new(bare_streets());
    round.with(|streets| car.give_way(&mut body, streets, STEP));
    let (wanted, by) = (body.wanted, body.by);
    (car, wanted.expect("a speed"), by.expect("a step"))
}

fn comes_to_a_stand_in(room: f64) -> f64 {
    (2.0 * CAR_ZEBRA_APPROACH_BRAKE * room).sqrt()
}

fn her_way(pace: f64, room: f64, may_set_off: bool) -> PastHerAnswer {
    PastHerAnswer {
        room,
        pace,
        may_set_off,
        is_worked_out: true,
        ..PastHerAnswer::NOTHING
    }
}

fn is(found: (Car, f64, f64), wanted: f64, by: f64, case: &str) -> Car {
    assert!(
        (found.1 - wanted).abs() < 1e-9,
        "{case}: {} of {wanted}",
        found.1
    );
    assert!(
        (found.2 - by).abs() < 1e-9,
        "{case}: by {} of {by}",
        found.2
    );
    found.0
}

#[test]
fn it_goes_no_faster_than_the_least_that_anything_before_it_allows() {
    let car = is(given(|_, _| {}), 150.0, EASES_UP, "a clear road");
    assert!(car.speeding_up);
    let found = given(|_, lane| lane.speed = 150.0);
    assert!(!is(found, 150.0, EASES_UP, "at its own speed").speeding_up);
    let found = given(|_, lane| lane.junction_hold = 40.0);
    is(found, comes_to_a_stand_in(40.0), BRAKES, "a junction");
    let found = given(|_, lane| (lane.junction_hold, lane.gate_hold) = (40.0, 30.0));
    is(found, comes_to_a_stand_in(30.0), BRAKES, "a boom");
    let found = given(|_, lane| lane.gap_ahead = 130.0);
    let least = car_least_gap();
    let speed = (130.0 - least) / tuning::CAR_HEADWAY_TIME;
    is(found, speed, BRAKES, "the car in front");
    // Its arc is taken at the speed of a turn, and it brakes to that speed where the arc begins.
    for run_up in [0.0, 50.0] {
        let found = given(|car, lane| {
            let street = super::super::super::turn::LaneOfATurn {
                runs_up: true,
                corridor: 3,
                lane: lane.lane,
                direction: 1.0,
            };
            let at = 700.0 + run_up;
            let turn = car
                .sizes
                .streets
                .lays()
                .about_face(street, lane.across(), at, None);
            (lane.turn, lane.run_up) = (Some(turn.now()), run_up);
            car.turn = Some(turn);
        });
        let to_the_arc = comes_to_a_stand_in(run_up);
        let wanted =
            (tuning::CAR_TURN_SPEED * tuning::CAR_TURN_SPEED + to_the_arc * to_the_arc).sqrt();
        let by = if wanted < 100.0 { BRAKES } else { EASES_UP };
        is(found, wanted.min(150.0), by, "its turn");
    }
    // A street shut further on: it comes to rest a half turn short of it.
    let car = car_up();
    let mut shut = lane(true, 700.0, 1.0);
    shut.blocked_in = Some(5);
    let room = car.room_to_stop_in(&shut, &Moves::default());
    assert!(comes_to_a_stand_in(room) < 150.0 && room > 0.0, "{room}");
    let found = given(|_, lane| lane.blocked_in = Some(5));
    let wanted = comes_to_a_stand_in(room);
    let by = if wanted < 100.0 { BRAKES } else { EASES_UP };
    is(found, wanted, by, "a shut street");
}

fn car_up() -> Car {
    let mut car = car();
    car.run_along(true);
    car
}

fn car_least_gap() -> f64 {
    car_up().sizes.least_gap.at(true)
}

#[test]
fn somebody_on_the_road_stops_it_and_before_a_junction_the_junction_says_so() {
    for (waits_before_the_junction, wanted, by) in [
        (false, comes_to_a_stand_in(40.0), BRAKES),
        (true, 150.0, EASES_UP),
    ] {
        let found = given(|car, _| {
            car.be_told_of_the_people(RoadBefore {
                room: 40.0,
                waits_before_the_junction,
            });
        });
        is(found, wanted, by, "people");
    }
}

/// It counts the seconds it has stood at this junction for people, or held by the junction itself where that has no red.
#[test]
fn it_counts_the_time_it_stands_at_a_junction_for_nothing_but_the_junction() {
    let people = |car: &mut Car| {
        car.be_told_of_the_people(RoadBefore {
            room: 0.0,
            waits_before_the_junction: true,
        });
    };
    for (speed, hold, is_red, has_people, counts) in [
        (0.0, f64::INFINITY, false, true, true),
        (0.0, f64::INFINITY, false, false, false),
        (0.0, 0.0, false, false, true),
        (0.0, 0.0, true, false, false),
        (0.0, 0.0, true, true, true),
        (50.0, 0.0, false, true, false),
    ] {
        let (car, _, _) = given(|car, lane| {
            (lane.speed, lane.junction_hold) = (speed, hold);
            car.is_at_red = is_red;
            if has_people {
                people(car);
            }
        });
        let stood = if counts { 1.0 + STEP } else { 1.0 };
        assert_eq!(car.has_stood, stood, "{speed} {hold} {is_red} {has_people}");
    }
    // At the next junction it starts anew.
    let (car, _, _) = given(|car, lane| {
        car.stood_at = None;
        lane.speed = 0.0;
        people(car);
    });
    assert_eq!((car.has_stood, car.stood_at), (STEP, Some(JUNCTION)));
}

/// What she means to its way: a pace, and for her on the road before it a room to stand short of, which it keeps to from
/// when it can stand in it until there is none.
#[test]
fn it_slows_for_her_and_stands_short_of_where_she_walks_if_it_still_can() {
    let told = |pace, room, speed: f64, already| {
        given(move |car, lane| {
            car.past_her = her_way(pace, room, true);
            car.stopped_for_her = already;
            lane.speed = speed;
        })
    };
    let stop = comes_to_a_stand_in;
    for (pace, room, speed, already, wanted, stops, case) in [
        (
            60.0,
            f64::INFINITY,
            100.0,
            true,
            60.0,
            false,
            "a pace alone",
        ),
        (90.0, 40.0, 100.0, false, stop(40.0), true, "room to stand"),
        (90.0, 15.0, 100.0, false, 90.0, false, "too fast to stand"),
        (90.0, 15.0, 100.0, true, stop(15.0), true, "stands already"),
        (90.0, 2.0, 90.9, false, stop(2.0), true, "at her pace"),
        (90.0, 2.0, 91.1, false, 90.0, false, "above her pace"),
    ] {
        let found = told(pace, room, speed, already);
        let by = if wanted < speed { BRAKES } else { EASES_UP };
        let car = is(found, wanted, by, case);
        assert_eq!(car.stopped_for_her, stops, "{case}");
        assert_eq!(
            car.is_kept().for_her,
            stops,
            "{case}: as whoever writes it down is told"
        );
    }
}

/// One that crawls stands at once for her: nothing it could strike her with is lost by the brake.
#[test]
fn one_at_a_crawl_stands_at_once_for_her() {
    for (pace, speed, at_once) in [
        (0.0, CRAWLS_AT + 0.9, true),
        (0.0, CRAWLS_AT + 1.1, false),
        (0.9, CRAWLS_AT, true),
        (1.1, CRAWLS_AT, false),
    ] {
        let found = given(|car, lane| {
            car.past_her = her_way(pace, f64::INFINITY, true);
            lane.speed = speed;
        });
        let by = if at_once { CRAWLS_AT + 1.0 } else { BRAKES };
        is(found, pace, by, "a crawl");
    }
}

/// Its way touches her: one that stands, or has not come to its speed since it stood, stands, and counts how long it has
/// stood for her alone; one that drives goes no faster.
#[test]
fn a_car_whose_way_touches_her_does_not_set_off() {
    let slow = tuning::CAR_STRIKE_MIN_SPEED;
    for (speed, begun, hold, wanted, is_begun, stood, case) in [
        (0.0, false, f64::INFINITY, 0.0, true, 5.0 + STEP, "stands"),
        (100.0, false, f64::INFINITY, 100.0, false, 0.0, "drives"),
        (148.9, true, f64::INFINITY, 0.0, true, 5.0 + STEP, "since"),
        (149.1, true, f64::INFINITY, 149.1, false, 0.0, "at speed"),
        (slow - 1.0, false, f64::INFINITY, 0.0, false, 0.0, "slow"),
        (0.9, false, f64::INFINITY, 0.0, true, 5.0 + STEP, "at rest"),
        (1.1, false, f64::INFINITY, 0.0, false, 0.0, "rolls"),
        (0.0, false, 1.0, 0.0, true, 0.0, "a junction holds it"),
    ] {
        let (car, found, _) = given(|car, lane| {
            car.past_her = her_way(f64::INFINITY, f64::INFINITY, false);
            (car.has_only_begun, car.stood_for_her) = (begun, 5.0);
            (lane.speed, lane.junction_hold) = (speed, hold);
        });
        assert_eq!(found, wanted, "{case}");
        assert_eq!(
            (car.has_only_begun, car.stood_for_her),
            (is_begun, stood),
            "{case}"
        );
    }
    let (car, _, _) = given(|car, lane| {
        car.past_her = her_way(f64::INFINITY, f64::INFINITY, true);
        (car.stood_for_her, lane.speed) = (5.0, 0.0);
    });
    assert_eq!(car.stood_for_her, 0.0);
}
