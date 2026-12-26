//! The part of the camera's lead that grows the longer she keeps going one way. Replaces `src/player/lead_growth.gd`.
//!
//! It keeps one vector: its direction is the way she has been going, its length how long she has gone it, from none to the
//! whole at [`WHOLE_AFTER`]. The lead is nothing up to [`BEGINS_AFTER`] and then grows along a curve flat at both ends. A
//! turn or a stop changes nothing for [`HOLD_SECONDS`], so a step round somebody leaves the picture still; after that what
//! does not lie the way she goes drains away while what does builds.

use base::floats::{minf, move_toward, smoothstep};
use base::{Vec2, tuning};

/// Seconds of going one way after which the lead first moves, and after which it is whole: 46 and 276 px of her walk, so
/// that the picture reaches as far ahead after the same ground whatever her pace.
pub const BEGINS_AFTER: f64 = 46.0 / tuning::WALK_SPEED;
pub const WHOLE_AFTER: f64 = 276.0 / tuning::WALK_SPEED;
/// Seconds in which a way she no longer goes drains from whole to none.
pub const LETS_GO_IN: f64 = 138.0 / tuning::WALK_SPEED;
/// Seconds she may go another way, or stand, before anything drains: how long a tap or a short stop lasts.
pub const HOLD_SECONDS: f64 = 0.4;
/// How far off the way she has been going still counts as going it, in radians: a joystick's jitter.
const SAME_WAY: f64 = std::f64::consts::PI / 18.0;

/// The growing lead. [`LeadGrowth::default`] never leads.
#[derive(Clone, Copy, Debug, Default)]
pub struct LeadGrowth {
    /// The most it adds, in px: across the screen and down it, and up it.
    across_and_down: (f64, f64),
    up: f64,
    going: Vec2,
    off_for: f64,
}

impl LeadGrowth {
    /// One that leads by up to `reach.x` px across and `reach.y` down, and up by as much less as the shipped lead has up
    /// less than down.
    pub fn new(reach: Vec2) -> Self {
        Self {
            across_and_down: (reach.x(), reach.y()),
            up: reach.y() * tuning::CAMERA_LEAD_GROWS_UP / tuning::CAMERA_LEAD_GROWS_DOWN,
            ..Self::default()
        }
    }

    /// One step of `delta` seconds in which she walks `way`, of length 1, or stands, zero.
    pub fn step(&mut self, way: Vec2, delta: f64) {
        let goes_on = way != Vec2::ZERO
            && (self.going == Vec2::ZERO || self.going.angle_to(way).abs() <= SAME_WAY);
        self.off_for = if goes_on { 0.0 } else { self.off_for + delta };
        if !goes_on && self.off_for < HOLD_SECONDS {
            return;
        }
        let drain = delta / LETS_GO_IN;
        let mut along = self.going.dot(way);
        let aside = (self.going - way * along).move_toward(Vec2::ZERO, drain);
        if way != Vec2::ZERO {
            along = if along < 0.0 {
                move_toward(along, 0.0, drain)
            } else {
                minf(along + delta / WHOLE_AFTER, 1.0)
            };
        }
        self.going = (way * along + aside).limit_length(1.0);
    }

    /// The lead it adds now, in px on the screen.
    pub fn offset(&self) -> Vec2 {
        let share = smoothstep(BEGINS_AFTER / WHOLE_AFTER, 1.0, self.going.length());
        if share <= 0.0 {
            return Vec2::ZERO;
        }
        whole(self.going.normalized(), self.across_and_down, self.up) * share
    }

    /// Forgets the way she was going, for a camera put down on her anew.
    pub fn forget(&mut self) {
        (self.going, self.off_for) = (Vec2::ZERO, 0.0);
    }
}

/// The furthest it leads her going `way` at the longest reach a run may ask for.
pub fn furthest_for(way: Vec2) -> Vec2 {
    let most = (
        tuning::CAMERA_LEAD_GROWS_ACROSS_MOST,
        tuning::CAMERA_LEAD_GROWS_DOWN,
    );
    whole(way, most, tuning::CAMERA_LEAD_GROWS_UP)
}

fn whole(way: Vec2, (across, down): (f64, f64), up: f64) -> Vec2 {
    Vec2::new(
        way.x() * across,
        way.y() * if way.y() > 0.0 { down } else { up },
    )
}

#[cfg(test)]
mod tests;
