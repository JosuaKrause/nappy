use super::*;
use crate::tuning;
use crate::vehicle_footprint::CROWD_CAR;

#[test]
fn a_brakes_last_tick_is_not_moving() {
    assert!(VehicleTouch::moves(MOVES_FROM));
    assert!(!VehicleTouch::moves(0.99));
}

#[test]
fn a_turn_is_asked_of_her_stroller_too() {
    let touch = VehicleTouch::new(&VehicleFootprint::of(CROWD_CAR));
    let ahead = Vec2::new(1.0, 0.0);
    let alone = HerGround::new(Vec2::new(100.0, 0.0));
    let pushing = HerGround::with_stroller(alone.middle(), Vec2::new(86.0, 0.0), 8.0);
    let gap = |her: &HerGround| touch.gap_in_a_turn(Vec2::ZERO, ahead, her);
    assert!(gap(&pushing) < gap(&alone));
    assert_eq!(gap(&alone), 100.0 - 44.25 - tuning::PLAYER_BODY_RADIUS);
}
