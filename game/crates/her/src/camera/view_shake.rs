//! A small, eased shake of the picture for an explosion close enough to be felt. Replaces `src/player/view_shake.gd`, but
//! for how strong it is at a distance, which who sets the explosion off works out.
//!
//! The picture swings round where it would be by two slow sines of different rate, so that it reads as a jolt and not as a
//! buzz, and dies away.

use base::floats::clampf;
use base::{Vec2, angles, tuning};

/// How long a shake lasts, in seconds.
pub const SECONDS: f64 = 0.45;

/// How often the picture swings a second, across and down, and how far the second is ahead of the first.
const ACROSS_HZ: f64 = 7.0;
const DOWN_HZ: f64 = 5.5;
const DOWN_AHEAD: f64 = 1.3;

#[derive(Clone, Copy, Debug)]
pub struct ViewShake {
    /// Seconds since it began, [`SECONDS`] or more once it is still.
    age: f64,
    /// How wide it began, in px.
    size: f64,
}

impl ViewShake {
    pub fn still() -> Self {
        Self {
            age: SECONDS,
            size: 0.0,
        }
    }

    /// Shakes by `share` of the most it may, 0 to 1. A weaker shake than the one under way does not cut it short.
    pub fn start(&mut self, share: f64) {
        let size = tuning::VIEW_SHAKE_PX * clampf(share, 0.0, 1.0);
        if size <= 0.0 || (self.age < SECONDS && size <= self.size_now()) {
            return;
        }
        (self.size, self.age) = (size, 0.0);
    }

    /// Lets `delta` seconds pass; how far the picture is off now, zero once it is still.
    pub fn step(&mut self, delta: f64) -> Vec2 {
        self.age += delta;
        if self.age >= SECONDS {
            return Vec2::ZERO;
        }
        let turned = |hz: f64| std::f64::consts::TAU * hz * self.age;
        let swing = Vec2::new(
            angles::sin(turned(ACROSS_HZ)),
            angles::sin(turned(DOWN_HZ) + DOWN_AHEAD),
        );
        swing * self.size_now()
    }

    fn size_now(&self) -> f64 {
        let left = 1.0 - clampf(self.age / SECONDS, 0.0, 1.0);
        self.size * left * left
    }
}

#[cfg(test)]
mod tests;
