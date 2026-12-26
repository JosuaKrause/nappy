//! The eight-sector heading selector shared by every eight-view actor family.
//!
//! Every such family draws one of eight upright projections indexed clockwise from east (`heading.angle() ==
//! 0`): 0 E, 1 SE, 2 S, 3 SW, 4 W, 5 NW, 6 N, 7 NE. Y grows downward on this screen, so a clockwise angle sweep
//! runs east then south rather than east then north. Sectors 3, 4 and 5 mirror sectors 1, 0 and 7 about the
//! feet anchor — the explicit west-mirror convention `docs/GRAPHICS.md` records for every eight-view family, so
//! only the east-facing half of one is ever authored.
//!
//! `SECTOR_DEGREES` and `HYSTERESIS_DEGREES` were `Stroller`'s own two constants before this file existed; they
//! moved here so `CrowdAgent`'s walkers pick a view the identical way instead of a second, slightly different,
//! if-chain. A 5° hold past each 22.5° boundary stops float noise chattering the artwork while the facing
//! underneath stays continuous — see docs/DECISIONS.md, "Eight-direction style transfer".
//!
//! Kept stateless and static rather than an instance a caller holds: the sector actually shown is the caller's
//! own state (`Stroller::_view_direction`, `WalkerLook::view`), and each caller already has its own place to
//! keep one int — a wrapper object here would only be a second name for the same field.
//!
//! Replaces `src/visuals/eight_direction.gd`.

use crate::Vec2;
use crate::floats::{fposmod, rad_to_deg};
use crate::whole::posmod;

pub const SECTOR_DEGREES: f64 = 22.5;

pub const HYSTERESIS_DEGREES: f64 = 5.0;

pub(crate) const DIAGONAL: f64 = std::f64::consts::FRAC_1_SQRT_2;

pub(crate) const WAYS: &[Vec2] = &[
    Vec2::new(1.0, 0.0),
    Vec2::new(DIAGONAL, DIAGONAL),
    Vec2::new(0.0, 1.0),
    Vec2::new(-DIAGONAL, DIAGONAL),
    Vec2::new(-1.0, 0.0),
    Vec2::new(-DIAGONAL, -DIAGONAL),
    Vec2::new(0.0, -1.0),
    Vec2::new(DIAGONAL, -DIAGONAL),
];

/// The nearest of the eight sectors for `heading`, with no hold. For a fresh placement — a day start, a new
/// spawn, a recycle — there is no previous facing worth preserving, so the caller wants the exact nearest view
/// rather than whatever a hold would carry in from before.
pub fn nearest(heading: Vec2) -> i64 {
    ((degrees(heading) + SECTOR_DEGREES) / 45.0).floor() as i64 % 8
}

/// The sector to show this frame, given the one shown last frame and this frame's heading.
///
/// `current` is kept in three cases: `heading`'s length is at or below `idle_threshold` (a body at rest keeps
/// facing however it stopped, rather than snapping to whatever direction a near-zero residual velocity happens
/// to point in — the caller passes `0.0`, the default, when its own heading is never actually zero, the way
/// `Stroller::facing_direction()` never is); the nearest sector has not changed; or it has, but by less than
/// `SECTOR_DEGREES + HYSTERESIS_DEGREES` of arc from the sector already shown — the hold that keeps a facing
/// sitting exactly on a boundary from flickering between its two neighbours.
///
/// Where a caller has none of its own: `idle_threshold` is `0.0`.
pub fn update(current: i64, heading: Vec2, idle_threshold: f64) -> i64 {
    if heading.length() <= idle_threshold {
        return current;
    }
    let candidate = nearest(heading);
    if candidate == current {
        return current;
    }
    let current_angle = current as f64 * 45.0;
    let turned = fposmod(degrees(heading) - current_angle + 180.0, 360.0) - 180.0;
    if turned.abs() > SECTOR_DEGREES + HYSTERESIS_DEGREES {
        candidate
    } else {
        current
    }
}

/// The way somebody drawn at `sector` faces, a unit vector: the middle of the sector.
pub fn way(sector: i64) -> Vec2 {
    WAYS[sector as usize]
}

/// Whether `sector` mirrors its east-authored partner about the feet anchor.
pub fn is_mirrored(sector: i64) -> bool {
    matches!(sector, 3..=5)
}

/// The sector whose picture `sector` is the mirror of, about the feet anchor: east for west, and north and
/// south for themselves.
pub fn mirror_of(sector: i64) -> i64 {
    posmod(4 - sector, 8)
}

/// The heading's angle to the right-hand way, clockwise, from 0 to 360.
fn degrees(heading: Vec2) -> f64 {
    fposmod(rad_to_deg(heading.angle()), 360.0)
}
