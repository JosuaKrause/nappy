//! The size the screen is drawn for, and how a turned phone maps onto it.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/ui/screen_orientation.gd`, `src/ui/button_geometry.gd`.

use crate::{Rect, Vec2};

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
    todo!()
}

/// A point already in the rotated 720x1280 box — where a real touch arrives once `content_scale_size` is
/// swapped — back into the 1280x720 box `TouchControls`' own constants are authored against. Identity while not
/// rotating, so a call site does not have to ask twice.
pub fn to_design_space(position: Vec2, rotate: bool) -> Vec2 {
    todo!()
}

/// The 5% margin of a rectangular target drawn at `drawn`: the same rectangle, `CATCH_SCALE` times its size
/// each way, about its own centre.
pub fn margin_rect(drawn: Rect) -> Rect {
    todo!()
}

/// Whether `point` is within the 5% margin of a round button painted at `center`.
pub fn contains(point: Vec2, center: Vec2, visual_radius: f64) -> bool {
    todo!()
}
