//! What a burst does to a body's excitement and what of it has landed. What it gives at a place and its caret are not
//! held here: they ask a world and `ports::expected_impact`.

use super::Excitement;
use base::{HerGround, Vec2, tuning};
use ports::{Burst, CarId, CrowdId, LANDED_WINDOW, LaneBodyNow, WalkerId};

const BUMP: Burst = Burst {
    intensity: 18.0,
    seconds: 1.2,
    inner: 30.0,
    outer: 62.0,
};
const NUDGE: Burst = Burst {
    intensity: 2.0,
    seconds: 0.5,
    inner: 10.0,
    outer: 20.0,
};

#[test]
fn a_burst_runs_out_with_the_steps() {
    let mut walker = Excitement::new(false);
    assert!(!walker.is_startled());
    walker.startle(BUMP);
    walker.advance(1.0);
    assert!(walker.is_startled());
    assert_eq!(walker.burst_left().lasts, 1.2);
    walker.advance(1.0);
    assert!(!walker.is_startled());
    assert_eq!(walker.burst_left().left, 0.0);
}

#[test]
fn a_smaller_burst_does_not_cut_a_larger_one_short_until_that_has_less_left() {
    let mut walker = Excitement::new(false);
    walker.startle(BUMP);
    walker.startle(NUDGE);
    assert_eq!(walker.burst_left().left, 1.2);
    walker.advance(1.15);
    walker.startle(NUDGE);
    assert_eq!(walker.burst_left().left, 0.5);
}

#[test]
fn what_landed_lately_is_forgotten_after_the_window_and_all_of_it_never() {
    let mut car = Excitement::new(true);
    car.take_what_landed(2.0);
    car.take_what_landed(0.0);
    car.advance(LANDED_WINDOW);
    car.take_what_landed(3.0);
    assert_eq!((car.landed().lately, car.landed().ever), (5.0, 5.0));
    car.advance(0.5);
    assert_eq!((car.landed().lately, car.landed().ever), (3.0, 5.0));
}

#[test]
fn only_a_car_that_drives_at_her_strikes() {
    let ahead = HerGround::new(Vec2::new(300.0, 0.0));
    let behind = HerGround::new(Vec2::new(-300.0, 0.0));
    let mut now = LaneBodyNow::standing(CrowdId::Car(CarId(0)), Vec2::ZERO, Vec2::RIGHT);
    let car = Excitement::new(true);
    assert!(!car.strikes(&now, &ahead));
    now.speed = tuning::CAR_STRIKE_MIN_SPEED;
    now.velocity = Vec2::RIGHT * 100.0;
    assert!(car.strikes(&now, &ahead));
    assert!(!car.strikes(&now, &behind));
    now.id = CrowdId::Walker(WalkerId(0));
    assert!(!Excitement::new(false).strikes(&now, &ahead));
}
