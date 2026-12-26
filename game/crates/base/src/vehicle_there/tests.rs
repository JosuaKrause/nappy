//! Carries over the cases of `tests/test_vehicle_touch.gd` about a vehicle at one place: when it touches her, when it
//! is past, and when she stays clear of all it drives over. The least time she needs to get somewhere is her ground's.

use super::*;
use crate::{GroundShape, floats, her_numbers};

/// A vehicle's middle to its side and to its bumper.
const SIDE: f64 = 15.0;
const HALF: f64 = 26.0;
const HER: Vec2 = Vec2::new(1000.0, 1000.0);

fn a_car() -> VehicleFootprint {
    VehicleFootprint::drawn_at(&GroundShape::segment(HALF - SIDE, SIDE))
}

fn there(at: Vec2) -> VehicleThere {
    VehicleTouch::new(&a_car()).there(at, Vec2::UP)
}

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

fn with_stroller(body: Vec2, faces: Vec2) -> HerGround {
    HerGround::with_stroller(
        body,
        body + faces * tuning::PLAYER_BODY_RADIUS,
        her_numbers::PRAM_BODY_RADIUS,
    )
}

#[test]
fn her_stroller_turned_away_gives_the_car_longer() {
    // It points up the screen, its side 26 px from her middle.
    let car = there(HER + at(26.0 + SIDE, 0.0));
    let along = car.seconds_until_touched(&with_stroller(HER, Vec2::UP), Vec2::ZERO, 0.0);
    let turned = car.seconds_until_touched(&with_stroller(HER, Vec2::RIGHT), Vec2::ZERO, 0.0);
    assert!(along > turned, "{along} and {turned}");
}

#[test]
fn behind_it_she_needs_longer_to_its_front_than_to_its_rear() {
    let her = with_stroller(HER, Vec2::UP);
    let going = Vec2::UP * tuning::RUN_SPEED;
    let ahead = there(HER + at(30.0, -HALF - 20.0));
    let front = ahead.seconds_until_in_front(&her, going, 0.0);
    let touched = ahead.seconds_until_touched(&her, going, 0.0);
    assert!(
        front > touched,
        "behind it she is at its rear end sooner: {front} and {touched}"
    );
    let behind = there(HER + at(30.0, HALF + 20.0));
    assert!(
        floats::is_equal_approx(
            behind.seconds_until_in_front(&her, going, 0.0),
            behind.seconds_until_touched(&her, going, 0.0)
        ),
        "in front of it the two are one"
    );
}

#[test]
fn it_is_past_her_with_its_tail() {
    let beside = HER + at(60.0, 0.0);
    let along = with_stroller(HER, Vec2::DOWN);
    assert!(
        !there(beside).is_past(&along, 0.0),
        "level with her it is not past"
    );
    let tail_past = there(beside + Vec2::UP * (HALF + 1.0));
    assert!(
        !tail_past.is_past(&with_stroller(HER, Vec2::UP), 0.0),
        "nor with her stroller still beside it"
    );
    assert!(tail_past.is_past(&along, 0.0));
}

/// Its sides sweep a band 30 px wide; her body and what counts as touching are 15 more, her stroller out toward it 8
/// more.
#[test]
fn clear_of_its_band_is_on_one_side_of_it_all_along() {
    let car = there(HER);
    let through = Vec2::LEFT * 2.0 * 40.0 / vehicle_touch::SEES_HER_COME;
    let walk = Vec2::LEFT * tuning::WALK_SPEED;
    for (case, beside, going, clear) in [
        ("along it", 40.0, Vec2::UP * tuning::RUN_SPEED, true),
        ("standing", 40.0, Vec2::ZERO, true),
        ("away from it", 40.0, Vec2::RIGHT * tuning::WALK_SPEED, true),
        ("into it", 40.0, walk, false),
        ("all the way through it", 40.0, through, false),
        ("with her body over its edge", 29.0, Vec2::ZERO, false),
    ] {
        let her = with_stroller(HER + at(beside, 200.0), Vec2::UP);
        assert_eq!(car.stays_clear_of_its_band(&her, going), clear, "{case}");
    }
    let body_out = with_stroller(HER + at(34.0, 0.0), Vec2::LEFT);
    assert!(
        !car.stays_clear_of_its_band(&body_out, Vec2::ZERO),
        "her body clear, her stroller over its edge"
    );
}
