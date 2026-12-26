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
    source::sin(angle)
}

pub fn cos(angle: f64) -> f64 {
    source::cos(angle)
}

pub fn tan(angle: f64) -> f64 {
    source::tan(angle)
}

pub fn atan(slope: f64) -> f64 {
    source::atan(slope)
}

/// The angle of the way `(x, y)`: the first number handed in is `y`.
pub fn atan2(y: f64, x: f64) -> f64 {
    source::atan2(y, x)
}

pub fn exp(value: f64) -> f64 {
    source::exp(value)
}

/// The natural logarithm: GDScript's `log()`.
pub fn ln(value: f64) -> f64 {
    source::ln(value)
}

pub fn pow(base: f64, exponent: f64) -> f64 {
    source::pow(base, exponent)
}

pub fn sin_32(angle: f32) -> f32 {
    source::sin_32(angle)
}

pub fn cos_32(angle: f32) -> f32 {
    source::cos_32(angle)
}

/// The angle of the way `(x, y)`: the first number handed in is `y`.
pub fn atan2_32(y: f32, x: f32) -> f32 {
    source::atan2_32(y, x)
}

/// The logarithm to the base of 10. No script calls it; the engine counts by it how many digits a number is written with.
pub(crate) fn log10(value: f64) -> f64 {
    source::log10(value)
}

pub(crate) fn log10_32(value: f32) -> f32 {
    source::log10_32(value)
}

#[cfg(all(feature = "old-game-angles", target_family = "wasm"))]
compile_error!(
    "the page has its own angles: old-game-angles is for a run held to a recording, on Linux"
);

/// What the page and the tests ask: the same code on every device.
#[cfg(not(feature = "old-game-angles"))]
mod source {
    pub use libm::{
        atan, atan2, atan2f as atan2_32, cos, cosf as cos_32, exp, log as ln, log10,
        log10f as log10_32, pow, sin, sinf as sin_32, tan,
    };
}

/// What the old game asked: this Linux's own library.
///
/// Each number goes through [`black_box`], since the compiler otherwise works a call with a known number out by
/// itself, or puts a square root in the place of a power of a half, and the library is not asked at all.
#[cfg(feature = "old-game-angles")]
mod source {
    use std::hint::black_box;

    pub fn sin(angle: f64) -> f64 {
        black_box(angle).sin()
    }

    pub fn cos(angle: f64) -> f64 {
        black_box(angle).cos()
    }

    pub fn tan(angle: f64) -> f64 {
        black_box(angle).tan()
    }

    pub fn atan(slope: f64) -> f64 {
        black_box(slope).atan()
    }

    pub fn atan2(y: f64, x: f64) -> f64 {
        black_box(y).atan2(black_box(x))
    }

    pub fn exp(value: f64) -> f64 {
        black_box(value).exp()
    }

    pub fn ln(value: f64) -> f64 {
        black_box(value).ln()
    }

    pub fn log10(value: f64) -> f64 {
        black_box(value).log10()
    }

    pub fn log10_32(value: f32) -> f32 {
        black_box(value).log10()
    }

    pub fn pow(base: f64, exponent: f64) -> f64 {
        black_box(base).powf(black_box(exponent))
    }

    pub fn sin_32(angle: f32) -> f32 {
        black_box(angle).sin()
    }

    pub fn cos_32(angle: f32) -> f32 {
        black_box(angle).cos()
    }

    pub fn atan2_32(y: f32, x: f32) -> f32 {
        black_box(y).atan2(black_box(x))
    }
}
