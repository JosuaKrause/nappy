//! A disc on the ground.

use crate::Vec2;

/// A disc: its middle and its radius in px. The old code hands one round as `Vector3(x, y, radius)`, so the radius is
/// 32 bits wide as the middle is.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Disc {
    pub middle: Vec2,
    pub radius: f32,
}

impl Disc {
    pub const fn new(middle: Vec2, radius: f64) -> Self {
        Self {
            middle,
            radius: radius as f32,
        }
    }

    /// The radius as the 64-bit number the old code reads.
    pub const fn radius(self) -> f64 {
        self.radius as f64
    }
}
