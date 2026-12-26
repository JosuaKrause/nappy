//! A color of four 32-bit floats, as Godot's `Color`.
//!
//! Follows the engine's `core/math/color.h`; its notice stands in the crate's `LICENSE-godot.txt`.

/// Red, green, blue and how solid it is, each from 0 to 1. A tint may go over 1 (`palette::act_tint()`).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Color {
    pub r: f32,
    pub g: f32,
    pub b: f32,
    pub a: f32,
}

impl Color {
    pub const WHITE: Self = Self {
        r: 1.0,
        g: 1.0,
        b: 1.0,
        a: 1.0,
    };
    pub const BLACK: Self = Self {
        r: 0.0,
        g: 0.0,
        b: 0.0,
        a: 1.0,
    };
    pub const TRANSPARENT: Self = Self {
        r: 1.0,
        g: 1.0,
        b: 1.0,
        a: 0.0,
    };

    /// A solid color.
    pub const fn new(r: f64, g: f64, b: f64) -> Self {
        Self::with_alpha(r, g, b, 1.0)
    }

    pub const fn with_alpha(r: f64, g: f64, b: f64, a: f64) -> Self {
        Self {
            r: r as f32,
            g: g as f32,
            b: b as f32,
            a: a as f32,
        }
    }

    /// The solid color written `0xrrggbb`, each part divided by 255 in 32 bits: `Color("rrggbb")`.
    pub const fn hex(rgb: u32) -> Self {
        Self {
            r: ((rgb >> 16) & 0xff) as f32 / 255.0,
            g: ((rgb >> 8) & 0xff) as f32 / 255.0,
            b: (rgb & 0xff) as f32 / 255.0,
            a: 1.0,
        }
    }

    /// `share` of the way to `other`, the share narrowed first.
    pub fn lerp(self, other: Self, share: f64) -> Self {
        let share = share as f32;
        let part = |from: f32, to: f32| from + (to - from) * share;
        Self {
            r: part(self.r, other.r),
            g: part(self.g, other.g),
            b: part(self.b, other.b),
            a: part(self.a, other.a),
        }
    }

    /// Each part but the last taken down by `share` of itself.
    pub fn darkened(self, share: f64) -> Self {
        let left = 1.0 - share as f32;
        Self {
            r: self.r * left,
            g: self.g * left,
            b: self.b * left,
            a: self.a,
        }
    }

    /// The same color, `a` solid.
    pub fn faded_to(self, a: f64) -> Self {
        Self {
            a: a as f32,
            ..self
        }
    }
}

/// Part by part, the last too: a tint laid on a color.
impl std::ops::Mul for Color {
    type Output = Self;
    fn mul(self, other: Self) -> Self {
        Self {
            r: self.r * other.r,
            g: self.g * other.g,
            b: self.b * other.b,
            a: self.a * other.a,
        }
    }
}

#[cfg(test)]
mod tests;
