//! How she goes along things, with the numbers of the city: a body of 14 px, the stroller's of 8 px before it, and 4 px a
//! step at a walk.

use super::*;
use base::{her_numbers::PRAM_BODY_RADIUS, tuning::PLAYER_BODY_RADIUS};
use ports::{Solid, SolidShape};

const EAST: Vec2 = Vec2::new(1.0, 0.0);
const NORTH: Vec2 = Vec2::new(0.0, -1.0);
const IN_THE_CITY: f64 = 15.0 * std::f64::consts::PI / 180.0;

fn thing(at: Vec2, axis: Vec2, shape: SolidShape) -> Solid {
    let of = SolidOf::StreetThing;
    Solid {
        at,
        axis,
        shape,
        of,
    }
}

/// A wall whose foot runs east and west at y 0, everything above it solid.
fn wall() -> Solid {
    let half = Vec2::new(400.0, 50.0);
    thing(Vec2::new(0.0, -50.0), EAST, SolidShape::Rectangle(half))
}

/// `steps` steps of `by` from `from`, her stroller `off` beside her.
fn walk(from: Vec2, off: Option<Vec2>, by: Vec2, steps: usize, solid: &SolidNearHer) -> Vec2 {
    (0..steps).fold(from, |at, _| {
        BodySlide.slide(at, off, by, solid, IN_THE_CITY).to
    })
}

#[test]
fn with_nothing_in_the_way_she_goes_the_whole_way_to_the_bit() {
    let (from, by) = (Vec2::new(1000.1, 70.3), Vec2::new(2.71, -3.17));
    let slid = BodySlide.slide(from, Some(NORTH * 14.0), by, &vec![wall()], IN_THE_CITY);
    assert_eq!(slid.to, from + by);
    assert!(slid.touched.is_empty());
}

#[test]
fn straight_into_a_wall_she_stands_at_it_and_says_what_it_was() {
    let slid = BodySlide.slide(
        Vec2::new(0.0, 16.0),
        None,
        NORTH * 4.0,
        &vec![wall()],
        IN_THE_CITY,
    );
    assert!(slid.to.y() >= PLAYER_BODY_RADIUS, "{:?}", slid.to);
    assert!(slid.to.y() < PLAYER_BODY_RADIUS + 0.2, "{:?}", slid.to);
    assert_eq!(slid.touched, [SolidOf::StreetThing]);
}

#[test]
fn the_stroller_before_her_keeps_her_that_much_farther_off() {
    let off = NORTH * PLAYER_BODY_RADIUS;
    let end = walk(
        Vec2::new(0.0, 40.0),
        Some(off),
        NORTH * 4.0,
        10,
        &vec![wall()],
    );
    let least = PLAYER_BODY_RADIUS + PRAM_BODY_RADIUS;
    assert!(end.y() >= least && end.y() < least + 0.2, "{end:?}");
}

#[test]
fn at_a_slant_she_goes_along_it_as_fast_as_she_walks() {
    let by = Vec2::new(3.0, -3.0);
    let end = walk(Vec2::new(0.0, 14.1), None, by, 30, &vec![wall()]);
    let ground = 30.0 * by.length();
    assert!((end.x() - ground).abs() < 1.0, "{end:?} of {ground}");
    assert!(end.y() >= PLAYER_BODY_RADIUS - 0.01, "{end:?}");
}

#[test]
fn less_far_off_straight_in_than_the_world_says_she_stands() {
    let nearly_straight = NORTH.rotated(0.2) * 4.0;
    let near = vec![wall()];
    let stood = walk(Vec2::new(0.0, 14.1), None, nearly_straight, 10, &near);
    assert!(stood.x().abs() < 0.2, "{stood:?}");
    let slipped = BodySlide.slide(
        Vec2::new(0.0, 14.1),
        None,
        nearly_straight,
        &near,
        5.0 * std::f64::consts::PI / 180.0,
    );
    assert!(slipped.to.x() > 3.0, "{slipped:?}");
}

#[test]
fn in_a_corner_she_stands_still() {
    let side = thing(
        Vec2::new(50.0, 0.0),
        EAST,
        SolidShape::Rectangle(Vec2::new(20.0, 400.0)),
    );
    let near = vec![wall(), side];
    let end = walk(Vec2::new(10.0, 20.0), None, Vec2::new(3.0, -3.0), 20, &near);
    let again = walk(end, None, Vec2::new(3.0, -3.0), 1, &near);
    assert!(end.distance_to(again) < 0.15, "{end:?} {again:?}");
    assert!(end.x() <= 30.0 - PLAYER_BODY_RADIUS + 0.01 && end.y() >= PLAYER_BODY_RADIUS - 0.01);
}

#[test]
fn round_a_post_a_pole_and_a_slanted_side_she_comes_past() {
    let slant = Vec2::new(0.8, 0.6);
    let shapes = [
        (EAST, SolidShape::Disc(9.0)),
        (slant, SolidShape::Capsule(20.0, 4.0)),
        (slant, SolidShape::Rectangle(Vec2::new(20.0, 6.0))),
        (
            EAST,
            SolidShape::Outline(vec![
                Vec2::new(-15.0, 0.0),
                Vec2::new(0.0, -12.0),
                Vec2::new(15.0, 0.0),
                Vec2::new(0.0, 12.0),
            ]),
        ),
    ];
    for (axis, shape) in shapes {
        let near = vec![thing(Vec2::ZERO, axis, shape.clone())];
        let end = walk(Vec2::new(-60.0, -20.0), None, EAST * 4.0, 60, &near);
        assert!(end.x() > 40.0, "{shape:?}: {end:?}");
    }
}

#[test]
fn a_thing_that_came_to_stand_in_her_lets_her_out_again() {
    let near = vec![thing(Vec2::ZERO, EAST, SolidShape::Disc(10.0))];
    let from = Vec2::new(18.0, 0.0);
    let end = walk(from, None, Vec2::ZERO, 20, &near);
    assert!(end.x() > 23.9 && end.y().abs() < 0.01, "{end:?}");
    let away = walk(from, None, EAST * 4.0, 5, &near);
    assert!(away.x() > 36.0, "{away:?}");
}

#[test]
fn a_shove_ends_at_the_first_touch_and_never_goes_along() {
    let slid = BodySlide.push(
        Vec2::new(0.0, 16.0),
        None,
        Vec2::new(4.0, -8.0),
        &vec![wall()],
    );
    assert!(
        slid.to.x() < 1.2 && slid.to.y() >= PLAYER_BODY_RADIUS,
        "{slid:?}"
    );
    assert_eq!(slid.touched, [SolidOf::StreetThing]);
}
