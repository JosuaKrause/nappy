//! A place in the whole numbers Clipper2 reckons with, and what it asks of two, three and four of them.
//!
//! Ported from Clipper2 1.5.4 (`clipper.core.h`), copyright Angus Johnson 2010-2025, under the Boost Software License
//! 1.0, which stands beside this file as LICENSE-CLIPPER2.txt.

#[cfg(test)]
mod tests;

use crate::Vec2;

/// How many whole steps a px has: the first power of two above the 100,000 that Godot's five digits ask for.
const STEPS: f64 = 131_072.0;
/// The farthest a place may lie from the middle, in steps. Clipper2 cuts nothing that reaches beyond.
const FARTHEST: f64 = (i64::MAX >> 2) as f64;

/// A place in whole steps.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Spot {
    pub x: i64,
    pub y: i64,
}

impl Spot {
    /// The step nearest to `place`, or `None` where it lies too far out to be cut.
    pub fn of(place: Vec2) -> Option<Self> {
        let (x, y) = (place.x() * STEPS, place.y() * STEPS);
        (x.abs() <= FARTHEST && y.abs() <= FARTHEST).then(|| Self {
            x: x.round() as i64,
            y: y.round() as i64,
        })
    }

    pub fn place(self) -> Vec2 {
        Vec2::new(self.x as f64 / STEPS, self.y as f64 / STEPS)
    }

    /// Whether the two are at most one step apart each way.
    pub fn touches(self, other: Self) -> bool {
        (self.x - other.x).abs() < 2 && (self.y - other.y).abs() < 2
    }
}

/// Which way the path from `a` over `b` to `c` turns: 1, -1, or 0 where it goes on in one line. Exact.
pub fn turn(a: Spot, b: Spot, c: Spot) -> i32 {
    let product = |p: i64, q: i64| i128::from(p) * i128::from(q);
    let one = product(b.x - a.x, c.y - b.y);
    match one.cmp(&product(b.y - a.y, c.x - b.x)) {
        std::cmp::Ordering::Greater => 1,
        std::cmp::Ordering::Less => -1,
        std::cmp::Ordering::Equal => 0,
    }
}

/// The same as a number, rounded: 0 also where three far places only nearly stand in one line.
fn turn_rounded(a: Spot, b: Spot, c: Spot) -> f64 {
    (b.x - a.x) as f64 * (c.y - b.y) as f64 - (b.y - a.y) as f64 * (c.x - b.x) as f64
}

/// Whether the lines `a` to `b` and `c` to `d` cross between their ends.
pub fn cross(a: Spot, b: Spot, c: Spot, d: Spot) -> bool {
    let apart = |one: f64, other: f64| (one > 0.0 && other < 0.0) || (one < 0.0 && other > 0.0);
    apart(turn_rounded(a, c, d), turn_rounded(b, c, d))
        && apart(turn_rounded(c, a, b), turn_rounded(d, a, b))
}

/// Where the line through `c` and `d` meets the one from `a` to `b`, held to the ends of that one; `None` where the
/// two run side by side.
pub fn crossing(a: Spot, b: Spot, c: Spot, d: Spot) -> Option<Spot> {
    let (dx1, dy1) = ((b.x - a.x) as f64, (b.y - a.y) as f64);
    let (dx2, dy2) = ((d.x - c.x) as f64, (d.y - c.y) as f64);
    let slant = dy1 * dx2 - dy2 * dx1;
    if slant == 0.0 {
        return None;
    }
    let along = ((a.x - c.x) as f64 * dy2 - (a.y - c.y) as f64 * dx2) / slant;
    Some(if along <= 0.0 {
        a
    } else if along >= 1.0 {
        b
    } else {
        // Cut off, not rounded.
        Spot {
            x: (a.x as f64 + along * dx1) as i64,
            y: (a.y as f64 + along * dy1) as i64,
        }
    })
}

/// The place of the line from `a` to `b` nearest to `spot`.
pub fn closest_on(spot: Spot, a: Spot, b: Spot) -> Spot {
    if a == b {
        return a;
    }
    let (dx, dy) = ((b.x - a.x) as f64, (b.y - a.y) as f64);
    let along = ((spot.x - a.x) as f64 * dx + (spot.y - a.y) as f64 * dy) / (dx * dx + dy * dy);
    let along = along.clamp(0.0, 1.0);
    Spot {
        x: a.x + (along * dx).round_ties_even() as i64,
        y: a.y + (along * dy).round_ties_even() as i64,
    }
}

/// How far `spot` lies from the line through `a` and `b`, squared.
pub fn off_the_line_squared(spot: Spot, a: Spot, b: Spot) -> f64 {
    let (x, y) = ((spot.x - a.x) as f64, (spot.y - a.y) as f64);
    let (dx, dy) = ((b.x - a.x) as f64, (b.y - a.y) as f64);
    if dx == 0.0 && dy == 0.0 {
        return 0.0;
    }
    let beside = x * dy - dx * y;
    beside * beside / (dx * dx + dy * dy)
}

/// Twice the ground of a triangle, over 0 for one way round and under it for the other.
pub fn twice_the_triangle(a: Spot, b: Spot, c: Spot) -> f64 {
    let part = |p: Spot, q: Spot| (p.y + q.y) as f64 * (p.x - q.x) as f64;
    part(c, a) + part(a, b) + part(b, c)
}
