//! How much of the street the pictures of a few rows cover.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/events/simulation/views/dog_walker_look.gd`, `src/events/simulation/views/leaf_blower_look.gd`, `src/events/simulation/views/loose_dog_look.gd`, `src/events/simulation/views/rat_look.gd`, `src/events/simulation/views/steam_look.gd`,
//! `src/events/simulation/views/figure_look.gd`.

use crate::{event_def, picture_sizes::PictureSizes};
use base::{Rect, Vec2};

/// The dog_walker_look_box about his feet that his dog, its long shadow and the leash are drawn in, whichever way he goes and
/// while the dog comes round.
pub fn dog_walker_look_box() -> Rect {
    todo!()
}

/// The leaf_blower_look_box about his feet that he, his shadow and the air are drawn in, whichever way he faces.
pub fn leaf_blower_look_box() -> Rect {
    todo!()
}

/// The loose_dog_look_box about its feet the leash is drawn in, whichever way the dog came: `trails` px all round.
pub fn loose_dog_look_box(trails: f64) -> Rect {
    todo!()
}

/// How far the picture of somebody of the crowd, or of a car, reaches past its place along the street it goes on, in px:
/// sideways, or up the picture on one that runs up. Whoever is set down leaves so much inside the map, so the draws of a
/// morning go by it, and what is seen whole of a walker is measured by it. The crowd is handed `sizes` when it is made. The
/// old `AgentLook.entry_clearance()` of the two looks of the crowd.
pub fn crowd_picture_clearance(sizes: &PictureSizes, is_a_car: bool, runs_up: bool) -> f64 {
    let _ = (sizes, is_a_car, runs_up);
    todo!()
}

/// The box one picture fills about its feet, in px.
pub const BOX: Rect = Rect::new(-15.0, -15.0, 30.0, 25.0);

/// The box one picture fills about the grate's middle, in px.
pub const STEAM_LOOK_BOX: Rect = Rect::new(-24.0, -74.0, 48.0, 84.0);

/// **Who runs behind the first figure of a row drawn as `look`**, where `PACK_SLOTS` puts a child: the other
/// children, the policeman `trails` px behind the robber, nobody for any other.
pub fn followers(look: event_def::Look, trails: f64) -> Vec<Vec2> {
    todo!()
}
