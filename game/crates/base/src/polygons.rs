//! Lines and outlines on the ground: what the old game asks Godot's `Geometry2D`.
//!
//! An outline is its corners in order, the last joined to the first. The four that cut and join outlines (`clip`,
//! `intersect`, `merge`, `triangulate`) are asked for pictures alone (shadows, roofs, a fire's light), so theirs may
//! start at another corner than the engine's answer does; the others reach the rules and are the same to the bit.

use crate::Vec2;

/// The place of the line from `a` to `b` nearest to `place`: `get_closest_point_to_segment()`.
pub fn closest_on_segment(place: Vec2, a: Vec2, b: Vec2) -> Vec2 {
    todo!()
}

/// The two places nearest to one another, the first on `a1` to `a2` and the second on `b1` to `b2`:
/// `get_closest_points_between_segments()`.
pub fn closest_between_segments(a1: Vec2, a2: Vec2, b1: Vec2, b2: Vec2) -> (Vec2, Vec2) {
    todo!()
}

/// Where the two lines cross, or `None`: `segment_intersects_segment()`.
pub fn where_segments_cross(a1: Vec2, a2: Vec2, b1: Vec2, b2: Vec2) -> Option<Vec2> {
    todo!()
}

/// `is_point_in_polygon()`.
pub fn is_inside(place: Vec2, outline: &[Vec2]) -> bool {
    todo!()
}

/// `is_polygon_clockwise()`.
pub fn is_clockwise(outline: &[Vec2]) -> bool {
    todo!()
}

/// The least outline with no dent that holds all of `places`, its first corner given again at the end as the
/// engine does: `convex_hull()`.
pub fn convex_hull(places: &[Vec2]) -> Vec<Vec2> {
    todo!()
}

/// What of `outline` is not in `cut`: `clip_polygons()`. A hole comes as an outline that runs the other way.
pub fn clip(outline: &[Vec2], cut: &[Vec2]) -> Vec<Vec<Vec2>> {
    todo!()
}

/// What the two share: `intersect_polygons()`.
pub fn intersect(a: &[Vec2], b: &[Vec2]) -> Vec<Vec<Vec2>> {
    todo!()
}

/// The two as one: `merge_polygons()`.
pub fn merge(a: &[Vec2], b: &[Vec2]) -> Vec<Vec<Vec2>> {
    todo!()
}

/// The outline as triangles, three corner numbers each, or nothing where it cannot be cut: `triangulate_polygon()`.
pub fn triangulate(outline: &[Vec2]) -> Vec<[usize; 3]> {
    todo!()
}
