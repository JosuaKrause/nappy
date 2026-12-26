//! Numbers written as Godot writes them: names that are hashed into a seed, log lines and what is on the screen.

use crate::{Cell, Vec2};

/// `"%.1f" % value` for `decimals` 1: that many digits after the point, none and no point for 0.
///
/// Rounded as the engine rounds, which is not Rust's `{:.1}` at a half: `String.num()` rounds the value first and
/// then cuts.
pub fn fixed(value: f64, decimals: usize) -> String {
    todo!()
}

/// `str(value)`, and `"%s" % value`: as many digits as tell it from its neighbors, `.0` behind a whole one.
pub fn float(value: f64) -> String {
    todo!()
}

/// `str(place)`: `(1.5, -2.0)`.
pub fn vec2(place: Vec2) -> String {
    todo!()
}

/// `str(cell)`: `(3, -9)`.
pub fn cell(cell: Cell) -> String {
    format!("({}, {})", cell.x, cell.y)
}
