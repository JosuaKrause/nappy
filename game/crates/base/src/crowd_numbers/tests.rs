use super::*;
use crate::{CitySizes, OrderedMap, StreetLattice};

#[test]
fn a_box_ahead_is_far_and_a_nose_inside_it_is_less_than_nothing() {
    let lattice = StreetLattice::new(&CitySizes::read(&OrderedMap::new()), None);
    let street = lattice.streets(true);
    let start = street.start_px(1);
    assert_eq!(distance_to_box(street, start - 100.0, 1.0, 20.0), 80.0);
    assert!(distance_to_box(street, start + 1.0, 1.0, 20.0) < 0.0);
    assert_eq!(junction_at(2, 5, true), Cell::new(5, 2));
    assert_eq!(junction_at(2, 5, false), Cell::new(2, 5));
}

#[test]
fn the_car_in_front_rolling_counts_only_past_the_box() {
    let car = VehicleFootprint::of(vehicle_footprint::CROWD_CAR);
    let need = 2.0 * car.half_length(false) + car.least_gap(false);
    assert!(has_room_past_a_box(false, 100.0, 100.0 + need + 0.1, 0.0));
    assert!(!has_room_past_a_box(false, 100.0, 100.0 + need - 10.0, 0.0));
    assert!(has_room_past_a_box(
        false,
        100.0,
        100.0 + need - 10.0,
        100.0
    ));
}

#[test]
fn a_car_strikes_only_at_speed() {
    let ahead = Vec2::new(1.0, 0.0);
    let here = Vec2::new(30.0, 0.0);
    assert!(hits(Vec2::ZERO, ahead, tuning::CAR_STRIKE_MIN_SPEED, here));
    assert!(!hits(
        Vec2::ZERO,
        ahead,
        tuning::CAR_STRIKE_MIN_SPEED - 1.0,
        here
    ));
}

#[test]
fn room_that_is_just_enough_is_room() {
    let car = VehicleFootprint::of(vehicle_footprint::CROWD_CAR);
    let gap = 2.0 * car.half_length(false) + car.least_gap(false);
    assert!(has_room_past_a_box(false, 0.0, gap, 0.0));
    assert!(!has_room_past_a_box(false, 0.0, gap - 0.01, 0.0));
}
