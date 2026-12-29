//! Godot's helpers for 64-bit floats, by the names the old scripts call them.
//!
//! Each does what the engine's function of the same name does, to the bit. **Rust's own functions are not always the
//! same**: `f64::max` and `f64::min` differ for a number that is none and may differ in the sign of a zero, and
//! `as i64` holds a number too large where the engine's cast does not promise anything. `f64::sqrt`, `abs`, `floor`
//! and `ceil` are exact in both and are used as they are.
//!
//! Follows the engine's `core/math/math_funcs.h`; its notice stands in the crate's `LICENSE-godot.txt`.

use crate::angles::TAU;

/// What two numbers may differ by, for each px of the first, and still count as equal: the engine's `CMP_EPSILON`.
pub const CMP_EPSILON: f64 = 0.00001;

/// `a` where `a > b`, else `b`: so `b` where either is no number.
pub fn maxf(a: f64, b: f64) -> f64 {
    if a > b { a } else { b }
}

/// `a` where `a < b`, else `b`.
pub fn minf(a: f64, b: f64) -> f64 {
    if a < b { a } else { b }
}

/// `least` where `value` is under it, `most` where it is over that, asked in this order.
pub fn clampf(value: f64, least: f64, most: f64) -> f64 {
    if value < least {
        least
    } else if value > most {
        most
    } else {
        value
    }
}

/// 1, -1, or 0 for zero and for no number. (`f64::signum` gives 1 for zero.)
pub fn signf(value: f64) -> f64 {
    if value > 0.0 {
        1.0
    } else if value < 0.0 {
        -1.0
    } else {
        0.0
    }
}

/// The nearest whole number, a half away from zero.
pub fn roundi(value: f64) -> i64 {
    to_whole(value.round())
}

/// The whole number at or under `value`.
pub fn floori(value: f64) -> i64 {
    to_whole(value.floor())
}

/// The whole number at or over `value`.
pub fn ceili(value: f64) -> i64 {
    to_whole(value.ceil())
}

/// `int()`: the number cut toward zero, and the least whole number there is for one no 64 bits hold, a number that is
/// none among them, as the old game's machine gives it. `as` gives the nearest end instead, and 0.
pub fn to_whole(value: f64) -> i64 {
    // From 2 to the 63rd below 0 up to, but not, 2 to the 63rd: what 64 bits hold.
    if (-9_223_372_036_854_775_808.0..9_223_372_036_854_775_808.0).contains(&value) {
        value as i64
    } else {
        i64::MIN
    }
}

/// What is left of `value` over `by`, with the sign of `value`: C's `fmod`, which Rust's `%` is.
pub fn fmod(value: f64, by: f64) -> f64 {
    value % by
}

/// What is left of `value` over `by`, with the sign of `by`.
pub fn fposmod(value: f64, by: f64) -> f64 {
    let left = value % by;
    let left = if (left < 0.0 && by > 0.0) || (left > 0.0 && by < 0.0) {
        left + by
    } else {
        left
    };
    // Never a negative zero.
    left + 0.0
}

/// `value` to the nearest multiple of `step`: `floor(value / step + 0.5) * step`, or itself where `step` is 0.
pub fn snappedf(value: f64, step: f64) -> f64 {
    if step == 0.0 {
        value
    } else {
        (value / step + 0.5).floor() * step
    }
}

/// `from + (to - from) * share`, the share not held between 0 and 1.
pub fn lerpf(from: f64, to: f64, share: f64) -> f64 {
    from + (to - from) * share
}

/// Which share of the way from `from` to `to` `value` is.
pub fn inverse_lerp(from: f64, to: f64, value: f64) -> f64 {
    (value - from) / (to - from)
}

/// `by` nearer to `to`, and exactly there once it is that near.
pub fn move_toward(from: f64, to: f64, by: f64) -> f64 {
    if (to - from).abs() <= by {
        to
    } else {
        from + signf(to - from) * by
    }
}

/// 0 to 1 as `value` goes from `from` to `to`, slow at both ends: `s * s * (3.0 - 2.0 * s)` of the share `s` held between 0
/// and 1. Where the two are approximately equal it is a step at them: 0 up to there and 1 past it (`value <= from`).
pub fn smoothstep(from: f64, to: f64, value: f64) -> f64 {
    if is_equal_approx(from, to) {
        return if from <= to {
            if value <= from { 0.0 } else { 1.0 }
        } else if value <= to {
            1.0
        } else {
            0.0
        };
    }
    let share = clampf((value - from) / (to - from), 0.0, 1.0);
    share * share * (3.0 - 2.0 * share)
}

/// `value` brought into `least..most` by whole turns of their distance: `value - range * floor((value - least) / range)`,
/// and `least` where that comes out approximately equal to `most`, or where their distance is under [`CMP_EPSILON`].
pub fn wrapf(value: f64, least: f64, most: f64) -> f64 {
    let range = most - least;
    if is_zero_approx(range) {
        return least;
    }
    let wrapped = value - (range * ((value - least) / range).floor());
    if is_equal_approx(wrapped, most) {
        least
    } else {
        wrapped
    }
}

/// The shortest turn from one angle to another, in radians, signed: `d = fmod(to - from, TAU)`, then
/// `fmod(2.0 * d, TAU) - d`. The order decides the last digit.
pub fn angle_difference(from: f64, to: f64) -> f64 {
    let difference = fmod(to - from, TAU);
    fmod(2.0 * difference, TAU) - difference
}

/// `degrees * (PI / 180.0)`, in this order of the operations.
pub fn deg_to_rad(degrees: f64) -> f64 {
    degrees * (std::f64::consts::PI / 180.0)
}

/// `radians * (180.0 / PI)`, in this order of the operations.
pub fn rad_to_deg(radians: f64) -> f64 {
    radians * (180.0 / std::f64::consts::PI)
}

/// Whether the two are one number, or nearer than the **greater** of [`CMP_EPSILON`] and that share of the first's size.
pub fn is_equal_approx(a: f64, b: f64) -> bool {
    if a == b {
        return true;
    }
    (a - b).abs() < maxf(CMP_EPSILON * a.abs(), CMP_EPSILON)
}

/// Whether `value` is nearer to zero than [`CMP_EPSILON`].
pub fn is_zero_approx(value: f64) -> bool {
    value.abs() < CMP_EPSILON
}

#[cfg(test)]
mod tests;
