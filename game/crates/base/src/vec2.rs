//! A place, a way or a size of two 32-bit floats, and the same of two whole numbers, with Godot's arithmetic.
//!
//! Godot keeps a `Vector2` in 32 bits and every number of its own in 64, so each operation here says where it is
//! narrowed: the two parts are `f32`, every answer that is one number is `f64`, and a factor handed in as `f64` is
//! narrowed to `f32` before it is used. The old game's places come out to the bit only while that holds. A part
//! never works on `x` and `y` by itself where a method here does it.

use std::ops::{Add, AddAssign, Div, DivAssign, Mul, MulAssign, Neg, Sub, SubAssign};

/// A place on the ground in px, a way, a speed or a size: Godot's `Vector2`.
///
/// Two are equal by `==` when both parts are the same number, as in Godot; [`Vec2::is_equal_approx`] is the loose
/// one.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Vec2 {
    pub x: f32,
    pub y: f32,
}

impl Vec2 {
    pub const ZERO: Self = Self { x: 0.0, y: 0.0 };
    pub const ONE: Self = Self { x: 1.0, y: 1.0 };
    /// What stands for "no place" where the old code compares with it. A new head says `Option<Vec2>` instead.
    pub const INF: Self = Self {
        x: f32::INFINITY,
        y: f32::INFINITY,
    };
    pub const RIGHT: Self = Self { x: 1.0, y: 0.0 };
    pub const LEFT: Self = Self { x: -1.0, y: 0.0 };
    pub const UP: Self = Self { x: 0.0, y: -1.0 };
    pub const DOWN: Self = Self { x: 0.0, y: 1.0 };

    /// From two of the game's own numbers, each narrowed to 32 bits: Godot's `Vector2(x, y)`.
    pub const fn new(x: f64, y: f64) -> Self {
        Self {
            x: x as f32,
            y: y as f32,
        }
    }

    /// `x` as the 64-bit number the old code reads off a place.
    pub const fn x(self) -> f64 {
        self.x as f64
    }

    /// `y` as the 64-bit number the old code reads off a place.
    pub const fn y(self) -> f64 {
        self.y as f64
    }

    /// The way at `angle` radians, one long: `Vector2.from_angle()`, whose sine and cosine are the engine's own
    /// 32-bit ones ([`crate::angles::sin_32`]).
    pub fn from_angle(angle: f64) -> Self {
        todo!()
    }

    /// The square root of [`Vec2::length_squared`], taken in 32 bits.
    pub fn length(self) -> f64 {
        todo!()
    }

    /// `x * x + y * y`, in 32 bits.
    pub fn length_squared(self) -> f64 {
        todo!()
    }

    /// The same way, one long; [`Vec2::ZERO`] stays so. Each part is divided by the length, never multiplied by
    /// one over it. A way that is not finite gives [`Vec2::ZERO`].
    pub fn normalized(self) -> Self {
        todo!()
    }

    pub fn dot(self, other: Self) -> f64 {
        todo!()
    }

    pub fn cross(self, other: Self) -> f64 {
        todo!()
    }

    /// The angle to the right-hand way, clockwise on the screen: `atan2(y, x)` in 32 bits.
    pub fn angle(self) -> f64 {
        todo!()
    }

    /// From this way to `other`, signed.
    pub fn angle_to(self, other: Self) -> f64 {
        todo!()
    }

    /// Turned by `angle` radians about nothing. The angle is narrowed first.
    pub fn rotated(self, angle: f64) -> Self {
        todo!()
    }

    /// A quarter turn: `(y, -x)`.
    pub fn orthogonal(self) -> Self {
        Self {
            x: self.y,
            y: -self.x,
        }
    }

    pub fn distance_to(self, other: Self) -> f64 {
        todo!()
    }

    pub fn distance_squared_to(self, other: Self) -> f64 {
        todo!()
    }

    /// `(other - self).normalized()`.
    pub fn direction_to(self, other: Self) -> Self {
        todo!()
    }

    /// The same way, no longer than `longest`: where it is longer, `self / length * longest` in this order.
    pub fn limit_length(self, longest: f64) -> Self {
        todo!()
    }

    /// `share` of the way to `other`; the share is narrowed first and is not held between 0 and 1.
    pub fn lerp(self, other: Self, share: f64) -> Self {
        todo!()
    }

    /// `by` px nearer to `other`, and exactly there once it is that near (or within `0.00001`): `self + d / length * by`
    /// with `d` the way there.
    pub fn move_toward(self, other: Self, by: f64) -> Self {
        todo!()
    }

    /// This way as far as it runs along `other`: `other * (self.dot(other) / other.length_squared())`.
    pub fn project(self, other: Self) -> Self {
        todo!()
    }

    pub fn abs(self) -> Self {
        Self {
            x: self.x.abs(),
            y: self.y.abs(),
        }
    }

    /// Each part's sign, 0 for 0.
    pub fn sign(self) -> Self {
        todo!()
    }

    pub fn floor(self) -> Self {
        todo!()
    }

    pub fn ceil(self) -> Self {
        todo!()
    }

    /// Each part to the nearest whole number, a half away from zero.
    pub fn round(self) -> Self {
        todo!()
    }

    /// Each part to the nearest multiple of `step`'s: widened to 64 bits, snapped by `floats::snappedf` and narrowed again,
    /// since the engine snaps in 64 alone. In 32 bits the last digit comes out otherwise.
    pub fn snapped(self, step: Self) -> Self {
        todo!()
    }

    pub fn clamp(self, least: Self, most: Self) -> Self {
        todo!()
    }

    pub fn min(self, other: Self) -> Self {
        todo!()
    }

    pub fn max(self, other: Self) -> Self {
        todo!()
    }

    /// Both parts one number, or nearer than the **greater** of `CMP_EPSILON` and that share of the first's size, in 32 bits.
    pub fn is_equal_approx(self, other: Self) -> bool {
        todo!()
    }

    pub fn is_zero_approx(self) -> bool {
        todo!()
    }

    pub fn is_finite(self) -> bool {
        self.x.is_finite() && self.y.is_finite()
    }

    /// Both parts cut toward zero: `Vector2i(place)`.
    pub fn to_cell(self) -> Cell {
        todo!()
    }
}

impl Add for Vec2 {
    type Output = Self;
    fn add(self, other: Self) -> Self {
        Self {
            x: self.x + other.x,
            y: self.y + other.y,
        }
    }
}

impl Sub for Vec2 {
    type Output = Self;
    fn sub(self, other: Self) -> Self {
        Self {
            x: self.x - other.x,
            y: self.y - other.y,
        }
    }
}

impl Neg for Vec2 {
    type Output = Self;
    fn neg(self) -> Self {
        Self {
            x: -self.x,
            y: -self.y,
        }
    }
}

/// Part by part.
impl Mul for Vec2 {
    type Output = Self;
    fn mul(self, other: Self) -> Self {
        Self {
            x: self.x * other.x,
            y: self.y * other.y,
        }
    }
}

/// Part by part.
impl Div for Vec2 {
    type Output = Self;
    fn div(self, other: Self) -> Self {
        Self {
            x: self.x / other.x,
            y: self.y / other.y,
        }
    }
}

/// The factor is narrowed to 32 bits first.
impl Mul<f64> for Vec2 {
    type Output = Self;
    fn mul(self, by: f64) -> Self {
        let by = by as f32;
        Self {
            x: self.x * by,
            y: self.y * by,
        }
    }
}

impl Mul<Vec2> for f64 {
    type Output = Vec2;
    fn mul(self, way: Vec2) -> Vec2 {
        way * self
    }
}

/// The divisor is narrowed to 32 bits first.
impl Div<f64> for Vec2 {
    type Output = Self;
    fn div(self, by: f64) -> Self {
        let by = by as f32;
        Self {
            x: self.x / by,
            y: self.y / by,
        }
    }
}

impl AddAssign for Vec2 {
    fn add_assign(&mut self, other: Self) {
        *self = *self + other;
    }
}

impl SubAssign for Vec2 {
    fn sub_assign(&mut self, other: Self) {
        *self = *self - other;
    }
}

impl MulAssign<f64> for Vec2 {
    fn mul_assign(&mut self, by: f64) {
        *self = *self * by;
    }
}

impl DivAssign<f64> for Vec2 {
    fn div_assign(&mut self, by: f64) {
        *self = *self / by;
    }
}

/// A tile, a block, a junction or a step between them: Godot's `Vector2i`, two whole numbers of 32 bits.
///
/// The order is Godot's (`x` first, then `y`), so a sorted list of cells and a `BTreeMap` of them run as the old
/// game's do.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct Cell {
    pub x: i32,
    pub y: i32,
}

impl Cell {
    pub const ZERO: Self = Self { x: 0, y: 0 };
    pub const ONE: Self = Self { x: 1, y: 1 };
    pub const RIGHT: Self = Self { x: 1, y: 0 };
    pub const LEFT: Self = Self { x: -1, y: 0 };
    pub const UP: Self = Self { x: 0, y: -1 };
    pub const DOWN: Self = Self { x: 0, y: 1 };

    pub const fn new(x: i32, y: i32) -> Self {
        Self { x, y }
    }

    /// The same two numbers as a place: `Vector2(cell)`.
    pub const fn to_vec2(self) -> Vec2 {
        Vec2 {
            x: self.x as f32,
            y: self.y as f32,
        }
    }

    pub fn abs(self) -> Self {
        Self {
            x: self.x.abs(),
            y: self.y.abs(),
        }
    }

    /// Each part's sign, 0 for 0.
    pub fn sign(self) -> Self {
        Self {
            x: self.x.signum(),
            y: self.y.signum(),
        }
    }

    pub fn clamp(self, least: Self, most: Self) -> Self {
        todo!()
    }

    pub fn min(self, other: Self) -> Self {
        Self {
            x: self.x.min(other.x),
            y: self.y.min(other.y),
        }
    }

    pub fn max(self, other: Self) -> Self {
        Self {
            x: self.x.max(other.x),
            y: self.y.max(other.y),
        }
    }

    pub fn length_squared(self) -> i64 {
        todo!()
    }

    pub fn length(self) -> f64 {
        todo!()
    }
}

impl Add for Cell {
    type Output = Self;
    fn add(self, other: Self) -> Self {
        Self {
            x: self.x + other.x,
            y: self.y + other.y,
        }
    }
}

impl Sub for Cell {
    type Output = Self;
    fn sub(self, other: Self) -> Self {
        Self {
            x: self.x - other.x,
            y: self.y - other.y,
        }
    }
}

impl Neg for Cell {
    type Output = Self;
    fn neg(self) -> Self {
        Self {
            x: -self.x,
            y: -self.y,
        }
    }
}

/// Part by part.
impl Mul for Cell {
    type Output = Self;
    fn mul(self, other: Self) -> Self {
        Self {
            x: self.x * other.x,
            y: self.y * other.y,
        }
    }
}

impl Mul<i32> for Cell {
    type Output = Self;
    fn mul(self, by: i32) -> Self {
        Self {
            x: self.x * by,
            y: self.y * by,
        }
    }
}

/// Cut toward zero, as Godot divides whole numbers.
impl Div<i32> for Cell {
    type Output = Self;
    fn div(self, by: i32) -> Self {
        Self {
            x: self.x / by,
            y: self.y / by,
        }
    }
}

impl AddAssign for Cell {
    fn add_assign(&mut self, other: Self) {
        *self = *self + other;
    }
}

impl SubAssign for Cell {
    fn sub_assign(&mut self, other: Self) {
        *self = *self - other;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// 0.1 has no exact 32-bit form, so a sum kept in 64 bits would read otherwise.
    #[test]
    fn a_place_is_narrowed_at_every_step() {
        let place = Vec2::new(0.1, 0.0) * 3.0;
        assert_eq!(place.x(), f64::from(0.1_f32 * 3.0_f32));
        assert_ne!(place.x(), 0.1 * 3.0);
    }
}
