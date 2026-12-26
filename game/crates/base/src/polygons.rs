//! Lines and outlines on the ground: what the old game asks Godot's `Geometry2D`.
//!
//! An outline is its corners in order, the last joined to the first. The four that cut and join outlines (`clip`,
//! `intersect`, `merge`, `triangulate`) are asked for pictures alone (shadows, roofs, a fire's light), so theirs may
//! start at another corner than the engine's answer does; the others reach the rules and are the same to the bit.
//!
//! Follows the engine's `core/math/geometry_2d.h` and `triangulate.cpp`; its notice stands in the crate's `LICENSE-godot.txt`.

use crate::Vec2;
use crate::floats::{CMP_EPSILON, clampf};
use crate::sort::sort_custom;
use crate::vec2::nearly_equal;

/// The place of the line from `a` to `b` nearest to `place`: `get_closest_point_to_segment()`.
pub fn closest_on_segment(place: Vec2, a: Vec2, b: Vec2) -> Vec2 {
    let way = b - a;
    let squared = way.length_squared();
    if squared < 1e-20 {
        return a;
    }
    let share = way.dot(place - a) as f32 / squared as f32;
    if share <= 0.0 {
        a
    } else if share >= 1.0 {
        b
    } else {
        a + way * f64::from(share)
    }
}

/// The two places nearest to one another, the first on `a1` to `a2` and the second on `b1` to `b2`:
/// `get_closest_points_between_segments()`.
pub fn closest_between_segments(a1: Vec2, a2: Vec2, b1: Vec2, b2: Vec2) -> (Vec2, Vec2) {
    let held = |share: f32| clampf(f64::from(share), 0.0, 1.0) as f32;
    let dot = |p: Vec2, q: Vec2| p.dot(q) as f32;
    let (way_a, way_b, between) = (a2 - a1, b2 - b1, a1 - b1);
    let (a, e, f) = (dot(way_a, way_a), dot(way_b, way_b), dot(way_b, between));
    let (s, t);
    if a <= EPSILON && e <= EPSILON {
        return (a1, b1);
    } else if a <= EPSILON {
        s = 0.0;
        t = held(f / e);
    } else {
        let c = dot(way_a, between);
        if e <= EPSILON {
            t = 0.0;
            s = held(-c / a);
        } else {
            let b = dot(way_a, way_b);
            let slant = a * e - b * b;
            let along_a = if slant == 0.0 {
                0.0
            } else {
                held((b * f - c * e) / slant)
            };
            let along_b = (b * along_a + f) / e;
            if along_b < 0.0 {
                t = 0.0;
                s = held(-c / a);
            } else if along_b > 1.0 {
                t = 1.0;
                s = held((b - c) / a);
            } else {
                t = along_b;
                s = along_a;
            }
        }
    }
    (a1 + way_a * f64::from(s), b1 + way_b * f64::from(t))
}

/// Where the two lines cross, or `None`: `segment_intersects_segment()`.
pub fn where_segments_cross(a1: Vec2, a2: Vec2, b1: Vec2, b2: Vec2) -> Option<Vec2> {
    let way = a2 - a1;
    let squared = way.length_squared();
    if squared <= 0.0 {
        return None;
    }
    // Both ends of the second line as seen from the first: how far along it, and how far beside.
    let unit = way / squared;
    let seen = |place: Vec2| {
        let from = place - a1;
        Vec2 {
            x: from.x * unit.x + from.y * unit.y,
            y: from.y * unit.x - from.x * unit.y,
        }
    };
    let (c, d) = (seen(b1), seen(b2));
    if (c.y < -EPSILON && d.y < -EPSILON) || (c.y > EPSILON && d.y > EPSILON) {
        return None;
    }
    if nearly_equal(c.y, d.y) {
        return None;
    }
    let along = d.x + (c.x - d.x) * d.y / (d.y - c.y);
    if !(0.0..=1.0).contains(&along) {
        return None;
    }
    Some(a1 + way * f64::from(along))
}

/// `is_point_in_polygon()`.
pub fn is_inside(place: Vec2, outline: &[Vec2]) -> bool {
    if outline.len() < 3 {
        return false;
    }
    let start = Vec2::new(1e20, 1e20);
    let most = outline
        .iter()
        .fold(-start, |most, corner| most.max(*corner));
    let least = outline
        .iter()
        .fold(start, |least, corner| least.min(*corner));
    let outside = most + (most - least) * Vec2::new(1.221313, 1.512312);
    let mut crossed = 0;
    for (a, b) in edges(outline) {
        if let Some(at) = where_segments_cross(a, b, place, outside) {
            crossed += 1;
            if at.is_equal_approx(place) {
                return true;
            }
        }
    }
    crossed % 2 == 1
}

/// `is_polygon_clockwise()`.
pub fn is_clockwise(outline: &[Vec2]) -> bool {
    let sum = edges(outline).fold(0.0_f32, |sum, (a, b)| sum + (b.x - a.x) * (b.y + a.y));
    outline.len() >= 3 && sum > 0.0
}

/// The least outline with no dent that holds all of `places`, its first corner given again at the end as the
/// engine does: `convex_hull()`.
pub fn convex_hull(places: &[Vec2]) -> Vec<Vec2> {
    let mut places = places.to_vec();
    sort_custom(
        &mut places,
        |a, b| if a.x == b.x { a.y < b.y } else { a.x < b.x },
    );
    let mut hull: Vec<Vec2> = Vec::new();
    let mut add = |place: Vec2, least: usize| {
        while hull.len() >= least && turn(hull[hull.len() - 2], hull[hull.len() - 1], place) <= 0.0
        {
            hull.pop();
        }
        hull.push(place);
        hull.len()
    };
    let mut half = 0;
    for place in &places {
        half = add(*place, 2);
    }
    for place in places.iter().rev().skip(1) {
        add(*place, half + 1);
    }
    hull
}

/// What of `outline` is not in `cut`: `clip_polygons()`. A hole comes as an outline that runs the other way.
#[expect(unused_variables, reason = "the body is still to be written")]
pub fn clip(outline: &[Vec2], cut: &[Vec2]) -> Vec<Vec<Vec2>> {
    todo!()
}

/// What the two share: `intersect_polygons()`.
#[expect(unused_variables, reason = "the body is still to be written")]
pub fn intersect(a: &[Vec2], b: &[Vec2]) -> Vec<Vec<Vec2>> {
    todo!()
}

/// The two as one: `merge_polygons()`.
#[expect(unused_variables, reason = "the body is still to be written")]
pub fn merge(a: &[Vec2], b: &[Vec2]) -> Vec<Vec<Vec2>> {
    todo!()
}

/// The outline as triangles, three corner numbers each, or nothing where it cannot be cut: `triangulate_polygon()`.
pub fn triangulate(outline: &[Vec2]) -> Vec<[usize; 3]> {
    let area: f32 = {
        let last = outline.last().into_iter();
        let before = last.chain(outline);
        let sum = before
            .zip(outline)
            .fold(0.0_f32, |sum, (a, b)| sum + a.cross(*b) as f32);
        sum * 0.5
    };
    let mut left: Vec<usize> = (0..outline.len()).collect();
    if left.len() < 3 {
        return Vec::new();
    }
    if area <= 0.0 {
        left.reverse();
    }
    let mut triangles = Vec::new();
    // Corners in one line hold the strict cut up. Only when a whole round found nothing are flat triangles let pass.
    let mut relaxed = false;
    let mut tries = 2 * left.len();
    let mut v = left.len() - 1;
    while left.len() > 2 {
        if tries == 0 {
            if relaxed {
                return Vec::new();
            }
            relaxed = true;
            tries = 2 * left.len() + 1;
        }
        tries -= 1;
        let next = |at: usize| if at < left.len() { at } else { 0 };
        let u = next(v);
        v = next(u + 1);
        let w = next(v + 1);
        if can_be_cut_off(outline, &left, [u, v, w], relaxed) {
            triangles.push([left[u], left[v], left[w]]);
            left.remove(v);
            tries = 2 * left.len();
        }
    }
    triangles
}

const EPSILON: f32 = CMP_EPSILON as f32;

/// The outline's sides, the one from its last corner to its first at the end.
fn edges(outline: &[Vec2]) -> impl Iterator<Item = (Vec2, Vec2)> {
    let next = outline.iter().cycle().skip(1);
    outline.iter().copied().zip(next.copied())
}

/// Over 0 where the way from `a` over `b` to `c` turns one way, and under it for the other.
fn turn(a: Vec2, b: Vec2, c: Vec2) -> f32 {
    (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
}

/// Whether the triangle of three neighbors, given by their places in `left`, turns the right way and holds none of the
/// other corners.
fn can_be_cut_off(outline: &[Vec2], left: &[usize], corners: [usize; 3], relaxed: bool) -> bool {
    let [a, b, c] = corners.map(|corner| outline[left[corner]]);
    let least = if relaxed { -EPSILON } else { EPSILON };
    if least > turn(a, b, c) {
        return false;
    }
    let holds = |place: Vec2| {
        let side = |from: Vec2, to: Vec2, place: Vec2| {
            (to.x - from.x) * (place.y - from.y) - (to.y - from.y) * (place.x - from.x)
        };
        let sides = [side(b, c, place), side(c, a, place), side(a, b, place)];
        sides
            .iter()
            .all(|side| if relaxed { *side > 0.0 } else { *side >= 0.0 })
    };
    !(0..left.len()).any(|at| !corners.contains(&at) && holds(outline[left[at]]))
}
