//! The size the screen is drawn for, and how a turned phone maps onto it.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/ui/screen_orientation.gd`, `src/ui/button_geometry.gd`,
//! `src/ui/touch_controls.gd`.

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
