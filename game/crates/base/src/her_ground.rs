//! Replaces `src/her_ground.gd`.

use crate::floats::{clampf, maxf, minf};
use crate::{Disc, Vec2, angles, tuning};

/// How fast she turns with her stroller, in radians a second.
pub const TURNS_AT: f64 = 12.0;

/// How often `seconds_to_reach()` halves the time it looks in, which is no longer than she takes for her
/// stroller's length: to about two thousandths of a second.
pub const HALVINGS: i64 = 6;

/// **The ground she stands on**: her body's circle and, with a stroller, the stroller's in front of it. What a
/// vehicle's ground is measured against (`VehicleTouch`, `VehicleThere`), so that whoever asks counts the same
/// of her.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HerGround {
    at: Vec2,
    pram_at: Vec2,
    pram_radius: f64,
    /// Worked out as it is made, since a question asks for them at every place it looks at: whether she has a
    /// stroller, how far its middle is from hers, which way she faces with it, and how far she reaches
    /// (`reach()`).
    has_pram: bool,
    /// Starts as `0.0`.
    pram_off: f64,
    /// Starts as `Vec2::ZERO`.
    faces: Vec2,
    /// Starts as `tuning::PLAYER_BODY_RADIUS`.
    reach: f64,
}

impl HerGround {
    /// Her ground with no stroller: one circle, as before the escape has given it back.
    pub fn new(at: Vec2) -> Self {
        Self::with_stroller(at, Vec2::INF, 0.0)
    }

    /// Her ground at `at` with the stroller's circle of `pram_radius` px round `pram_at`.
    pub fn with_stroller(at: Vec2, pram_at: Vec2, pram_radius: f64) -> Self {
        let has_pram = pram_at != Vec2::INF;
        let mut made = Self {
            at,
            pram_at,
            pram_radius,
            has_pram,
            pram_off: 0.0,
            faces: Vec2::ZERO,
            reach: tuning::PLAYER_BODY_RADIUS,
        };
        if has_pram {
            made.pram_off = at.distance_to(pram_at);
            made.faces = at.direction_to(pram_at);
            made.reach = maxf(tuning::PLAYER_BODY_RADIUS, made.pram_off + pram_radius);
        }
        made
    }

    /// The circles of it, for who goes through them as a list, each its middle and its radius as `Vector3(x, y,
    /// radius)`.
    pub fn circles(&self) -> Vec<Disc> {
        let mut found = vec![Disc::new(self.at, tuning::PLAYER_BODY_RADIUS)];
        if self.has_pram {
            found.push(Disc::new(self.pram_at, self.pram_radius));
        }
        found
    }

    /// Where her own middle is.
    pub fn middle(&self) -> Vec2 {
        self.at
    }

    /// Whether her stroller stands in front of her.
    pub fn has_stroller(&self) -> bool {
        self.has_pram
    }

    /// Where its middle is, `Vec2::INF` for none.
    pub fn stroller(&self) -> Vec2 {
        self.pram_at
    }

    pub fn stroller_radius(&self) -> f64 {
        self.pram_radius
    }

    /// How far from her middle her ground reaches in the direction she faces, her stroller's front: as far as
    /// any part of it can be turned.
    pub fn reach(&self) -> f64 {
        self.reach
    }

    /// Whether some of her ground is within `px` px of `of`, and `beyond` more.
    pub fn is_within(&self, px: f64, of: Vec2, beyond: f64) -> bool {
        of.distance_to(self.at) <= px + tuning::PLAYER_BODY_RADIUS + beyond
            || self.has_pram && of.distance_to(self.pram_at) <= px + self.pram_radius + beyond
    }

    /// All the ground she can cover where she stands, however she turns her stroller.
    pub fn turned_every_way(&self) -> Self {
        Self::with_stroller(self.at, self.at, self.reach)
    }

    /// The same ground with her at `at`, facing as she does.
    pub fn moved_to(&self, at: Vec2) -> Self {
        let pram_at = if self.has_pram {
            self.pram_at + (at - self.at)
        } else {
            Vec2::INF
        };
        Self::with_stroller(at, pram_at, self.pram_radius)
    }

    /// **The least seconds before any of her ground is `way` px from where her middle is now, toward
    /// `toward`**, whatever she does: she starts from the `going` she has, speeds up to a run
    /// (`tuning::RUN_SPEED`) as quickly as she turns that way from it (`tuning::quickness()`, which is most as
    /// she begins to turn, so a step aside is counted no slower than it is) and turns her stroller there as she
    /// goes (`TURNS_AT`). Nothing where some of it is that far already. So somebody who faces the way her
    /// stroller would touch in is there sooner than somebody who stands along it.
    ///
    /// Where a caller has none of its own: `going` is `Vec2::ZERO`.
    pub fn seconds_to_reach(&self, way: f64, toward: Vec2, going: Vec2) -> f64 {
        let faces = if self.has_pram { self.faces } else { toward };
        let turned = faces.angle_to(toward).abs();
        let pace = clampf(going.dot(toward), 0.0, tuning::RUN_SPEED);
        let quickness = tuning::quickness(going, toward);
        let body = tuning::PLAYER_BODY_RADIUS;
        let mut reaches = if self.has_pram {
            maxf(body, self.pram_off * angles::cos(turned) + self.pram_radius)
        } else {
            body
        };
        if reaches >= way {
            return 0.0;
        }
        let mut soonest = seconds_to_cover(way - self.reach, pace, quickness);
        let mut latest = seconds_to_cover(way - reaches, pace, quickness);
        let speeds_up_for = (tuning::RUN_SPEED - pace) / quickness;
        for _halving in 0..HALVINGS {
            let between = (soonest + latest) * 0.5;
            let speeding = minf(between, speeds_up_for);
            reaches = pace * speeding
                + quickness * speeding * speeding * 0.5
                + tuning::RUN_SPEED * (between - speeding);
            if self.has_pram {
                let still = maxf(0.0, turned - TURNS_AT * between);
                reaches += maxf(body, self.pram_off * angles::cos(still) + self.pram_radius);
            } else {
                reaches += body;
            }
            if reaches >= way {
                latest = between;
            } else {
                soonest = between;
            }
        }
        soonest
    }
}

/// How long she takes to cover `way` px from `pace`, speeding up to a run by `quickness`.
fn seconds_to_cover(way: f64, pace: f64, quickness: f64) -> f64 {
    if way <= 0.0 {
        return 0.0;
    }
    let speeding = (tuning::RUN_SPEED - pace) / quickness;
    let covered = (pace + tuning::RUN_SPEED) * 0.5 * speeding;
    if way >= covered {
        return speeding + (way - covered) / tuning::RUN_SPEED;
    }
    ((pace * pace + 2.0 * quickness * way).sqrt() - pace) / quickness
}

#[cfg(test)]
mod tests;
