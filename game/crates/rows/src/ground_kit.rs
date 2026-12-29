//! **The pictures the ground is laid from**, the family `art/illustrated/ground/`: each picture's name and
//! size, and the number it goes by as a source of the ground's tile set. The pictures are cut from the models
//! of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`; where each one lies is `GroundPaving`'s.
//!
//! A floor is the picture of a ground source of its own (`assets/ground_tileset.tres` names it) and is laid by
//! its place in the city. Everything else lies on a floor and leaves it clear round itself: a strip repeats
//! along its street, a thing lies once.
//!
//! Data only: it names pictures, and no place in the city.
//!
//! Replaces `src/city/ground_kit.gd`.

use base::{Cell, CellRect, Vec2};

/// Where the family is among the baked regions.
pub const FOLDER: &str = "illustrated/ground/";

/// The first number of the family's own sources, past every number a floor has.
pub const FIRST_SOURCE: i64 = 100;

/// Every picture of the family that lies on a floor, by its name, with its size.
const SIZES: &[(&str, Cell)] = &[
    ("alley_drain", Cell::new(32, 32)),
    ("alley_gutter_across", Cell::new(64, 12)),
    ("alley_gutter_up", Cell::new(12, 64)),
    ("alley_mouth_e", Cell::new(10, 64)),
    ("alley_mouth_n", Cell::new(64, 10)),
    ("alley_mouth_s", Cell::new(64, 10)),
    ("alley_mouth_w", Cell::new(10, 64)),
    ("broken_a", Cell::new(32, 32)),
    ("broken_b", Cell::new(32, 32)),
    ("broken_c", Cell::new(32, 32)),
    ("broken_d", Cell::new(32, 32)),
    ("broken_e", Cell::new(32, 32)),
    ("broken_f", Cell::new(32, 32)),
    ("corner_main_ne", Cell::new(80, 72)),
    ("corner_main_nw", Cell::new(80, 72)),
    ("corner_main_se", Cell::new(80, 72)),
    ("corner_main_sw", Cell::new(80, 72)),
    ("corner_ne", Cell::new(80, 72)),
    ("corner_nw", Cell::new(80, 72)),
    ("corner_se", Cell::new(80, 72)),
    ("corner_sw", Cell::new(80, 72)),
    ("cracked_a", Cell::new(32, 32)),
    ("cracked_b", Cell::new(32, 32)),
    ("cracked_c", Cell::new(32, 32)),
    ("cracked_d", Cell::new(32, 32)),
    ("cracked_e", Cell::new(32, 32)),
    ("cracked_f", Cell::new(32, 32)),
    ("crossing_across_a", Cell::new(80, 96)),
    ("crossing_across_b", Cell::new(80, 96)),
    ("crossing_main_e", Cell::new(8, 96)),
    ("crossing_main_n", Cell::new(128, 8)),
    ("crossing_main_s", Cell::new(128, 8)),
    ("crossing_main_w", Cell::new(8, 96)),
    ("crossing_up_a", Cell::new(120, 72)),
    ("crossing_up_b", Cell::new(120, 72)),
    ("curb_e", Cell::new(8, 64)),
    ("curb_main_e", Cell::new(8, 64)),
    ("curb_main_w", Cell::new(8, 64)),
    ("curb_n", Cell::new(64, 8)),
    ("curb_s", Cell::new(64, 8)),
    ("curb_w", Cell::new(8, 64)),
    ("drain_e", Cell::new(16, 32)),
    ("drain_n", Cell::new(32, 16)),
    ("drain_s", Cell::new(32, 16)),
    ("drain_w", Cell::new(16, 32)),
    ("gutter_e", Cell::new(8, 128)),
    ("gutter_n", Cell::new(128, 8)),
    ("gutter_s", Cell::new(128, 8)),
    ("gutter_w", Cell::new(8, 128)),
    ("hairline_a", Cell::new(32, 32)),
    ("hairline_b", Cell::new(32, 32)),
    ("hairline_c", Cell::new(32, 32)),
    ("hairline_d", Cell::new(32, 32)),
    ("hairline_e", Cell::new(32, 32)),
    ("hairline_f", Cell::new(32, 32)),
    ("her_steps", Cell::new(64, 64)),
    ("lawn_edge_e", Cell::new(6, 64)),
    ("lawn_edge_n", Cell::new(64, 6)),
    ("lawn_edge_s", Cell::new(64, 6)),
    ("lawn_edge_w", Cell::new(6, 64)),
    ("lid", Cell::new(32, 32)),
    ("line_across", Cell::new(64, 12)),
    ("line_main", Cell::new(12, 64)),
    ("line_up", Cell::new(12, 64)),
    ("mouth_e", Cell::new(8, 42)),
    ("mouth_n", Cell::new(40, 8)),
    ("mouth_s", Cell::new(40, 8)),
    ("mouth_w", Cell::new(8, 42)),
    ("patch_a", Cell::new(64, 32)),
    ("patch_b", Cell::new(96, 32)),
    ("patch_c", Cell::new(32, 64)),
    ("path_across", Cell::new(128, 42)),
    ("path_across_104_n", Cell::new(152, 146)),
    ("path_across_104_s", Cell::new(152, 146)),
    ("path_across_24_n", Cell::new(72, 66)),
    ("path_across_24_s", Cell::new(72, 66)),
    ("path_across_56_n", Cell::new(112, 98)),
    ("path_across_56_s", Cell::new(112, 98)),
    ("path_up", Cell::new(40, 128)),
    ("path_up_104_e", Cell::new(144, 152)),
    ("path_up_104_w", Cell::new(144, 152)),
    ("path_up_24_e", Cell::new(64, 72)),
    ("path_up_24_w", Cell::new(64, 72)),
    ("path_up_56_e", Cell::new(96, 112)),
    ("path_up_56_w", Cell::new(96, 112)),
    ("plate", Cell::new(32, 32)),
    ("play_edge_e", Cell::new(5, 64)),
    ("play_edge_n", Cell::new(64, 5)),
    ("play_edge_s", Cell::new(64, 5)),
    ("play_edge_w", Cell::new(5, 64)),
    ("play_mat", Cell::new(28, 20)),
    ("play_tile_light", Cell::new(16, 11)),
    ("ramp_e", Cell::new(80, 72)),
    ("ramp_main_e", Cell::new(80, 72)),
    ("ramp_main_w", Cell::new(80, 72)),
    ("ramp_n", Cell::new(80, 72)),
    ("ramp_s", Cell::new(80, 72)),
    ("ramp_w", Cell::new(80, 72)),
    ("round_large", Cell::new(176, 128)),
    ("round_large_e", Cell::new(36, 66)),
    ("round_large_n", Cell::new(64, 27)),
    ("round_large_s", Cell::new(64, 27)),
    ("round_large_w", Cell::new(36, 66)),
    ("round_middle", Cell::new(136, 100)),
    ("round_middle_e", Cell::new(42, 66)),
    ("round_middle_n", Cell::new(64, 29)),
    ("round_middle_s", Cell::new(64, 29)),
    ("round_middle_w", Cell::new(42, 66)),
    ("round_small", Cell::new(100, 72)),
    ("round_small_e", Cell::new(54, 66)),
    ("round_small_n", Cell::new(64, 32)),
    ("round_small_s", Cell::new(64, 32)),
    ("round_small_w", Cell::new(54, 66)),
    ("seam_a", Cell::new(32, 64)),
    ("seam_b", Cell::new(32, 64)),
    ("stop_east", Cell::new(8, 41)),
    ("stop_north", Cell::new(54, 8)),
    ("stop_south", Cell::new(54, 8)),
    ("stop_west", Cell::new(8, 41)),
    ("valve", Cell::new(32, 32)),
];

/// **The curbs a route may tint, with the part of each that takes the yellow**: the three px along the road, in
/// the picture's own px. The rest of the stone keeps its color, so the yellow is as wide as on a stone three px
/// wide.
const TINTED: &[(&str, CellRect)] = &[
    ("curb_n", CellRect::new(0, 0, 64, 3)),
    ("curb_s", CellRect::new(0, 2, 64, 3)),
    ("curb_w", CellRect::new(0, 0, 3, 64)),
    ("curb_e", CellRect::new(5, 0, 3, 64)),
    ("curb_main_w", CellRect::new(0, 0, 3, 64)),
    ("curb_main_e", CellRect::new(5, 0, 3, 64)),
];

/// The names of the pictures, in the order of their sources.
pub fn names() -> Vec<&'static str> {
    SIZES.iter().map(|&(name, _)| name).collect()
}

/// The source of picture `picture`.
pub fn source_of(picture: &str) -> i64 {
    let at = SIZES.iter().position(|&(name, _)| name == picture);
    FIRST_SOURCE + at.map_or(-1, |at| at as i64)
}

/// How big picture `picture` is, in px.
pub fn size_of(picture: &str) -> Vec2 {
    let (_, size) = SIZES
        .iter()
        .find(|(name, _)| *name == picture)
        .expect("a picture of the ground's family");
    Vec2::new(f64::from(size.x), f64::from(size.y))
}

/// The part of curb `picture` that takes the route's yellow.
pub fn tinted_part(picture: &str) -> CellRect {
    TINTED
        .iter()
        .find(|(name, _)| *name == picture)
        .expect("a curb a route tints")
        .1
}

/// The source of `picture` with the route's yellow on it: a source of its own for a curb, and the picture's
/// plain one for everything a route does not tint.
pub fn tinted_source_of(picture: &str) -> i64 {
    match TINTED.iter().position(|&(name, _)| name == picture) {
        Some(at) => FIRST_SOURCE + SIZES.len() as i64 + at as i64,
        None => source_of(picture),
    }
}

#[cfg(test)]
mod tests;
