use super::*;
use crate::{VehicleTouch, vehicle_footprint::CROWD_CAR};

fn heading_east() -> VehicleThere {
    let car = VehicleFootprint::of(CROWD_CAR);
    VehicleTouch::new(&car).there(Vec2::ZERO, Vec2::new(1.0, 0.0))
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

#[test]
fn it_drives_on_up_to_her_and_past_her() {
    let car = heading_east();
    let her = HerGround::new(Vec2::new(200.0, 0.0));
    let until = car.straight_on_until(&her, her.middle(), her.stroller());
    let nose = car.half_extents().x();
    assert_eq!(
        until,
        200.0 - nose - tuning::PLAYER_BODY_RADIUS - vehicle_touch::TOUCHES_WITHIN
    );
    assert!(!car.is_past(&her, 0.0));
    assert!(car.is_past(&her, 400.0));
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
    assert!(car.stays_clear_of_its_band(&her, Vec2::ZERO));
    assert!(!car.stays_clear_of_its_band(&her, Vec2::new(0.0, -tuning::WALK_SPEED)));
}
