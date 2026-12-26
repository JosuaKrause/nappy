//! Sine, cosine, the angle of a way, and the powers: every function whose last digit the machine decides.
//!
//! **One module with two sources.** As built, each asks `libm`, the same code on every device, so that a seed gives
//! the same day on every phone. Built with the feature `old-game-angles`, each asks this Linux's own library through
//! `f64::sin` and its siblings, which the old game used: the runs that prove the new game against the old are made so
//! and only here, never on the page. The second source goes when the new game takes the old one's place.
//!
//! No other module of the game calls `f64::sin`, `cos`, `tan`, `atan`, `atan2`, `exp`, `ln`, `powf` or their 32-bit
//! siblings, whose answers differ from one machine to the next. `sqrt` is exact everywhere and is not here.
//!
//! The functions ending in `_32` are the engine's own inside `Vector2` (`rotated()`, `angle()`, `from_angle()`),
//! which take and give 32 bits; the others are what a script calls by itself, in 64.

/// Half a turn.
pub const PI: f64 = std::f64::consts::PI;
/// A whole turn.
pub const TAU: f64 = std::f64::consts::TAU;

pub fn sin(angle: f64) -> f64 {
    todo!()
}

pub fn cos(angle: f64) -> f64 {
    todo!()
}

pub fn tan(angle: f64) -> f64 {
    todo!()
}

pub fn atan(slope: f64) -> f64 {
    todo!()
}

/// The angle of the way `(x, y)`: the first number handed in is `y`.
pub fn atan2(y: f64, x: f64) -> f64 {
    todo!()
}

pub fn exp(value: f64) -> f64 {
    todo!()
}

/// The natural logarithm: GDScript's `log()`.
pub fn ln(value: f64) -> f64 {
    todo!()
}

pub fn pow(base: f64, exponent: f64) -> f64 {
    todo!()
}

pub fn sin_32(angle: f32) -> f32 {
    todo!()
}

pub fn cos_32(angle: f32) -> f32 {
    todo!()
}

/// The angle of the way `(x, y)`: the first number handed in is `y`.
pub fn atan2_32(y: f32, x: f32) -> f32 {
    todo!()
}
