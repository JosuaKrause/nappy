//! The size the screen is drawn for, and how a turned phone maps onto it.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/ui/screen_orientation.gd`, `src/ui/button_geometry.gd`,
//! `src/ui/touch_controls.gd`.
//!
//! Follows the engine's `core/math/transform_2d.cpp`; its notice stands in the crate's `LICENSE-godot.txt`.

use crate::floats::deg_to_rad;
use crate::{Rect, Vec2, angles};

/// How much larger than it is painted a button catches a press, each way.
pub(crate) const CATCH_SCALE: f64 = 1.05;

/// The box every screen in this game is authored against, matching `project.godot`'s own
/// `window/size/viewport_width` and `window/size/viewport_height`.
pub const DESIGN_SIZE: Vec2 = Vec2::new(1280.0, 720.0);

/// The same box, axes swapped — what `content_scale_size` becomes while rotated.
pub const ROTATED_SIZE: Vec2 = Vec2::new(720.0, 1280.0);

/// Only a touch device in a portrait window rotates. A narrow desktop window is portrait too, and is
/// deliberately left alone — the same reasoning the retired CSS rotate overlay in `export_presets.cfg` used to
/// gate its own message on `(hover: none) and (pointer: coarse)` together with `(orientation: portrait)`, so a
/// desktop window merely taller than it is wide was never told to rotate. `touch_available` is passed in rather
/// than read here (`TouchInput .available()` is the one real place that asks the platform), so a test can ask
/// this question without a touchscreen — the same split `TouchControls::_touch` already makes between the
/// platform fact and the policy built on it.
pub fn wants_rotation(window_size: Vec2, touch_available: bool) -> bool {
    touch_available && window_size.y() > window_size.x()
}

/// A point already in the rotated 720x1280 box — where a real touch arrives once `content_scale_size` is
/// swapped — back into the 1280x720 box `TouchControls`' own constants are authored against. Identity while not
/// rotating, so a call site does not have to ask twice.
pub fn to_design_space(position: Vec2, rotate: bool) -> Vec2 {
    if !rotate {
        return position;
    }
    // The engine's `Transform2D`, turned a quarter and moved so that the two boxes' middles fall on each other,
    // then turned back (`affine_inverse()`), each sum in 32 bits as its parts are.
    let quarter = deg_to_rad(90.0) as f32;
    let (sine, cosine) = (angles::sin_32(quarter), angles::cos_32(quarter));
    let (middle, turned) = (DESIGN_SIZE * 0.5, ROTATED_SIZE * 0.5);
    let origin_x = turned.x - (cosine * middle.x + -sine * middle.y);
    let origin_y = turned.y - (sine * middle.x + cosine * middle.y);
    let whole = 1.0 / (cosine * cosine - -sine * sine);
    let across = (cosine * whole, sine * -whole);
    let down = (-sine * -whole, cosine * whole);
    let back_x = across.0 * -origin_x + down.0 * -origin_y;
    let back_y = across.1 * -origin_x + down.1 * -origin_y;
    Vec2 {
        x: across.0 * position.x + down.0 * position.y + back_x,
        y: across.1 * position.x + down.1 * position.y + back_y,
    }
}

/// The 5% margin of a rectangular target drawn at `drawn`: the same rectangle, `CATCH_SCALE` times its size
/// each way, about its own centre.
pub fn margin_rect(drawn: Rect) -> Rect {
    let size = drawn.size * CATCH_SCALE;
    Rect::at(drawn.center() - size * 0.5, size)
}

/// Whether `point` is within the 5% margin of a round button painted at `center`.
pub fn contains(point: Vec2, center: Vec2, visual_radius: f64) -> bool {
    point.distance_squared_to(center) <= angles::pow(visual_radius * CATCH_SCALE, 2.0)
}

/// How soon a second press has to land to read as a double, in seconds.
pub const DOUBLE_TAP_SECONDS: f64 = 0.35;

/// The two fixed points `Mode::JOYSTICK` aims from — see the class doc's own paragraph on why the two modes
/// disagree here. *(2026-09-06, the player: "define two points equally apart from the border on each side (same
/// distance from top/bottom/and its own side)".)* M83 put each the same distance from the top, the bottom and
/// its own side, which made that distance 360 in the 1280x720 design box — `(360, 360)` and `(920, 360)`.
/// *(2026-09-07: "Move the center of the focal points 1/3 towards the sides and 1/3 towards the bottom of the
/// screen.")* A third of the remaining gap to each edge is 120px, so `(240, 480)` and `(1040, 480)`. The title
/// draws its two joystick buttons on these same points, so the button pressed is where that side's ring
/// appears. Authored in **design space**, not world space: they are a fixed place on the glass, not a place in
/// the city, so they have to make the same design→presented→world trip a raw touch's own position does — see
/// `_on_tap()`'s own doc.
pub const FOCUS_LEFT: Vec2 = Vec2::new(240.0, 480.0);

pub const FOCUS_RIGHT: Vec2 = Vec2::new(1040.0, 480.0);

#[cfg(test)]
mod tests;
