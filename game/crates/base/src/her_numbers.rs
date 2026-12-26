//! Her own numbers that others hold something against: how tall she is drawn, the pram's circle, how far the camera leads her.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/player/stroller.gd`, `src/player/lead_growth.gd`, `src/player/view_shake.gd`.

use crate::Vec2;

/// The baby's own three, which ride over the pram rather than over her. See `Baby::Cue`.
pub const BABY_ZZZ: &str = "props/baby_zzz";

/// The pram's own body radius, smaller than `_pram_shape`'s 12px — **8px is the pinned recommendation, open to
/// overturn** if the far half still reads as too much or too little to clip through. `PramCollisionShape2D`'s
/// centre sits on the circumference of her own body (`tuning::PLAYER_BODY_RADIUS`, 14px out along `_facing`)
/// rather than at the pram's drawn presentation offset — *(PLAYTEST-57: "place the center of the stroller
/// hitbox at the circumference of the player hitbox", "and don't make it too big")* — so the pram's far half
/// overlaps whatever it meets and she can stand against a wall while the pram no longer clips through a corner
/// whole. `scenes/player/stroller.tscn`'s own `CircleShape2D` on `PramCollisionShape2D` carries this same
/// number; `tests/test_stroller.gd` checks the scene against it directly, the same way its
/// `_test_the_pram_is_the_size_the_rules_think_it_is` does for her own body.
pub const PRAM_BODY_RADIUS: f64 = 8.0;

/// How tall she is, in px, from the ground point her sprite is anchored at. Only the cue above the pram needs
/// it, and it needs it as a number rather than as a texture size because the cue is placed before anything is
/// drawn.
pub const FIGURE_HEIGHT: f64 = 46.0;

/// **Where her walking follow's look-ahead comes to rest, facing `facing`** (unit): `tuning::CAMERA_LOOK_AHEAD`
/// px ahead of her, squashed on the screen's up-down axis as the ground is, and `up` px more straight up the
/// screen as far as she faces that way (`_share_up()`): what she has from her first steps, and keeps while she
/// stands. The part that grows as she goes on is `longest_lead_for()`'s.
///
/// Where a caller has none of its own: `up` is `tuning::CAMERA_LOOK_AHEAD_UP`.
pub fn lead_for(facing: Vec2, up: f64) -> Vec2 {
    todo!()
}

/// **The furthest her view leads her going `way`** (unit), once the part that grows is whole at the longest
/// reach a run may ask for: `lead_for()` and `LeadGrowth::furthest_for()`. What has to hold wherever her view
/// can come to asks this one.
pub fn longest_lead_for(way: Vec2) -> Vec2 {
    todo!()
}

/// The furthest it leads her going `way` (unit), at the longest reach a run may ask for: what everything that
/// asks where her view can come to adds to the rest of the lead (`her_numbers::longest_lead_for()`).
pub fn furthest_for(way: Vec2) -> Vec2 {
    todo!()
}

/// **How strong a shake is at `distance` from the explosion**, as a share of `tuning::VIEW_SHAKE_PX` (0 to 1)
/// for an explosion whose shake is felt out to `reach`: the full share on top of it, falling in a straight line
/// to nothing at `reach`. The shake reaches further than the explosion's noise does, so a near explosion out of
/// her sight shakes the view without its bang reaching her.
pub fn share_at(distance: f64, reach: f64) -> f64 {
    todo!()
}
