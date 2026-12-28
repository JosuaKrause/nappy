//! A place, a way or a size of two 32-bit floats, and the same of two whole numbers, with Godot's arithmetic.
//!
//! Godot keeps a `Vector2` in 32 bits and every number of its own in 64, so each operation here says where it is
//! narrowed: the two parts are `f32`, every answer that is one number is `f64`, and a factor handed in as `f64` is
//! narrowed to `f32` before it is used. The old game's places come out to the bit only while that holds. A part
//! never works on `x` and `y` by itself where a method here does it.
//!
//! Follows the engine's `core/math/vector2.cpp`; its notice stands in the crate's `LICENSE-godot.txt`.

use crate::{angles, floats};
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
        let angle = angle as f32;
        Self {
            x: angles::cos_32(angle),
            y: angles::sin_32(angle),
        }
    }

    /// The square root of [`Vec2::length_squared`], taken in 32 bits.
    pub fn length(self) -> f64 {
        f64::from(self.length_32())
    }

    /// `x * x + y * y`, in 32 bits.
    pub fn length_squared(self) -> f64 {
        f64::from(self.x * self.x + self.y * self.y)
    }

    /// The same way, one long; [`Vec2::ZERO`] stays so. Each part is divided by the length, never multiplied by
    /// one over it. A way that is not finite gives [`Vec2::ZERO`].
    pub fn normalized(self) -> Self {
        if !self.is_finite() {
            return Self::ZERO;
        }
        let squared = self.x * self.x + self.y * self.y;
        if squared == 0.0 {
            return Self::ZERO;
        }
        let length = squared.sqrt();
        Self {
            x: self.x / length,
            y: self.y / length,
        }
    }

    pub fn dot(self, other: Self) -> f64 {
        f64::from(self.x * other.x + self.y * other.y)
    }

    pub fn cross(self, other: Self) -> f64 {
        f64::from(self.x * other.y - self.y * other.x)
    }

    /// The angle to the right-hand way, clockwise on the screen: `atan2(y, x)` in 32 bits.
    pub fn angle(self) -> f64 {
        f64::from(angles::atan2_32(self.y, self.x))
    }

    /// From this way to `other`, signed.
    pub fn angle_to(self, other: Self) -> f64 {
        f64::from(angles::atan2_32(
            self.cross(other) as f32,
            self.dot(other) as f32,
        ))
    }

    /// Turned by `angle` radians about nothing. The angle is narrowed first.
    pub fn rotated(self, angle: f64) -> Self {
        let angle = angle as f32;
        let (sine, cosine) = (angles::sin_32(angle), angles::cos_32(angle));
        Self {
            x: self.x * cosine - self.y * sine,
            y: self.x * sine + self.y * cosine,
        }
    }

    /// A quarter turn: `(y, -x)`.
    pub fn orthogonal(self) -> Self {
        Self {
            x: self.y,
            y: -self.x,
        }
    }

    pub fn distance_to(self, other: Self) -> f64 {
        (self - other).length()
    }

    pub fn distance_squared_to(self, other: Self) -> f64 {
        (self - other).length_squared()
    }

    /// `(other - self).normalized()`.
    pub fn direction_to(self, other: Self) -> Self {
        (other - self).normalized()
    }

    /// The same way, no longer than `longest`: where it is longer, `self / length * longest` in this order.
    pub fn limit_length(self, longest: f64) -> Self {
        let (length, longest) = (self.length_32(), longest as f32);
        if length > 0.0 && longest < length {
            Self {
                x: self.x / length * longest,
                y: self.y / length * longest,
            }
        } else {
            self
        }
    }

    /// `share` of the way to `other`; the share is narrowed first and is not held between 0 and 1.
    pub fn lerp(self, other: Self, share: f64) -> Self {
        let share = share as f32;
        Self {
            x: self.x + (other.x - self.x) * share,
            y: self.y + (other.y - self.y) * share,
        }
    }

    /// `by` px nearer to `other`, and exactly there once it is that near (or within `0.00001`): `self + d / length * by`
    /// with `d` the way there.
    pub fn move_toward(self, other: Self, by: f64) -> Self {
        let by = by as f32;
        let way = other - self;
        let length = way.length_32();
        if length <= by || length < CMP_EPSILON {
            return other;
        }
        Self {
            x: self.x + way.x / length * by,
            y: self.y + way.y / length * by,
        }
    }

    /// This way as far as it runs along `other`: `other * (self.dot(other) / other.length_squared())`.
    pub fn project(self, other: Self) -> Self {
        other * f64::from(self.dot(other) as f32 / other.length_squared() as f32)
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
            x: floats::signf(self.x()) as f32,
            y: floats::signf(self.y()) as f32,
        }
    }

    pub fn floor(self) -> Self {
        Self {
            x: self.x.floor(),
            y: self.y.floor(),
        }
    }

    pub fn ceil(self) -> Self {
        Self {
            x: self.x.ceil(),
            y: self.y.ceil(),
        }
    }

    /// Each part to the nearest whole number, a half away from zero.
    pub fn round(self) -> Self {
        Self {
            x: self.x.round(),
            y: self.y.round(),
        }
    }

    /// Each part to the nearest multiple of `step`'s: widened to 64 bits, snapped by `floats::snappedf` and narrowed again,
    /// since the engine snaps in 64 alone. In 32 bits the last digit comes out otherwise.
    pub fn snapped(self, step: Self) -> Self {
        Self::new(
            floats::snappedf(self.x(), step.x()),
            floats::snappedf(self.y(), step.y()),
        )
    }

    pub fn clamp(self, least: Self, most: Self) -> Self {
        Self::new(
            floats::clampf(self.x(), least.x(), most.x()),
            floats::clampf(self.y(), least.y(), most.y()),
        )
    }

    pub fn min(self, other: Self) -> Self {
        Self::new(
            floats::minf(self.x(), other.x()),
            floats::minf(self.y(), other.y()),
        )
    }

    pub fn max(self, other: Self) -> Self {
        Self::new(
            floats::maxf(self.x(), other.x()),
            floats::maxf(self.y(), other.y()),
        )
    }

    /// Both parts one number, or nearer than the **greater** of `CMP_EPSILON` and that share of the first's size, in 32 bits.
    pub fn is_equal_approx(self, other: Self) -> bool {
        nearly_equal(self.x, other.x) && nearly_equal(self.y, other.y)
    }

    pub fn is_zero_approx(self) -> bool {
        self.x.abs() < CMP_EPSILON && self.y.abs() < CMP_EPSILON
    }

    pub fn is_finite(self) -> bool {
        self.x.is_finite() && self.y.is_finite()
    }

    /// Both parts cut toward zero: `Vector2i(place)`.
    pub fn to_cell(self) -> Cell {
        Cell {
            x: self.x as i32,
            y: self.y as i32,
        }
    }
}

/// What two parts may differ by, in the 32 bits a place has.
const CMP_EPSILON: f32 = floats::CMP_EPSILON as f32;

impl Vec2 {
    fn length_32(self) -> f32 {
        (self.x * self.x + self.y * self.y).sqrt()
    }
}

/// [`floats::is_equal_approx`] in 32 bits.
pub(crate) fn nearly_equal(a: f32, b: f32) -> bool {
    if a == b {
        return true;
    }
    let share = CMP_EPSILON * a.abs();
    let near = if share < CMP_EPSILON {
        CMP_EPSILON
    } else {
        share
    };
    (a - b).abs() < near
}

/// `least` where `value` is under it, else `most` where it is over that: `i32::clamp` stops where the two are the wrong
/// way round.
fn whole_clamp(value: i32, least: i32, most: i32) -> i32 {
    if value < least {
        least
    } else if value > most {
        most
    } else {
        value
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
/// game's do. **Their sums, differences and products wrap**, as `Vector2i`'s do: a scene written by hand may put any
/// number into one.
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
        Self {
            x: whole_clamp(self.x, least.x, most.x),
            y: whole_clamp(self.y, least.y, most.y),
        }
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
        i64::from(self.x) * i64::from(self.x) + i64::from(self.y) * i64::from(self.y)
    }

    pub fn length(self) -> f64 {
        (self.length_squared() as f64).sqrt()
    }
}

impl Add for Cell {
    type Output = Self;
    fn add(self, other: Self) -> Self {
        Self {
            x: self.x.wrapping_add(other.x),
            y: self.y.wrapping_add(other.y),
        }
    }
}

impl Sub for Cell {
    type Output = Self;
    fn sub(self, other: Self) -> Self {
        Self {
            x: self.x.wrapping_sub(other.x),
            y: self.y.wrapping_sub(other.y),
        }
    }
}

impl Neg for Cell {
    type Output = Self;
    fn neg(self) -> Self {
        Self {
            x: self.x.wrapping_neg(),
            y: self.y.wrapping_neg(),
        }
    }
}

/// Part by part.
impl Mul for Cell {
    type Output = Self;
    fn mul(self, other: Self) -> Self {
        Self {
            x: self.x.wrapping_mul(other.x),
            y: self.y.wrapping_mul(other.y),
        }
    }
}

impl Mul<i32> for Cell {
    type Output = Self;
    fn mul(self, by: i32) -> Self {
        Self {
            x: self.x.wrapping_mul(by),
            y: self.y.wrapping_mul(by),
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
mod tests;
