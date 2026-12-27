//! The day's clock as numbers: how long the day is and how much of it is left. Which moment the day is in is not here
//! ([`crate::Moment`]). Replaces the countdown of `src/day/day_controller.gd`.

use base::floats::{clampf, maxf};

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Clock {
    total: f64,
    left: f64,
}

impl Clock {
    /// A day of `length` seconds, of which `share` is left as it starts (`--daylight`, 1 in an ordinary run).
    pub fn starting(length: f64, share: f64) -> Self {
        Self {
            total: length,
            left: length * share,
        }
    }

    /// One tick of `delta` seconds; `stands` for an invincible day, whose light never runs down. Answers whether the
    /// day is out of time, which an invincible one never is.
    pub fn run(&mut self, delta: f64, stands: bool) -> bool {
        if !stands {
            self.left -= delta;
        }
        if self.left > 0.0 {
            return false;
        }
        if stands {
            // Held at 0 and not run below, so that the clock reads 0:00.
            self.left = 0.0;
            return false;
        }
        true
    }

    /// 1 at dawn, 0 at dusk; the light goes by it.
    pub fn fraction_left(&self) -> f64 {
        if self.total <= 0.0 {
            return 1.0;
        }
        clampf(self.left / self.total, 0.0, 1.0)
    }

    /// Below 0 by less than a tick at the end of a day that ran out.
    pub fn seconds_left(&self) -> f64 {
        self.left
    }

    pub fn seconds_total(&self) -> f64 {
        self.total
    }

    /// What a picture drawn `into_the_tick` seconds past the last tick shows of a clock that reads to the hundredth:
    /// never past where the next tick will put it, and never below 0.
    pub fn seconds_shown(&self, into_the_tick: f64) -> f64 {
        maxf(self.left - into_the_tick, 0.0)
    }

    /// The seconds that have passed, held within the day.
    pub fn seconds_lasted(&self) -> f64 {
        clampf(self.total - self.left, 0.0, self.total)
    }
}

#[cfg(test)]
mod tests;
