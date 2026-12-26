//! When a room's light goes on and off by itself. Replaces `src/city/light_turns.gd`.

use base::Random;
use std::cell::Cell as Kept;

const LEAST_WAIT: f64 = 120.0;
const LONGEST_WAIT: f64 = 360.0;

/// The turns of one room's light: changes at times drawn from a stream of its own, and counted from the last time the
/// town's light and the day's changed over.
pub(crate) struct LightTurns {
    seed: i64,
    /// Whether it was ever asked, what it was told then, and the changes counted before that. Kept behind the answer
    /// since a window is asked with `&self`.
    asked: Kept<Option<(bool, i64)>>,
}

impl LightTurns {
    pub(crate) fn new(seed: i64) -> Self {
        Self {
            seed,
            asked: Kept::new(None),
        }
    }

    /// Whether the light is other than the day has it now.
    pub(crate) fn is_changed(&self, by_the_day: bool, seconds: f64) -> bool {
        let until = self.until(seconds);
        let counted_from = match self.asked.get() {
            Some((was, _)) if was != by_the_day => until,
            Some((_, counted_from)) => counted_from,
            None => 0,
        };
        self.asked.set(Some((by_the_day, counted_from)));
        (until - counted_from) % 2 == 1
    }

    /// How many changes have come by `seconds`.
    fn until(&self, seconds: f64) -> i64 {
        let mut draws = Random::new(self.seed);
        let mut change = draws.randf_range(0.0, LONGEST_WAIT);
        let mut count = 0;
        while change <= seconds {
            count += 1;
            change += draws.randf_range(LEAST_WAIT, LONGEST_WAIT);
        }
        count
    }
}

#[cfg(test)]
mod tests;
