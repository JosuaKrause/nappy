//! Numbers written as Godot writes them: names that are hashed into a seed, log lines and what is on the screen.

use crate::{Cell, CellRect, SideId, StreetId, Vec2};

/// `"%.1f" % value` for `decimals` 1: that many digits after the point, none and no point for 0.
///
/// The exact value is rounded once, as C's `printf` does and Rust's `{:.1}` too: 0.25 is `0.2`, 0.35 is `0.3` and 0.75
/// is `0.8`. A negative number keeps its sign when nothing else is left of it: -0.0 is `-0.0`. (`String::num()` and
/// `String::sprintf()` of the engine.)
pub fn fixed(value: f64, decimals: usize) -> String {
    todo!()
}

/// `str(value)`, and `"%s" % value`: `String::num_real(double)`.
///
/// Written with 14 digits after the point, one fewer for every digit before it past the first, then the zeros at the
/// end are taken off but for one behind the point. So it is **not** the shortest text that tells the number from its
/// neighbors, which Rust writes: `0.1 + 0.2` is `0.3`, and 2.0 is `2.0`.
pub fn float(value: f64) -> String {
    todo!()
}

/// `str(place)`: `(1.5, -2.0)`. Each part is a 32-bit number and is written as such, `String::num_real(float)`: with 6
/// digits after the point in place of 14, less the power of ten as in [`float`], so 123.456789 is `123.4568`.
///
/// People in the parks are drawn from a seed with this in it, so each digit counts.
pub fn vec2(place: Vec2) -> String {
    todo!()
}

/// `str(cell)`: `(3, -9)`.
pub fn cell(cell: Cell) -> String {
    format!("({}, {})", cell.x, cell.y)
}

/// `str(rect)` of a rectangle of tiles: `[P: (3, -9), S: (2, 4)]`.
pub fn cell_rect(cells: CellRect) -> String {
    format!("[P: {}, S: {}]", cell(cells.position), cell(cells.size))
}

/// `str(key)` of a street's old key, a `Vector3i`: `(3, 5, 1)`, the last number 1 for a street that runs up the screen
/// and 0 for one that runs across.
pub fn street(street: StreetId) -> String {
    format!(
        "({}, {}, {})",
        street.junction.x,
        street.junction.y,
        i32::from(street.runs_up)
    )
}

/// `str(key)` of a sidewalk's old key, a `Vector4i`: its street's three numbers and its lane against the curb.
pub fn side(side: SideId) -> String {
    let SideId { street, curb_lane } = side;
    format!(
        "({}, {}, {}, {})",
        street.junction.x,
        street.junction.y,
        i32::from(street.runs_up),
        curb_lane
    )
}
