//! How long somebody who stands or sits still holds each pose.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/city/park_person_clock.gd`,
//! `src/city/park_people.gd`.

use base::Vec2;

/// How long the eyes stay shut, and how long from the start of one blink to the next, in seconds.
pub const BLINK: f64 = 0.17;

pub const BETWEEN_BLINKS: Vec2 = Vec2::new(2.5, 5.5);

/// How long a turned head is held, how long after it the next blink comes, and how long after that blink's turn
/// the next turn is due.
pub const HELD_TURN: Vec2 = Vec2::new(1.2, 2.8);

pub const BETWEEN_TURNS: Vec2 = Vec2::new(4.0, 8.0);

/// A breath in and out, and the share of it the chest is up for.
pub const BREATH: Vec2 = Vec2::new(3.0, 4.4);

pub const BREATH_IN_SHARE: f64 = 0.45;

/// How long the weight is on one leg, and how long on both on its way to the other.
pub const ON_ONE_LEG: Vec2 = Vec2::new(3.0, 6.0);

pub const ON_BOTH_LEGS: f64 = 0.3;

/// The ways one of the park's people is drawn: seated on a bench, standing, a child kneeling in the sand, a
/// child on the swing and the one who pushes it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Pose {
    Sitting,
    Standing,
    Child,
    ChildSwinging,
    ChildPushing,
}
