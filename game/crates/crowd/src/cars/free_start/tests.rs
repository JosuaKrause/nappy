use super::*;

const HOLDS: SaysOfCars = SaysOfCars {
    holds: true,
    lets_in: false,
    waits_at: None,
    sends_by: None,
};
const LETS_IN: SaysOfCars = SaysOfCars {
    holds: false,
    lets_in: true,
    waits_at: None,
    sends_by: None,
};
const NOTHING: SaysOfCars = SaysOfCars {
    holds: false,
    lets_in: false,
    waits_at: None,
    sends_by: None,
};

fn crosswalk() -> (StreetId, Cell) {
    let street = StreetId {
        junction: Cell::new(2, 3),
        runs_up: true,
    };
    (street, Cell::new(2, 4))
}

/// A route along the top: the street where one waits from x 100, the ground before the crossing from 200, the ground over
/// it from 250, which lies in part on the one before, and where the cars come in from 400.
fn start() -> CarFreeStart {
    let ground = |from: f64, to: f64| vec![Rect::new(from, 0.0, to - from, 50.0)];
    CarFreeStart::on(
        ground(0.0, 400.0),
        ground(400.0, 410.0),
        80.0,
        AtTheCrossing {
            where_one_waits: ground(100.0, 300.0),
            before_it: ground(200.0, 260.0),
            over_it: ground(250.0, 400.0),
            crosswalk: Some(crosswalk()),
            asked: Asked::Nothing,
        },
    )
}

fn at(x: f64) -> Vec2 {
    Vec2::new(x, 20.0)
}

/// What one step on the route says of the cars, past the hold's own beginning.
fn waits_and_sends(start: &mut CarFreeStart, x: f64) -> (bool, Option<bool>) {
    let says = start.watch_her(at(x));
    assert!(!says.holds && !says.lets_in, "{x}: {says:?}");
    assert!(says.waits_at.is_none_or(|way| way == crosswalk()));
    (says.waits_at.is_some(), says.sends_by)
}

#[test]
fn it_holds_once_and_lets_in_once() {
    let mut start = start();
    assert_eq!(start.hold_now(), HOLDS);
    assert_eq!(start.watch_her(at(50.0)), NOTHING);
    assert_eq!(start.watch_her(at(405.0)), LETS_IN);
    assert_eq!(start.watch_her(at(50.0)), NOTHING);
    assert_eq!(start.hold_now(), NOTHING);
}

#[test]
fn a_step_that_is_the_first_holds_and_may_say_more() {
    let mut waits = start();
    let first = waits.watch_her(at(150.0));
    assert!(
        first.holds && first.waits_at == Some(crosswalk()),
        "{first:?}"
    );
    let mut past = start();
    let first = past.watch_her(at(405.0));
    assert!(first.holds && first.lets_in, "{first:?}");
}

#[test]
fn a_block_off_the_route_ends_it_and_a_hair_less_does_not() {
    let mut start = start();
    start.hold_now();
    assert_eq!(start.watch_her(Vec2::new(50.0, 129.5)), NOTHING);
    assert_eq!(start.watch_her(Vec2::new(50.0, 130.0)), LETS_IN);
}

/// One waits from when she comes onto the street before the crossing, is sent once she is near, and while she is there
/// another follows; off the curb none does.
#[test]
fn a_car_waits_for_her_then_cars_come_by_until_she_steps_off() {
    let mut start = start();
    start.hold_now();
    assert_eq!(waits_and_sends(&mut start, 150.0), (true, None));
    assert_eq!(waits_and_sends(&mut start, 160.0), (false, None));
    assert_eq!(waits_and_sends(&mut start, 210.0), (false, Some(true)));
    // Where the two grounds lie over each other she is before the crossing.
    assert_eq!(waits_and_sends(&mut start, 255.0), (false, Some(true)));
    assert_eq!(waits_and_sends(&mut start, 320.0), (false, Some(false)));
    assert_eq!(waits_and_sends(&mut start, 210.0), (false, Some(true)));
}

#[test]
fn turned_back_she_has_one_wait_again() {
    let mut start = start();
    start.hold_now();
    waits_and_sends(&mut start, 150.0);
    waits_and_sends(&mut start, 210.0);
    assert_eq!(waits_and_sends(&mut start, 150.0), (true, None));
    assert_eq!(waits_and_sends(&mut start, 150.0), (false, None));
}

/// Off the street nothing more is asked for: the car that was to follow does not, and no other waits until she is back.
#[test]
fn off_the_street_the_cars_stop_following() {
    let mut start = start();
    start.hold_now();
    waits_and_sends(&mut start, 150.0);
    assert_eq!(waits_and_sends(&mut start, 50.0), (false, None));
    waits_and_sends(&mut start, 210.0);
    assert_eq!(waits_and_sends(&mut start, 50.0), (false, Some(false)));
    assert_eq!(waits_and_sends(&mut start, 50.0), (false, None));
    assert_eq!(waits_and_sends(&mut start, 150.0), (true, None));
}

/// Put straight before the crossing she still has one wait, which is sent in the same step.
#[test]
fn come_straight_to_the_curb_one_waits_and_goes_at_once() {
    let mut start = start();
    start.hold_now();
    assert_eq!(waits_and_sends(&mut start, 210.0), (true, Some(true)));
    assert_eq!(waits_and_sends(&mut start, 210.0), (false, Some(true)));
}

#[test]
fn once_the_cars_are_in_no_crossing_asks_for_one() {
    let mut start = start();
    start.watch_her(at(405.0));
    assert_eq!(start.watch_her(at(150.0)), NOTHING);
}
