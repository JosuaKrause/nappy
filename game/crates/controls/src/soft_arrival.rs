//! Replaces `src/ui/soft_arrival.gd`.

use base::floats::clampf;

/// Seconds from the day's first picture until they begin to show: she has begun to walk by then.
const WAITS: f64 = 0.35;
/// Seconds they take to come in, evenly.
const COMES_IN: f64 = 0.6;
/// How much of them shows while they are held back: too little for the eye, and still drawn, so that the first picture of
/// play is not the first that draws them.
const UNSEEN: f64 = 0.01;

/// **The meters, the clock and the pause button come in softly once a day begins** (inbox #2742), a moment after the
/// picture has come to rest and never on the picture play begins on. Danger's marks are not among them.
///
/// A start that held nothing back has them there at once.
#[derive(Clone, Debug, PartialEq)]
pub struct SoftArrival {
    share: f64,
    seconds: f64,
    is_coming: bool,
}

impl Default for SoftArrival {
    fn default() -> Self {
        Self {
            share: 1.0,
            seconds: 0.0,
            is_coming: false,
        }
    }
}

impl SoftArrival {
    /// Out of sight until [`SoftArrival::come_in`].
    pub fn hold_back(&mut self) {
        *self = Self {
            share: UNSEEN,
            seconds: 0.0,
            is_coming: false,
        };
    }

    /// The day has begun. Nothing where they were not held back.
    pub fn come_in(&mut self) {
        self.is_coming = self.share < 1.0;
    }

    /// `seconds` of the world went by with a picture, also while the game is stopped.
    pub fn pass(&mut self, seconds: f64) {
        if !self.is_coming {
            return;
        }
        self.seconds += seconds;
        self.share = clampf((self.seconds - WAITS) / COMES_IN, UNSEEN, 1.0);
        self.is_coming = self.share < 1.0;
    }

    /// How much of them shows, 0 to 1: laid over the alpha of all that comes in together.
    pub fn share(&self) -> f64 {
        self.share
    }
}

#[cfg(test)]
mod tests;
