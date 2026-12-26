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

fn heading_east() -> VehicleThere {
    let car = VehicleFootprint::of(crate::vehicle_footprint::CROWD_CAR);
    VehicleTouch::new(&car).there(Vec2::ZERO, Vec2::RIGHT)
}

#[test]
fn the_back_is_the_rear_end_alone() {
    let car = heading_east();
    let touches = |x: f64, y: f64| {
        let her = HerGround::new(Vec2::new(x, y));
        car.side_touched(&her, her.middle(), her.stroller())
    };
    assert_eq!(touches(-55.0, 0.0), Touched::Back);
    assert_eq!(touches(-30.0, 28.0), Touched::FrontOrSide);
    assert_eq!(touches(55.0, 0.0), Touched::FrontOrSide);
    assert_eq!(touches(200.0, 0.0), Touched::None);
}

/// Somebody standing against its rear end is never somebody it is about to drive over.
#[test]
fn at_its_back_alone_she_is_never_touched_by_its_front() {
    let car = heading_east();
    let her = HerGround::new(Vec2::new(-55.0, 0.0));
    assert_eq!(
        car.seconds_until_touched(&her, Vec2::ZERO, 0.0),
        f64::INFINITY
    );
}

#[test]
fn it_drives_on_up_to_her_and_never_back() {
    let car = heading_east();
    let her = HerGround::new(Vec2::new(200.0, 0.0));
    let until = car.straight_on_until(&her, her.middle(), her.stroller());
    let nose = car.half_extents().x();
    assert_eq!(
        until,
        200.0 - nose - tuning::PLAYER_BODY_RADIUS - vehicle_touch::TOUCHES_WITHIN
    );
    let behind = HerGround::new(Vec2::new(-200.0, 0.0));
    assert_eq!(
        car.straight_on_until(&behind, behind.middle(), behind.stroller()),
        f64::INFINITY
    );
}

#[test]
fn a_stretch_never_over_a_ground_answers_nowhere() {
    let car = heading_east();
    let ahead = Rect::at(Vec2::new(100.0, -5.0), Vec2::new(10.0, 10.0));
    let beside = Rect::at(Vec2::new(100.0, 300.0), Vec2::new(10.0, 10.0));
    assert!(car.over(ahead, 500.0).x > 0.0);
    assert_eq!(car.over(beside, 500.0), NOWHERE);
}

#[test]
fn she_walks_along_its_side_and_not_through_it() {
    let car = heading_east();
    let her = HerGround::new(Vec2::new(0.0, 40.0));
    let walked = car.where_she_walks(&her, Vec2::new(0.0, -tuning::WALK_SPEED));
    assert_eq!(walked.len(), 2 * vehicle_touch::WALKS_IN_STEPS as usize);
    let stops = car.half_extents().y() + tuning::PLAYER_BODY_RADIUS;
    assert!(
        walked
            .iter()
            .step_by(2)
            .all(|place| place.y() > stops - 0.01)
    );
    assert!(car.where_she_walks(&her, Vec2::ZERO).is_empty());
}

/// A heading is taken to run along an axis only within a thousandth: one a little more aslant still comes to ground
/// beside it.
#[test]
fn a_heading_a_little_aslant_drifts_onto_ground_beside_it() {
    let heading = Vec2::new(0.005, 1.0).normalized();
    let car = VehicleTouch::new(&a_car()).there(Vec2::ZERO, heading);
    let half = car.half_extents();
    let reaches = heading.x() * half.x() + heading.y() * half.y();
    let beside = Rect::at(Vec2::new(reaches + 1.0, -100.0), Vec2::new(20.0, 2000.0));
    let enters = car.over(beside, 1000.0).x();
    assert!((enters - 200.0).abs() < 1.0, "{enters}");
}
