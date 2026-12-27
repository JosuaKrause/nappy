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

#[test]
fn the_box_it_comes_to_lies_the_way_it_is_going_and_its_line_is_short_of_it() {
    let lattice = StreetLattice::new(&CitySizes::read(&OrderedMap::new()), None);
    let street = lattice.streets(true);
    let low = street.start_px(2);
    let before = low - 96.0;
    assert_eq!(box_index(street, before, 1.0), 2);
    assert_eq!(box_index(street, before, -1.0), 1);
    assert_eq!(
        box_index(street, low + 1.0, 1.0),
        2,
        "inside one, it is that one"
    );
    assert_eq!(box_index(street, low + 1.0, -1.0), 2);
    assert_eq!(box_near_edge(street, 2, 1.0), low);
    assert_eq!(box_near_edge(street, 2, -1.0), street.end_px(2));
    assert_eq!(stop_line(40.0, 8.0), 32.0);
    assert!(
        stop_line(1.0, 8.0) < 0.0,
        "one nearer than that has negative room"
    );
}
