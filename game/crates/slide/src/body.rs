//! A solid thing as the engine's solver asks it, and a circle against it.
//!
//! The solver looks for a line between the two (a separating axis): where one of a few directions shows a gap, they do not
//! touch; where none does, the direction of the least overlap says which way out is and how deep they are in each other.
//! From Godot's `godot_collision_solver_2d_sat.cpp` and `godot_shape_2d.h` (MIT, `LICENSE-godot.txt`).

use base::Vec2;
use ports::{Solid, SolidOf, SolidShape};

/// The engine's own smallest difference.
pub const EPSILON: f32 = 0.00001;

/// From this cosine on a direction counts as straight out of a side, and the whole side touches rather than a corner.
const A_WHOLE_SIDE: f64 = 0.99998;

/// One solid thing, laid out for the solver. Borrowed for one slide.
#[derive(Clone, Copy, Debug)]
pub struct Body<'a> {
    at: Vec2,
    of: SolidOf,
    /// How far any of it is from `at`.
    reach: f32,
    /// The way its long side runs, and the way across it.
    along: Vec2,
    across: Vec2,
    form: Form<'a>,
}

#[derive(Clone, Copy, Debug)]
enum Form<'a> {
    Rectangle(Vec2),
    /// Half the length between its two round ends, 0 for a disc, and the radius.
    Round(f64, f64),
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
            SolidShape::Disc(radius) => (Form::Round(0.0, *radius), *radius),
            SolidShape::Capsule(half, radius) => (Form::Round(*half, *radius), half + radius),
            SolidShape::Outline(corners) => (
                Form::Outline(corners),
                corners.iter().fold(0.0, |far, at| at.length().max(far)),
            ),
            SolidShape::Ground(shape) if shape.is_rect() => {
                let half = shape.rect_half_extents();
                (Form::Rectangle(half), half.length())
            }
            SolidShape::Ground(shape) => {
                let (half, radius) = (shape.spine_half_length(), shape.rounding_radius());
                (Form::Round(half, radius), half + radius)
            }
        };
        Self {
            at: solid.at,
            of: solid.of,
            reach: reach as f32,
            along: solid.axis,
            across: Vec2::new(-solid.axis.y(), solid.axis.x()),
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

    /// Whether the circle of `radius` round `at` touches it, or would on some place of the way `by`.
    pub fn is_touched(&self, at: Vec2, radius: f64, by: Vec2) -> bool {
        self.solve(at, radius, by).is_some()
    }

    /// How the circle of `radius` round `at`, `margin` px wider, stands in it, `None` where it does not.
    pub fn contact(&self, at: Vec2, radius: f64, margin: f32) -> Option<Contact> {
        let out = self.solve(at, radius + f64::from(margin), Vec2::ZERO)?;
        let inside = at - out * (radius + f64::from(margin));
        let edge = match self.farthest(out) {
            Farthest::Corner(corner) => corner,
            Farthest::Side(from, to) => nearest_on_the_line(inside, from, to),
        };
        Some(Contact { inside, edge })
    }

    /// The way out of the body for the circle by the least overlap, `None` where a direction shows a gap.
    fn solve(&self, at: Vec2, radius: f64, by: Vec2) -> Option<Vec2> {
        let mut test = Test {
            body: self,
            at,
            radius,
            by,
            least: 1e15,
            out: Vec2::ZERO,
        };
        let goes = by != Vec2::ZERO;
        if goes {
            let way = by.normalized();
            test.axis(way)?;
            test.axis(way.orthogonal())?;
        }
        match self.form {
            Form::Rectangle(half) => {
                test.axis(self.along)?;
                test.axis(self.across)?;
                test.axis(self.off_the_nearest_corner(half, at))?;
                if goes {
                    test.axis(self.off_the_nearest_corner(half, at + by))?;
                }
            }
            Form::Round(half, _) if half > 0.0 => {
                test.axis(self.across)?;
                test.point(self.at - self.along * half)?;
                test.point(self.at + self.along * half)?;
            }
            Form::Round(..) => test.point(self.at)?,
            Form::Outline(corners) => {
                for (index, corner) in corners.iter().enumerate() {
                    let here = self.placed(*corner);
                    test.point(here)?;
                    let next = self.placed(corners[(index + 1) % corners.len()]);
                    test.axis((next - here).normalized().orthogonal())?;
                }
            }
        }
        Some(test.out)
    }

    /// `local`, along and across the body, as a place.
    fn placed(&self, local: Vec2) -> Vec2 {
        self.at + self.along * local.x() + self.across * local.y()
    }

    fn off_the_nearest_corner(&self, half: Vec2, at: Vec2) -> Vec2 {
        let off = at - self.at;
        let corner = Vec2::new(
            with_the_sign_of(half.x(), off.dot(self.along)),
            with_the_sign_of(half.y(), off.dot(self.across)),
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
            Form::Round(half, radius) => {
                let end = with_the_sign_of(half, axis.dot(self.along));
                let far = axis.normalized() * radius + self.along * end;
                take(self.at + far);
                take(self.at - far);
            }
            Form::Outline(corners) => corners.iter().for_each(|at| take(self.placed(*at))),
        }
        range
    }

    /// What of it lies farthest along `way`.
    fn farthest(&self, way: Vec2) -> Farthest {
        match self.form {
            Form::Rectangle(half) => {
                let (along, across) = (way.dot(self.along), way.dot(self.across));
                let (x, y) = (
                    with_the_sign_of(half.x(), along),
                    with_the_sign_of(half.y(), across),
                );
                let side =
                    |from: Vec2, to: Vec2| Farthest::Side(self.placed(from), self.placed(to));
                if along.abs() > A_WHOLE_SIDE {
                    side(Vec2::new(x, half.y()), Vec2::new(x, -half.y()))
                } else if across.abs() > A_WHOLE_SIDE {
                    side(Vec2::new(half.x(), y), Vec2::new(-half.x(), y))
                } else {
                    Farthest::Corner(self.placed(Vec2::new(x, y)))
                }
            }
            Form::Round(half, radius) => {
                let across = way.dot(self.across);
                if half > 0.0 && across.abs() > A_WHOLE_SIDE {
                    let side = self.at + self.across * with_the_sign_of(radius, across);
                    Farthest::Side(side + self.along * half, side - self.along * half)
                } else {
                    let end = with_the_sign_of(half, way.dot(self.along));
                    Farthest::Corner(self.at + way * radius + self.along * end)
                }
            }
            Form::Outline(corners) => {
                let (mut best, mut far) = (self.at, f64::NEG_INFINITY);
                for corner in corners {
                    let here = self.placed(*corner);
                    let reaches = way.dot(here - self.at);
                    if reaches > far {
                        (best, far) = (here, reaches);
                    }
                }
                // Whichever way round the corners are listed, a side straight across the way is the one that touches.
                for (index, corner) in corners.iter().enumerate() {
                    let (here, next) = (
                        self.placed(*corner),
                        self.placed(corners[(index + 1) % corners.len()]),
                    );
                    let straight = (next - here).normalized().orthogonal().dot(way).abs();
                    if straight > A_WHOLE_SIDE && (here == best || next == best) {
                        return Farthest::Side(here, next);
                    }
                }
                Farthest::Corner(best)
            }
        }
    }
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
        let (low, high) = (from.min(to) - radius, from.max(to) + radius);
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
