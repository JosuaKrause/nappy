//! The places a day hands a car along a lane (`tests/test_lane_places.gd`), with the crowd's own car asked of each.

use super::*;
use facts::{HeldFor, LaneRun, StreetNetwork};
use ports::LanePlaces as _;

const STREET: i64 = 3;

/// The first lane of the road of the third street up the picture, and the px along it from the fourth block to the sixth.
fn lane(street: &Street) -> (LaneRun, (f64, f64)) {
    let lattice = street.map.lattice();
    let run = LaneRun {
        vertical: true,
        corridor: STREET,
        offset: lattice.up().road_lanes()[0],
        direction: 1.0,
    };
    let along = lattice.across();
    (run, (along.start_px(3), along.end_px(5)))
}

/// A body stands over the near half of the street in the block the bounds begin in.
#[test]
fn a_car_takes_every_place_its_lane_hands_out_and_none_on_a_body() {
    let mut street = Street::new();
    let (run, bounds) = lane(&street);
    let up = street.map.lattice().up().clone();
    let across = street.map.lattice().across().clone();
    let row = across.end_of(3) + 6;
    let body: Vec<Cell> = (0..=up.road_lanes()[0])
        .map(|offset| Cell::new((up.start_of(STREET) + offset) as i32, row as i32))
        .collect();
    street
        .today
        .obstruct_tiles(facts::BodyOwner::Garbage(1), &body, false);
    let places = street.kit.places_of_cars();
    let line = CrowdLanes::lane_center(&up, STREET, run.offset);
    let city = street.city();
    let on_the_body = (across.px_of(row), across.px_of(row + 1));
    assert!(places.stretches_within(city, run, on_the_body).is_empty());
    let found: Vec<f64> = (0..60)
        .filter_map(|roll| places.place_within(city, run, bounds, f64::from(roll) / 60.0))
        .collect();
    assert_eq!(found.len(), 60);
    for along in found {
        // A street of its own for each, so that none stands in the one before.
        let mut street = Street::new();
        street
            .today
            .obstruct_tiles(facts::BodyOwner::Garbage(1), &body, false);
        let place = Vec2::new(line, along);
        let made =
            street
                .keeper
                .add_an_actor(&mut around!(street), true, place, Vec2::DOWN, None, 1);
        assert!(made.is_ok(), "at {along}: {made:?}");
    }
}

#[test]
fn a_street_shut_today_has_no_place_for_a_car() {
    let mut street = Street::new();
    let (run, _) = lane(&street);
    let across = street.map.lattice().across().clone();
    let middle = across.px_of(across.block_middle(3));
    let here = (middle, middle + 1.0);
    let places = street.kit.places_of_cars();
    assert_eq!(places.stretches_within(street.city(), run, here).len(), 1);
    let tile = Cell::new(
        (street.map.lattice().up().start_of(STREET)) as i32,
        across.block_middle(3) as i32,
    );
    let network = StreetNetwork::new(street.map.lattice());
    let segment = network.segment_containing(tile).expect("in a street");
    street.today.hold_segment(segment.key(), HeldFor::Closure);
    assert!(places.stretches_within(street.city(), run, here).is_empty());
}
