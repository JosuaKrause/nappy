//! Whole numbers where the old code counts past what one holds, or divides one below zero.
//!
//! GDScript's `int` is 64 bits wide and wraps in silence. Here a sum or a product that does not fit stops a test, so
//! the few places that mean to wrap say so with one of these. `+`, `-`, `*`, `/` and `%` are the same in both
//! languages otherwise: `/` cuts toward zero and `%` has the sign of what is divided.
//!
//! Follows the engine's `core/math/math_funcs.h`; its notice stands in the crate's `LICENSE-godot.txt`.

/// `a + b`, wrapped to 64 bits.
pub const fn wrapping_add(a: i64, b: i64) -> i64 {
    a.wrapping_add(b)
}

/// `a * b`, wrapped to 64 bits.
pub const fn wrapping_mul(a: i64, b: i64) -> i64 {
    a.wrapping_mul(b)
}

/// `value << by`, what goes over the top lost.
pub const fn shift_left(value: i64, by: u32) -> i64 {
    value.wrapping_shl(by)
}

/// What is left of `value` over `by`, never below zero for a `by` over zero: Godot's `posmod`.
pub fn posmod(value: i64, by: i64) -> i64 {
    if by == 0 {
        // The engine reports it and goes on with nothing.
        return 0;
    }
    let left = value % by;
    if (left < 0 && by > 0) || (left > 0 && by < 0) {
        left + by
    } else {
        left
    }
}

/// `value` brought into `least..most` by whole turns of their distance: Godot's `wrapi`.
pub fn wrapi(value: i64, least: i64, most: i64) -> i64 {
    let range = most - least;
    if range == 0 {
        return least;
    }
    least + ((value - least) % range + range) % range
}

#[cfg(test)]
mod tests;
