//! The pictures a tree is drawn as, and the ground its trunk takes for each: the one place that says both, so
//! the prop that draws a tree (`Prop`) and the planner that keeps the day's events off a street tree's ground
//! (`StreetTrees::planted()`) read one answer rather than each working it out.
//!
//! **Data, with no scene.** Every answer is read off the baked region table (`AtlasTable::native_size()`),
//! which answers with nothing acquired, so a headless planner asks it ahead of any `City` existing. The regions
//! sit in the "decoration" atlas group, which the city holds on its library while it stands, so a prop drawing
//! one always finds it.
//!
//! Replaces `src/city/tree_pictures.gd`.

use crate::PictureSizes;
use base::floats::maxf;
use base::{GroundShape, Vec2};

/// Region names of the trees, in the order a prop's variant picks them (`region()`).
pub const REGIONS: &[&str] = &["props/tree_a", "props/tree_b"];

/// The bare trunk of each picture of `REGIONS`: its width, and how far up from the ground it shows below the
/// crown, in px of the picture.
const TRUNKS: &[Vec2] = &[Vec2::new(4.0, 11.0), Vec2::new(4.0, 18.0)];

/// The fraction of a tree picture's own width its ground shape reaches from the trunk: the point the shadow is
/// drawn from and the footprint an event is kept out of.
const REACH_FRACTION: f64 = 0.28;

/// The picture a tree of `variant` is drawn as.
pub fn region(variant: i64) -> &'static str {
    REGIONS[picture_of(variant)]
}

/// A tree's ground shape: a point reaching `REACH_FRACTION` of its picture's width, drawn `scaled` times its
/// picture's own size.
pub fn shape(sizes: &PictureSizes, variant: i64, scaled: f64) -> GroundShape {
    ground_of(drawn_size(sizes, variant, scaled))
}

/// The size a tree of `variant` is drawn at when it is `scaled` times its picture's own size, in px: the one
/// place that multiplies the two, which the prop's drawing and `shape()` both ask.
pub fn drawn_size(sizes: &PictureSizes, variant: i64, scaled: f64) -> Vec2 {
    let native = sizes
        .picture(region(variant))
        .map(|picture| picture.native)
        .unwrap_or_default();
    Vec2::new(f64::from(native.x), f64::from(native.y)) * scaled
}

/// The size a street tree of `variant` is drawn at: its picture's own, the one place that says so, which `Prop`
/// draws `Kind::StreetTree` at and `street_tree_shape()` grounds it by.
pub fn street_tree_size(sizes: &PictureSizes, variant: i64) -> Vec2 {
    drawn_size(sizes, variant, 1.0)
}

/// The size the bare trunk of a tree of `variant` is drawn at when it is `scaled` times its picture's own size,
/// up from its ground point.
pub fn trunk_size(variant: i64, scaled: f64) -> Vec2 {
    TRUNKS[picture_of(variant)] * scaled
}

/// A street tree's ground shape, at `street_tree_size()`, which `Prop` takes for `Kind::StreetTree` and
/// `widest_reach()` keeps clear.
pub fn street_tree_shape(sizes: &PictureSizes, variant: i64) -> GroundShape {
    ground_of(street_tree_size(sizes, variant))
}

/// The widest tree picture's width at its own size, in px: what a park tree's spacing is worked out from
/// (`ParkTrees::_min_tree_spacing()`), at the largest scale a park tree is rolled.
pub fn widest_canopy(sizes: &PictureSizes) -> f64 {
    let mut widest = 0.0;
    for variant in 0..REGIONS.len() {
        widest = maxf(widest, drawn_size(sizes, variant as i64, 1.0).x());
    }
    widest
}

/// How far the widest tree's ground shape reaches at its picture's own size, the size a street tree is drawn
/// at, in px: which picture a pit gets is decided where its prop is built, so a planner keeps clear the widest.
/// The planners' determinism rests on this number, and the region table's size is the source picture's own:
/// `tests/test_atlas_library.gd`'s `_test_baked_pixels_are_todays_pictures` compares every baked region, the
/// trees included, against the imported picture pixel for pixel, size included.
pub fn widest_reach(sizes: &PictureSizes) -> f64 {
    let mut widest = 0.0;
    for variant in 0..REGIONS.len() {
        widest = maxf(widest, street_tree_shape(sizes, variant as i64).reach());
    }
    widest
}

/// Which picture a tree of `variant` is.
fn picture_of(variant: i64) -> usize {
    (variant.unsigned_abs() % REGIONS.len() as u64) as usize
}

/// The ground shape of a tree drawn `size` large: the one place that says how much of its width it reaches.
fn ground_of(size: Vec2) -> GroundShape {
    GroundShape::point(size.x() * REACH_FRACTION)
}
