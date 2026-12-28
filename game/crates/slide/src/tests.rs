//! How she goes along things, with the numbers of the city: a body of 14 px, the stroller's of 8 px before it, and 4 px a
//! step at a walk.

mod old_steps;
mod old_touches;

use super::*;
use base::{her_numbers::PRAM_BODY_RADIUS, tuning::PLAYER_BODY_RADIUS};
use ports::{Solid, SolidOf, SolidShape};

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

/// Whose the things were that she met, each time she met one.
fn whose(slid: &Slid) -> Vec<SolidOf> {
    slid.met.iter().map(|contact| contact.of).collect()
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
    assert!(slid.met.is_empty());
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
    assert_eq!(whose(&slid), [SolidOf::StreetThing]);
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

/// The old engine counts a hundredth of a radian more as straight in than it is told: 15.57 degrees where the city says 15.
#[test]
fn a_little_past_the_least_angle_she_still_stands() {
    let goes = |degrees: f64| {
        let by = NORTH.rotated(degrees * std::f64::consts::PI / 180.0) * 4.0;
        walk(Vec2::new(0.0, 14.1), None, by, 5, &vec![wall()]).x()
    };
    assert!(goes(15.5) < 0.2, "{}", goes(15.5));
    assert!(goes(15.65) > 3.0, "{}", goes(15.65));
}

#[test]
fn the_least_angle_itself_counts_as_straight_in() {
    for along_from in [IN_THE_CITY, 5.0 * std::f64::consts::PI / 180.0] {
        let least = angles::cos_32((along_from + ANGLE_SPARE) as f32);
        let asks = |cosine: f32| is_straight_in(NORTH, Vec2 { x: 0.3, y: -cosine }, along_from);
        assert!(asks(least) && !asks(least.next_down()));
        assert!(!is_straight_in(NORTH, NORTH, 0.0));
    }
}

/// A step of the old game's at a trunk, by its bits. A round thing is asked how far it reaches by the direction as it is: with
/// one made one long again first, she ends a last digit elsewhere.
#[test]
fn at_a_trunk_she_ends_on_the_old_games_very_digit() {
    let place = |x: u32, y: u32| Vec2 {
        x: f32::from_bits(x),
        y: f32::from_bits(y),
    };
    let trunk = thing(Vec2::new(-6003.0, -5060.0), EAST, SolidShape::Disc(7.0));
    let slid = BodySlide.slide(
        place(0xc5bb_2127, 0xc59d_8fe7),
        Some(place(0xb5a8_0000, 0xc160_0000)),
        place(0x0000_0000, 0xc084_7ae2),
        &vec![trunk],
        IN_THE_CITY,
    );
    assert_eq!(slid.to, place(0xc5bb_1b94, 0xc59d_ae3a));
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
    assert_eq!(whose(&slid), [SolidOf::StreetThing]);
}

/// She stands a hair within the margin of a wall she is shoved along, and what that presses her out is not gone.
#[test]
fn a_shove_along_a_wall_stays_on_its_own_line() {
    let from = Vec2::new(0.0, PLAYER_BODY_RADIUS + 0.01);
    let slid = BodySlide.push(from, None, EAST * 4.0, &vec![wall()]);
    assert_eq!(slid.to, from + EAST * 4.0);
    // A step of her own does move her out.
    let stepped = BodySlide.slide(from, None, EAST * 4.0, &vec![wall()], IN_THE_CITY);
    assert!(stepped.to.y() > from.y() + 0.02, "{stepped:?}");
}

/// What drove into her presses her out a part of the depth at a time, so that nobody sees her jump.
#[test]
fn pressed_out_she_comes_most_of_the_way_in_one_step_and_not_all_of_it() {
    let near = vec![thing(Vec2::ZERO, EAST, SolidShape::Disc(10.0))];
    let out = walk(Vec2::new(18.0, 0.0), None, Vec2::ZERO, 1, &near).x() - 18.0;
    assert!(out > 5.0 && out < 5.6, "{out} of 6");
}

#[test]
fn deep_in_a_wall_she_gets_no_deeper_by_walking_or_by_a_shove() {
    let near = vec![wall()];
    let from = Vec2::new(0.0, 2.0);
    let slid = BodySlide.slide(from, None, NORTH * 4.0, &near, IN_THE_CITY);
    assert!(slid.to.y() > from.y() + 10.0, "{slid:?}");
    // A shove presses her out of what she is deep in, off its own line.
    let pushed = BodySlide.push(from, None, EAST * 4.0, &near);
    assert!(pushed.to.y() > from.y() + 5.0, "{pushed:?}");
}

#[test]
fn between_two_walls_that_come_together_she_is_never_sent_back() {
    // The two run 52 degrees to either side of north and meet above her: along the one is back along the other.
    let side = |turn: f64| {
        let axis = NORTH.rotated(turn);
        let off = EAST.rotated(turn) * (10.0 * turn.signum());
        thing(
            axis * 100.0 * -1.0 - off,
            axis,
            SolidShape::Rectangle(Vec2::new(300.0, 10.0)),
        )
    };
    let near = vec![side(0.9), side(-0.9)];
    let by = NORTH.rotated(0.3) * 4.0;
    let mut at = Vec2::new(0.0, 120.0);
    for _ in 0..60 {
        let to = BodySlide.slide(at, None, by, &near, 0.0).to;
        assert!((to - at).dot(by.normalized()) > -0.1, "{at:?} {to:?}");
        at = to;
    }
}
