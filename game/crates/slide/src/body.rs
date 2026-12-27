//! A solid thing as the engine's solver asks it, and a circle against it.
//!
//! The solver looks for a line between the two (a separating axis): where one of a few directions shows a gap, they do not
//! touch; where none does, the direction of the least overlap says which way out is and how deep they are in each other.
//! From Godot's `godot_collision_solver_2d_sat.cpp` and `godot_shape_2d.h` (MIT, `LICENSE-godot.txt`).
//!
//! **Every sum here is written in the engine's order, and each step of it is rounded to 32 bits**, since a last digit
//! decides whether a way counts as straight into a wall, and with it whether she stands or goes on. So a point of a body is
//! turned first and moved then, a direction is made one long again before a round shape is asked how far it reaches, and
//! the margin is added after the radius.

use base::Vec2;
use ports::{Solid, SolidOf, SolidShape};

/// The engine's own smallest difference (`CMP_EPSILON`), a number of 64 bits there too.
pub const EPSILON: f64 = 0.00001;

/// From this cosine on a direction counts as straight out of a side, and the whole side touches rather than a corner.
const A_WHOLE_SIDE: f64 = 0.99998;

/// One solid thing, laid out for the solver. Borrowed for one slide.
#[derive(Clone, Copy, Debug)]
pub struct Body<'a> {
    at: Vec2,
    of: SolidOf,
    /// How far any of it is from `at`.
    reach: f32,
    /// Where the engine's own two ways of the shape point, its `x` and its `y`. The long side runs along `x`, but for a
    /// pole, which stands along `y`.
    x: Vec2,
    y: Vec2,
    form: Form<'a>,
}

#[derive(Clone, Copy, Debug)]
enum Form<'a> {
    Rectangle(Vec2),
    Disc(f64),
    /// Half the length between its two round ends, and the radius.
    Pole(f64, f64),
    Outline(&'a [Vec2]),
}

/// How a circle stands to a body it touches.
#[derive(Clone, Copy, Debug)]
pub struct Contact {
    /// The point of the circle deepest in the body, and the point of the body's edge it is to come out at.
    pub inside: Vec2,
    pub edge: Vec2,
}

impl<'a> Body<'a> {
    pub fn of(solid: &'a Solid) -> Self {
        let (form, reach) = match &solid.shape {
            SolidShape::Rectangle(half) => (Form::Rectangle(*half), half.length()),
            SolidShape::Disc(radius) => round(0.0, *radius),
            SolidShape::Capsule(half, radius) => round(*half, *radius),
            SolidShape::Outline(corners) => (
                Form::Outline(corners),
                corners.iter().fold(0.0, |far, at| at.length().max(far)),
            ),
            SolidShape::Ground(shape) if shape.is_rect() => {
                let half = shape.rect_half_extents();
                (Form::Rectangle(half), half.length())
            }
            SolidShape::Ground(shape) => round(shape.spine_half_length(), shape.rounding_radius()),
        };
        let (x, y) = match form {
            Form::Pole(..) => (solid.axis.orthogonal(), solid.axis),
            Form::Rectangle(_) | Form::Disc(_) | Form::Outline(_) => {
                (solid.axis, Vec2::new(-solid.axis.y(), solid.axis.x()))
            }
        };
        Self {
            at: solid.at,
            of: solid.of,
            reach: reach as f32,
            x,
            y,
            form,
        }
    }

    pub fn whose(&self) -> SolidOf {
        self.of
    }

    /// Whether any of it is within `far` of `place`, or may be.
    pub fn is_within(&self, place: Vec2, far: f64) -> bool {
        self.at.distance_to(place) <= far + f64::from(self.reach)
    }

    /// Whether the circle of `radius` round `at` touches it, or would on some place of the way `by`. `first` is a direction
    /// asked before all others.
    pub fn is_touched(&self, at: Vec2, radius: f64, by: Vec2, first: Option<Vec2>) -> bool {
        self.solve(at, radius, 0.0, by, first).is_some()
    }

    /// How the circle of `radius` round `at`, `margin` px wider, stands in it, `None` where it does not.
    pub fn contact(&self, at: Vec2, radius: f64, margin: f32) -> Option<Contact> {
        let out = self.solve(at, radius, margin, Vec2::ZERO, None)?;
        let into = -out;
        let inside = into.normalized() * radius + at + into * f64::from(margin);
        let edge = match self.farthest(out) {
            Farthest::Corner(corner) => corner,
            Farthest::Side(from, to) => nearest_on_the_line(inside, from, to),
        };
        Some(Contact { inside, edge })
    }

    /// The way out of the body for the circle by the least overlap, `None` where a direction shows a gap.
    fn solve(
        &self,
        at: Vec2,
        radius: f64,
        margin: f32,
        by: Vec2,
        first: Option<Vec2>,
    ) -> Option<Vec2> {
        let mut test = Test {
            body: self,
            at,
            radius,
            margin,
            by,
            least: 1e15,
            out: Vec2::ZERO,
        };
        if let Some(way) = first {
            test.axis(way)?;
        }
        let goes = by != Vec2::ZERO;
        if goes {
            let way = by.normalized();
            test.axis(way)?;
            test.axis(way.orthogonal())?;
        }
        match self.form {
            Form::Rectangle(half) => {
                test.axis(self.x.normalized())?;
                test.axis(self.y.normalized())?;
                test.axis(self.off_the_nearest_corner(half, at))?;
                if goes {
                    test.axis(self.off_the_nearest_corner(half, at + by))?;
                }
            }
            Form::Disc(_) => test.point(self.at)?,
            Form::Pole(half, _) => {
                test.axis(self.x.normalized())?;
                test.point(self.at + self.y * half)?;
                test.point(self.at - self.y * half)?;
            }
            Form::Outline(corners) => {
                for (here, next) in sides(corners) {
                    let (here, next) = (self.placed(here), self.placed(next));
                    test.point(here)?;
                    test.axis((next - here).normalized().orthogonal())?;
                }
            }
        }
        Some(test.out)
    }

    /// `local`, in the body's own two ways, as a place.
    fn placed(&self, local: Vec2) -> Vec2 {
        self.at + (self.x * local.x() + self.y * local.y())
    }

    /// `way` in the body's own two ways, one long.
    fn turned_in(&self, way: Vec2) -> Vec2 {
        Vec2::new(self.x.dot(way), self.y.dot(way)).normalized()
    }

    fn off_the_nearest_corner(&self, half: Vec2, at: Vec2) -> Vec2 {
        let off = at - self.at;
        let corner = Vec2::new(
            with_the_sign_of(half.x(), off.dot(self.x)),
            with_the_sign_of(half.y(), off.dot(self.y)),
        );
        (self.placed(corner) - at).normalized()
    }

    /// Between which two marks of `axis` it lies.
    fn range(&self, axis: Vec2) -> (f32, f32) {
        let mut range = (f32::INFINITY, f32::NEG_INFINITY);
        let mut take = |place: Vec2| {
            let mark = axis.dot(place) as f32;
            range = (range.0.min(mark), range.1.max(mark));
        };
        match self.form {
            Form::Rectangle(half) => {
                for (x, y) in [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)] {
                    take(self.placed(Vec2::new(half.x() * x, half.y() * y)));
                }
            }
            Form::Disc(radius) => {
                let (mark, far) = (axis.dot(self.at) as f32, (radius * axis.length()) as f32);
                range = (mark - far, mark + far);
            }
            Form::Pole(half, radius) => {
                let far = round_end(self.turned_in(axis), half, radius);
                take(self.placed(far));
                take(self.placed(-far));
            }
            Form::Outline(corners) => corners.iter().for_each(|at| take(self.placed(*at))),
        }
        range
    }

    /// What of it lies farthest along `way`.
    fn farthest(&self, way: Vec2) -> Farthest {
        let way = self.turned_in(way);
        let side = |from: Vec2, to: Vec2| Farthest::Side(self.placed(from), self.placed(to));
        match self.form {
            Form::Rectangle(half) => {
                let (x, y) = (
                    with_the_sign_of(half.x(), way.x()),
                    with_the_sign_of(half.y(), way.y()),
                );
                if way.x().abs() > A_WHOLE_SIDE {
                    side(Vec2::new(x, half.y()), Vec2::new(x, -half.y()))
                } else if way.y().abs() > A_WHOLE_SIDE {
                    side(Vec2::new(half.x(), y), Vec2::new(-half.x(), y))
                } else {
                    Farthest::Corner(self.placed(Vec2::new(x, y)))
                }
            }
            Form::Disc(radius) => Farthest::Corner(self.placed(way * radius)),
            Form::Pole(half, radius) if way.x().abs() > A_WHOLE_SIDE => {
                let x = with_the_sign_of(radius, way.x());
                side(Vec2::new(x, half), Vec2::new(x, -half))
            }
            Form::Pole(half, radius) => Farthest::Corner(self.placed(round_end(way, half, radius))),
            Form::Outline(corners) => {
                let (mut best, mut far) = (Vec2::ZERO, f64::NEG_INFINITY);
                for (here, next) in sides(corners) {
                    let reaches = way.dot(here);
                    if reaches > far {
                        (best, far) = (here, reaches);
                    }
                    if (next - here).orthogonal().normalized().dot(way) > A_WHOLE_SIDE {
                        return side(here, next);
                    }
                }
                Farthest::Corner(self.placed(best))
            }
        }
    }
}

/// A disc, or a pole with its two ends, and how far it reaches. The old game's shape held its whole height and its radius,
/// and the length between the ends is what the engine works out of the two.
fn round(half: f64, radius: f64) -> (Form<'static>, f64) {
    let reach = half + radius;
    if half <= 0.0 {
        // The engine keeps a disc's radius in 32 bits.
        return (Form::Disc(f64::from(radius as f32)), reach);
    }
    let height = f64::from((reach * 2.0) as f32);
    let between = (height * 0.5 - f64::from(radius as f32)) as f32;
    (Form::Pole(f64::from(between), radius), reach)
}

/// Where a pole reaches farthest along `way`, both in its own two ways.
fn round_end(way: Vec2, half: f64, radius: f64) -> Vec2 {
    let far = way * radius;
    let end = if far.y() > 0.0 { half } else { -half };
    Vec2::new(far.x(), far.y() + end)
}

/// The sides of an outline, each from its corner to the next.
fn sides(corners: &[Vec2]) -> impl Iterator<Item = (Vec2, Vec2)> {
    let next = corners.iter().cycle().skip(1);
    corners.iter().copied().zip(next.copied())
}

enum Farthest {
    Corner(Vec2),
    Side(Vec2, Vec2),
}

/// One look for a gap between a circle on its way and a body.
struct Test<'a> {
    body: &'a Body<'a>,
    at: Vec2,
    radius: f64,
    margin: f32,
    by: Vec2,
    least: f32,
    out: Vec2,
}

impl Test<'_> {
    /// `None` where the two lie apart along `axis`; else the least overlap so far is kept.
    fn axis(&mut self, axis: Vec2) -> Option<()> {
        let axis = if axis.is_zero_approx() {
            Vec2::new(0.0, 1.0)
        } else {
            axis
        };
        let (from, to) = (axis.dot(self.at) as f32, axis.dot(self.at + self.by) as f32);
        let radius = (self.radius * axis.length()) as f32;
        let (low, high) = (
            from.min(to) - radius - self.margin,
            from.max(to) + radius + self.margin,
        );
        let (body_low, body_high) = self.body.range(axis);
        let (half, middle) = ((high - low) * 0.5, (low + high) * 0.5);
        let (under, over) = (body_low - half - middle, body_high + half - middle);
        if under > 0.0 || over < 0.0 {
            return None;
        }
        // The way out for the circle: along the axis where the body's upper end is nearer, else against it.
        if over < -under {
            if over < self.least {
                (self.least, self.out) = (over, axis);
            }
        } else if -under < self.least {
            (self.least, self.out) = (-under, axis * -1.0);
        }
        Some(())
    }

    /// The direction from a point of the body to the circle, and to where its way ends.
    fn point(&mut self, point: Vec2) -> Option<()> {
        self.axis((self.at - point).normalized())?;
        if self.by != Vec2::ZERO {
            self.axis((self.at + self.by - point).normalized())?;
        }
        Some(())
    }
}

/// `size`, below zero where `of` is.
fn with_the_sign_of(size: f64, of: f64) -> f64 {
    if of < 0.0 { -size } else { size }
}

/// The place of the endless line through `from` and `to` nearest to `place`.
fn nearest_on_the_line(place: Vec2, from: Vec2, to: Vec2) -> Vec2 {
    let along = to - from;
    let squared = along.length_squared();
    if squared < 1e-20 {
        return from;
    }
    from + along * (along.dot(place - from) / squared)
}

#[cfg(test)]
mod tests;
