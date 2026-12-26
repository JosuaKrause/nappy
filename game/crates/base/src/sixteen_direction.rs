//! A heading as one of the sixteen ways the parents and the wheels are drawn in.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/visuals/sixteen_direction.gd`.

use crate::Vec2;

/// The name each way's pictures carry, in the sectors' order; the eight's own names among them
/// (`GroundShadow::WAYS`).
pub const WAYS: &[&str] = &[
    "east",
    "east-south-east",
    "south-east",
    "south-south-east",
    "south",
    "south-south-west",
    "south-west",
    "west-south-west",
    "west",
    "west-north-west",
    "north-west",
    "north-north-west",
    "north",
    "north-north-east",
    "north-east",
    "east-north-east",
];

/// The nearest of the sixteen sectors for `heading`, with no hold: for whoever is put down facing it.
pub fn nearest(heading: Vec2) -> i64 {
    todo!()
}

/// The sector to show for `heading` after `current`: `current` until the heading is further from its middle
/// than half a sector and the hold, and then the nearest.
pub fn update(current: i64, heading: Vec2) -> i64 {
    todo!()
}
