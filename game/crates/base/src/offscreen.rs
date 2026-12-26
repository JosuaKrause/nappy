//! **How far out of her view something sent at her starts**: the distance to the edge of the visible box along
//! a heading (`boundary()`), and that plus the notice a row owes (`lead()`), each with the least it can be for
//! any heading (`min_boundary()`, `min_lead()`) for the checks that have no heading to ask about. Static and
//! stateless, pure functions of their arguments and the view's size and the default notice in `Tuning`.
//!
//! Replaces `src/offscreen.gd`.

use crate::floats::{is_zero_approx, minf};
use crate::{Vec2, tuning};

/// Distance from her to the edge of the view along `heading` — a ray to the edge of the
/// `tuning::VIEW_HALF_EXTENT` box, the same arithmetic `DangerEdge::_distance_to_edge` already draws the
/// screen-edge badge with, from her rather than from the camera. A thing created at once from off screen — a
/// patrol down the road — is at least this far out, so it starts genuinely off screen whichever way she is
/// walking rather than only on the one axis a flat number happened to cover. A thing warned of first is placed
/// by what she can see instead (`VisibleView::clear_of_sight()`), which is the camera's view and the controls'
/// corners.
pub fn boundary(heading: Vec2) -> f64 {
    let mut reach = f64::INFINITY;
    if !is_zero_approx(heading.x()) {
        reach = minf(reach, tuning::VIEW_HALF_EXTENT.x() / heading.x().abs());
    }
    if !is_zero_approx(heading.y()) {
        reach = minf(reach, tuning::VIEW_HALF_EXTENT.y() / heading.y().abs());
    }
    reach
}

/// The least `boundary()` can be for any heading — the vertical axis, since 180 is smaller than the 320 the
/// horizontal one gives — and the floor under where anything warned of first is placed
/// (`offscreen::min_boundary()`), which a covered corner of the joystick scheme would otherwise bring nearer on
/// a shallow way down to one side. What a fairness check needs when it has no particular heading to ask about:
/// `EventDef::validate()` checks a row's own geometry against the worst case the director could ever site it
/// in, not the case a given walk happens to produce.
pub fn min_boundary() -> f64 {
    tuning::VIEW_HALF_EXTENT.y()
}

/// How far out along `heading` something that travels toward her and is created at once starts — a patrol the
/// director sends down the road: outside the view (`boundary()`) and `notice` seconds further still, at
/// `closing_speed`. Something warned of before it exists is placed just out of sight instead
/// (`SpawnSiting::just_out_of_sight()`).
///
/// **`closing_speed` is the row's own speed plus `WALK_SPEED`, not the row's speed alone** — she is usually
/// walking into it, so the gap between the siting and the boundary closes at both speeds together. At the
/// default 200ms of `notice`, that is 58px of margin for `cyclist` (165px/s) and 60px for `charging_dog`
/// (175.5px/s pursuing) — neither number is authored anywhere else, this function is where a row's own notice
/// turns into pixels, per heading.
///
/// Where a caller has none of its own: `notice` is `tuning::OFFSCREEN_NOTICE`.
pub fn lead(heading: Vec2, closing_speed: f64, notice: f64) -> f64 {
    boundary(heading) + closing_speed * notice
}

/// The least `lead()` can be for a row closing at `closing_speed` and giving `notice` seconds of it, whichever
/// way she is heading — `min_boundary()` plus the same margin. What `EventDef::validate()` needs for the same
/// reason `min_boundary()` does: a per-row floor that does not depend on a heading nothing at validation time
/// has chosen yet.
///
/// Where a caller has none of its own: `notice` is `tuning::OFFSCREEN_NOTICE`.
pub fn min_lead(closing_speed: f64, notice: f64) -> f64 {
    min_boundary() + closing_speed * notice
}

#[cfg(test)]
mod tests;
