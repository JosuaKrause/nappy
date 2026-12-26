//! Carries over `tests/test_vehicle_footprint.gd`: a vehicle's ground is one rectangle on the ground, seen shorter up
//! the screen, so what it answers along a heading agrees with the box in front of it, asked point by point, at the
//! straight headings and between them. That the table's length and width match the pictures of the car is the bake's.

use super::*;
use crate::angles::TAU;
use crate::floats::is_equal_approx;

const AT: Vec2 = Vec2::new(500.0, 300.0);

fn car() -> VehicleFootprint {
    VehicleFootprint::of(CROWD_CAR)
}

fn headings(of: i64) -> impl Iterator<Item = Vec2> {
    (0..of).map(move |step| Vec2::RIGHT.rotated(TAU * step as f64 / of as f64))
}

#[test]
fn the_box_in_front_ends_at_its_nose_and_its_sides() {
    let car = car();
    for heading in headings(16) {
        let half = car.half_extents(heading);
        let ahead = |px: f64| car.front_covers(AT, heading, AT + heading * px, 1.0);
        assert!(
            ahead(half.x() - 0.1) && !ahead(half.x() + 0.1),
            "{heading:?}"
        );
        assert!(
            !car.front_covers(AT, heading, AT - heading, 1.0),
            "nothing behind its middle"
        );
        let side = heading.orthogonal();
        let passes = AT - heading * 200.0;
        let sweeps = |px: f64| car.front_comes_over(passes, heading, AT + side * px, 400.0);
        assert!(
            sweeps(half.y() - 0.1) && !sweeps(half.y() + 0.1),
            "{heading:?}"
        );
    }
    assert!(
        car.half_length(true) < car.half_length(false),
        "shorter heading up the screen"
    );
    assert!(car.half_width(true) > car.half_width(false), "and wider");
}

/// A place of its side, its bumper and its corner, moved straight out from its middle, is that far from it or less, and
/// moved in is inside it, at every heading.
#[test]
fn it_says_how_far_somebody_is_from_it() {
    let car = car();
    let shares = [
        Vec2::RIGHT,
        Vec2::LEFT,
        Vec2::DOWN,
        Vec2::UP,
        Vec2::ONE,
        Vec2::new(1.0, -1.0),
        Vec2::new(-0.4, 1.0),
    ];
    for heading in headings(16) {
        for share in shares {
            let edge = car.place_in_it(heading, share);
            let off = |px: f64| car.distance_to(AT, heading, AT + edge + edge.normalized() * px);
            assert!(off(0.0).abs() < 0.01, "{heading:?} {share:?}");
            assert!(
                off(5.0) > 1.0 && off(5.0) < 5.01,
                "{heading:?} {share:?}: {}",
                off(5.0)
            );
            assert!(off(-1.0) < 0.0, "{heading:?} {share:?}");
        }
    }
    let beside = car.distance_to(AT, Vec2::UP, AT + Vec2::new(33.2, 10.0));
    assert!(
        is_equal_approx(beside, 10.0),
        "33.2 px beside its line: {beside}"
    );
}

#[test]
fn a_vehicle_still_drawn_is_the_same_at_every_heading() {
    let drawn = VehicleFootprint::drawn_at(&GroundShape::segment(11.0, 15.0));
    for heading in headings(8) {
        let half = drawn.half_extents(heading);
        assert!(half.is_equal_approx(Vec2::new(26.0, 15.0)), "{half:?}");
    }
}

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
fn its_front_comes_over_her_as_far_as_it_drives_and_no_further() {
    let (at, ahead) = (Vec2::ZERO, Vec2::new(1.0, 0.0));
    assert!(car().front_comes_over(at, ahead, Vec2::new(144.0, 0.0), 100.0));
    assert!(!car().front_comes_over(at, ahead, Vec2::new(146.0, 0.0), 100.0));
}

#[test]
fn an_events_vehicle_turns_as_52_px_long_and_28_wide() {
    let turning = VehicleFootprint::of(EVENTS_VEHICLE_TURNING);
    assert_eq!(
        (turning.half_length(true), turning.half_width(true)),
        (26.0, 14.0)
    );
}
