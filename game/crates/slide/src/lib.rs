//! Her body along solids.
//!
//! [`BodySlide`] moves her circle and the stroller's as the old game's engine did: Godot 4.7's
//! `CharacterBody2D.move_and_slide()` in its floating mode for a step, `move_and_collide()` for a shove, over
//! `body_test_motion()`, cut down to two circles against the shapes of [`ports::SolidShape`]. The rules are the
//! engine's, taken from its source (MIT, `LICENSE-godot.txt` beside this crate), and so is its arithmetic, which is 32
//! bits wide throughout.
//!
//! What a step does, in this order: she is moved out of whatever she stands in, a part of the way each time; she goes as
//! far as nothing is in the way; what is left of the way is laid along what she met. Four times at most.

mod body;
mod motion;

use base::{Vec2, angles};
use body::Body;
use motion::{Motion, test_motion};
use ports::{Slid, Slide, SolidNearHer, SolidOf};

/// How often what is left of a way is laid along what was met (`CharacterBody2D.max_slides`).
const SLIDES: usize = 4;

/// What the engine adds to the least angle she goes along a wall at, so that a way of just that angle counts as straight
/// into it.
const ANGLE_SPARE: f64 = 0.01;

/// How far a push may stand off its own line before it is taken as pressed out of something (`move_and_collide()`).
const PRECISION: f32 = 0.001;

/// Her slide: it keeps nothing.
#[derive(Clone, Copy, Debug, Default)]
pub struct BodySlide;

impl Slide for BodySlide {
    fn slide(
        &self,
        from: Vec2,
        stroller: Option<Vec2>,
        by: Vec2,
        solid: &SolidNearHer,
        along_from: f64,
    ) -> Slid {
        let near = Near::of(from, by, solid);
        let straight_in = angles::cos_32((along_from + ANGLE_SPARE) as f32);
        let against = by.normalized() * -1.0;
        let mut slid = Slid {
            to: from,
            touched: Vec::new(),
        };
        let mut left = by;
        for turn in 0..SLIDES {
            let went = test_motion(slid.to, stroller, left, &near, true);
            slid.to += went.travel;
            let Some(hit) = &went.hit else { break };
            touch(&mut slid.touched, hit.of);
            if went.remainder.is_zero_approx() {
                break;
            }
            let along = lay_along(went.remainder, hit.normal);
            left = if along_from != 0.0 && hit.normal.dot(against) >= f64::from(straight_in) {
                Vec2::ZERO
            } else if turn == 0 {
                along.normalized() * (left.length() - went.travel.length())
            } else {
                along
            };
            // Never back the way she came: in a corner she stands.
            if left.dot(by) <= 0.0 || left.is_zero_approx() {
                break;
            }
        }
        slid
    }

    fn push(&self, from: Vec2, stroller: Option<Vec2>, by: Vec2, solid: &SolidNearHer) -> Slid {
        let went = test_motion(from, stroller, by, &Near::of(from, by, solid), false);
        Slid {
            to: from + on_its_line(&went, by),
            touched: went.hit.iter().map(|hit| hit.of).collect(),
        }
    }
}

/// `remainder` without its part into the wall.
fn lay_along(remainder: Vec2, normal: Vec2) -> Vec2 {
    remainder - normal * remainder.dot(normal)
}

fn touch(touched: &mut Vec<SolidOf>, of: SolidOf) {
    if !touched.contains(&of) {
        touched.push(of);
    }
}

/// What a push goes: its own line alone, where it was not deep in something, so that being moved out of a wall does not
/// carry her along it.
fn on_its_line(went: &Motion, by: Vec2) -> Vec2 {
    let long = by.length() as f32;
    let mut spare = PRECISION;
    if let Some(hit) = &went.hit {
        spare += long * (went.unsafe_share - went.safe_share);
        if hit.depth > motion::MARGIN + spare {
            return went.travel;
        }
    }
    let way = if f64::from(long) > body::EPSILON {
        by / f64::from(long)
    } else {
        Vec2::ZERO
    };
    let along = way * went.travel.dot(way);
    if ((went.travel - along).length() as f32) < motion::MARGIN + spare {
        along
    } else {
        went.travel
    }
}

/// The things she can touch in this step, of those she is handed.
struct Near<'a> {
    solid: &'a SolidNearHer,
    from: Vec2,
    reach: f64,
}

impl<'a> Near<'a> {
    /// Her circle and the stroller's before it, the way, and what pressing her out of things can add.
    fn of(from: Vec2, by: Vec2, solid: &'a SolidNearHer) -> Self {
        let body = base::tuning::PLAYER_BODY_RADIUS;
        let reach = body * 2.0 + base::her_numbers::PRAM_BODY_RADIUS + by.length() * 2.0 + body;
        Self { solid, from, reach }
    }

    fn bodies(&self) -> impl Iterator<Item = Body<'a>> {
        self.solid
            .iter()
            .map(Body::of)
            .filter(|body| body.is_within(self.from, self.reach))
    }
}

#[cfg(test)]
mod tests;
