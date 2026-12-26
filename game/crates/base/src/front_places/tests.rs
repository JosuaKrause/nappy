//! Carries over `tests/test_front_places.gd`: which windows along the fronts are near a point, on its line alone, and
//! in what order.

use super::*;

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

#[test]
fn the_places_near_a_point_are_those_of_its_line_the_nearest_first() {
    let mut windows = FrontPlaces::default();
    assert!(windows.near(Vec2::ZERO, 1000.0).is_empty());
    for x in [100.0, 164.0, 228.0, 400.0] {
        windows.add(at(x, 50.0));
    }
    windows.add(at(170.0, 90.0));
    assert_eq!(windows.near(at(170.0, 50.0), 96.0), [164.0, 228.0, 100.0]);
    assert!(
        windows.near(at(170.0, 60.0), 96.0).is_empty(),
        "a line between two"
    );
}

#[test]
fn of_two_as_near_the_western_one_comes_first() {
    let mut windows = FrontPlaces::default();
    for x in [164.0, 100.0] {
        windows.add(at(x, 50.0));
    }
    assert_eq!(windows.near(at(132.0, 51.0), 40.0), [100.0, 164.0]);
}
