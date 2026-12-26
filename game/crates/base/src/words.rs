//! Numbers written as Godot writes them: names that are hashed into a seed, log lines and what is on the screen.
//!
//! Follows the engine's `core/string/ustring.cpp`; its notice stands in the crate's `LICENSE-godot.txt`.

use crate::{Cell, CellRect, SideId, StreetId, Vec2};
use crate::{angles, json};

/// `"%.1f" % value` for `decimals` 1: that many digits after the point, none and no point for 0.
///
/// The exact value is rounded once, as C's `printf` does and Rust's `{:.1}` too: 0.25 is `0.2`, 0.35 is `0.3` and 0.75
/// is `0.8`. A negative number keeps its sign when nothing else is left of it: -0.0 is `-0.0`. (`String::num()` and
/// `String::sprintf()` of the engine.)
pub fn fixed(value: f64, decimals: usize) -> String {
    let sign = if value.is_sign_negative() { "-" } else { "" };
    let size = value.abs();
    if size.is_nan() {
        format!("{sign}nan")
    } else {
        format!("{sign}{size:.decimals$}")
    }
}

/// `str(value)`, and `"%s" % value`: `String::num_real(double)`.
///
/// Written with 14 digits after the point, one fewer for every digit before it past the first, then the zeros at the
/// end are taken off but for one behind the point. So it is **not** the shortest text that tells the number from its
/// neighbors, which Rust writes: `0.1 + 0.2` is `0.3`, and 2.0 is `2.0`.
pub fn float(value: f64) -> String {
    if let Some(whole) = whole_number(value) {
        return format!("{whole}.0");
    }
    let mut decimals = 14;
    if value.abs() > 10.0 {
        decimals -= angles::log10(value.abs()).floor() as i32;
    }
    digits(value, decimals)
}

/// `str(place)`: `(1.5, -2.0)`. Each part is a 32-bit number and is written as such, `String::num_real(float)`: with 6
/// digits after the point in place of 14, less the power of ten as in [`float`], so 123.456789 is `123.4568`.
///
/// People in the parks are drawn from a seed with this in it, so each digit counts.
pub fn vec2(place: Vec2) -> String {
    format!("({}, {})", float_32(place.x), float_32(place.y))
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

/// [`float`] of a 32-bit number, which begins with 6 digits after the point: `String::num_real(float)`.
fn float_32(value: f32) -> String {
    if let Some(whole) = whole_number(f64::from(value)) {
        return format!("{whole}.0");
    }
    let mut decimals = 6;
    if value.abs() > 10.0 {
        decimals -= angles::log10_32(value.abs()).floor() as i32;
    }
    digits(f64::from(value), decimals)
}

/// The whole number `value` is, where it is one that 64 bits hold.
fn whole_number(value: f64) -> Option<i64> {
    let whole = value as i64;
    (value.abs() < 9_223_372_036_854_775_808.0 && whole as f64 == value).then_some(whole)
}

/// `String::num(value, decimals)`: that many digits after the point, 32 at the most, less the zeros at the end but for
/// one behind the point. Under 0 the engine counts anew from 14, and writes 6 where that is under 0 too.
pub(crate) fn digits(value: f64, decimals: i32) -> String {
    if value.is_nan() {
        return "nan".into();
    }
    if value.is_infinite() {
        return if value > 0.0 { "inf" } else { "-inf" }.into();
    }
    let mut decimals = decimals;
    if decimals < 0 {
        decimals = 14;
        if value.abs() > 10.0 {
            decimals -= angles::log10(value.abs()).floor() as i32;
        }
    }
    let decimals = usize::try_from(decimals).unwrap_or(6).min(32);
    let mut text = format!("{value:.decimals$}");
    if text.contains('.') {
        text.truncate(text.trim_end_matches('0').len());
        if text.ends_with('.') {
            text.push('0');
        }
    }
    text
}

/// The whole number `text` is, or `None` where it is anything else: `is_valid_int()`, then `int()`.
pub(crate) fn whole_in(text: &str) -> Option<i64> {
    let digits = text.strip_prefix(['+', '-']).unwrap_or(text);
    let is_whole = !digits.is_empty() && digits.bytes().all(|digit| digit.is_ascii_digit());
    let most = if text.starts_with('-') {
        i64::MIN
    } else {
        i64::MAX
    };
    is_whole.then(|| text.parse().unwrap_or(most))
}

/// The number `text` is, or `None` where it is none: `is_valid_float()`, then `float()`.
pub(crate) fn float_in(text: &str) -> Option<f64> {
    let digits = text.strip_prefix(['+', '-']).unwrap_or(text);
    let (front, exponent) = digits.split_once(['e', 'E']).unwrap_or((digits, ""));
    let exponent = exponent.strip_prefix(['+', '-']).unwrap_or(exponent);
    let only_digits = |part: &str| part.bytes().all(|digit| digit.is_ascii_digit());
    let is_number = front.bytes().any(|digit| digit.is_ascii_digit())
        && only_digits(&front.replacen('.', "", 1))
        && only_digits(exponent);
    is_number.then(|| json::float_in(text))
}

#[cfg(test)]
mod tests;
