//! Lines and outlines cut into triangles, the way the old game's engine cuts them.
//!
//! Follows the engine's `RendererCanvasCull::canvas_item_add_polyline()`; its notice stands in the crate's `LICENSE-godot.txt`.

use base::{Vec2, polygons};

/// How far a corner may reach out, in halves of the line's width.
const LONGEST_CORNER: f64 = 3.0;

/// Hands on the triangles of a line through `points`, `width` px wide, its corners pointed. A line whose last point is its
/// first is closed.
pub(crate) fn line(points: &[Vec2], width: f64, mut lay: impl FnMut([Vec2; 3])) {
    let last = points.len().saturating_sub(1);
    if last == 0 {
        return;
    }
    let is_closed = points[0].is_equal_approx(points[last]);
    // The way of the first piece that has any length from `at` on, or up to it.
    let after = |at: usize| (at..last).find_map(|line| way(points[line], points[line + 1]));
    let before = |at: usize| {
        (0..at)
            .rev()
            .find_map(|line| way(points[line], points[line + 1]))
    };
    let (Some(first), Some(end)) = (after(0), before(last)) else {
        return;
    };
    let edge = |at: usize| {
        let into = before(at).unwrap_or(if is_closed { end } else { first });
        let out = after(at).unwrap_or(if is_closed { first } else { end });
        corner(into, out) * (width * 0.5)
    };
    let mut behind = edge(0);
    for at in 1..=last {
        let ahead = edge(at);
        let (from, to) = (points[at - 1], points[at]);
        lay([from + behind, to + ahead, from - behind]);
        lay([to + ahead, from - behind, to - ahead]);
        behind = ahead;
    }
}

fn way(from: Vec2, to: Vec2) -> Option<Vec2> {
    let way = (to - from).normalized();
    (way != Vec2::ZERO).then_some(way)
}

/// From the line's middle to its left edge where a piece running `into` a point goes on `out` of it, for a line two wide.
fn corner(into: Vec2, out: Vec2) -> Vec2 {
    let straight = Vec2::new(out.y(), -out.x());
    let half = (straight + Vec2::new(into.y(), -into.x())).normalized();
    let share = half.dot(straight);
    // Where it turns back on itself there is no corner to point.
    if half == Vec2::ZERO || share <= 0.0 {
        return straight;
    }
    half * (1.0 / share).min(LONGEST_CORNER)
}

/// The triangles of the outlines met so far. The houses' shade is the same for the whole day and drawn in every picture, so
/// each outline is cut once.
#[derive(Clone, Debug, Default)]
pub(crate) struct Cut {
    known: Vec<(u64, Vec<Vec2>, Vec<[Vec2; 3]>)>,
}

/// More than a city's shade has in view; past it all is forgotten and cut anew.
const MOST_KNOWN: usize = 4096;

impl Cut {
    /// Hands on the triangles of `outline`, which may be bent any way.
    pub(crate) fn triangles(&mut self, outline: &[Vec2], mut lay: impl FnMut([Vec2; 3])) {
        if let [a, b, c] = *outline {
            lay([a, b, c]);
            return;
        }
        let sum = sum_of(outline);
        let line = self.known.partition_point(|(known, ..)| *known < sum);
        let is_known = self.known[line..]
            .iter()
            .take_while(|(known, ..)| *known == sum)
            .position(|(_, points, _)| points == outline);
        let line = match is_known {
            Some(on) => line + on,
            None if self.known.len() >= MOST_KNOWN => {
                self.known.clear();
                self.known.push(cut(sum, outline));
                0
            }
            None => {
                self.known.insert(line, cut(sum, outline));
                line
            }
        };
        for triangle in &self.known[line].2 {
            lay(*triangle);
        }
    }
}

fn cut(sum: u64, outline: &[Vec2]) -> (u64, Vec<Vec2>, Vec<[Vec2; 3]>) {
    let triangles = polygons::triangulate(outline)
        .into_iter()
        .map(|corners| corners.map(|corner| outline[corner]))
        .collect();
    (sum, outline.to_vec(), triangles)
}

/// A number of the outline's bits, to find it by.
fn sum_of(outline: &[Vec2]) -> u64 {
    outline
        .iter()
        .flat_map(|corner| [corner.x, corner.y])
        .fold(0xcbf2_9ce4_8422_2325, |sum, part| {
            (sum ^ u64::from(part.to_bits())).wrapping_mul(0x0000_0100_0000_01b3)
        })
}

#[cfg(test)]
mod tests;
