use super::*;

#[test]
fn the_crowds_car_is_seen_shortened_up_the_screen() {
    let car = VehicleFootprint::of(CROWD_CAR);
    assert_eq!(2.0 * car.half_length(false), car.on_the_ground().x());
    assert!((2.0 * car.half_length(true) - 56.9).abs() < 0.05);
    assert!((2.0 * car.half_width(false) - 29.8).abs() < 0.05);
    assert_eq!(2.0 * car.half_width(true), car.on_the_ground().y());
    assert_eq!(
        car.least_gap(false),
        car.on_the_ground().x() + tuning::CAR_QUEUE_NOSE
    );
}

#[test]
fn what_is_behind_its_middle_is_never_covered() {
    let car = VehicleFootprint::of(CROWD_CAR);
    let (at, ahead) = (Vec2::ZERO, Vec2::new(1.0, 0.0));
    assert!(car.front_covers(at, ahead, Vec2::new(30.0, 0.0), 1.0));
    assert!(!car.front_covers(at, ahead, Vec2::new(-30.0, 0.0), 1.0));
    assert!(car.front_comes_over(at, ahead, Vec2::new(144.0, 0.0), 100.0));
    assert!(!car.front_comes_over(at, ahead, Vec2::new(146.0, 0.0), 100.0));
}

#[test]
fn a_vehicle_without_a_size_is_the_same_at_every_heading() {
    let turning = VehicleFootprint::of(EVENTS_VEHICLE_TURNING);
    assert_eq!(turning.half_length(true), turning.half_length(false));
    assert_eq!(
        turning.half_extents(Vec2::new(0.0, 1.0)),
        turning.half_extents(Vec2::new(1.0, 0.0))
    );
    assert_eq!(
        (turning.half_length(true), turning.half_width(true)),
        (26.0, 14.0)
    );
}
