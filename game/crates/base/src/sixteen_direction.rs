//! A heading as one of the sixteen ways the parents and the wheels are drawn in.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/visuals/sixteen_direction.gd`.

use crate::Vec2;
use crate::eight_direction::HYSTERESIS_DEGREES;
use crate::floats::{angle_difference, deg_to_rad, rad_to_deg, roundi};
use crate::whole::posmod;

/// How far each sector is from the next.
pub(crate) const SECTOR_DEGREES: f64 = 360.0 / 16.0;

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
    let sectors = roundi(rad_to_deg(heading.angle()) / SECTOR_DEGREES);
    posmod(sectors, WAYS.len() as i64)
}

/// The sector to show for `heading` after `current`: `current` until the heading is further from its middle
/// than half a sector and the hold, and then the nearest.
pub fn update(current: i64, heading: Vec2) -> i64 {
    let shown = deg_to_rad(current as f64 * SECTOR_DEGREES);
    let off = rad_to_deg(angle_difference(shown, heading.angle())).abs();
    if off > SECTOR_DEGREES * 0.5 + HYSTERESIS_DEGREES {
        return nearest(heading);
    }
    current
}

#[cfg(test)]
mod tests;
