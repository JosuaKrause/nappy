//! How many steps of the game are due with each picture.

use crate::STEPS_A_SECOND;

const STEP_MS: f64 = 1000.0 / STEPS_A_SECOND;
/// The most steps with one picture. Without a bound a step that costs more than its time makes every picture owe more of them than the
/// last; with it the world goes slower below fifteen pictures a second, and nothing jumps.
const MOST_STEPS: u32 = 2;

/// The game's loop on a clock that is handed in: steps of one length, thirty a second as in the old game, and pictures as
/// often as the browser asks for them.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Pace {
    last: Option<f64>,
    /// Time that no step has taken yet, less than one step.
    owed: f64,
}

/// What one picture has to do.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Turn {
    pub steps: u32,
    /// How far the picture is from the last step but one to the last, 0 to 1: everything that moves is drawn there.
    pub into: f64,
    /// The seconds of the world that went by with it: what a fade or a line on the screen counts. Less than the clock's
    /// where the device fell behind.
    pub seconds: f64,
    /// The seconds the world left out.
    pub lost: f64,
}

impl Pace {
    /// The picture the browser asks for at `now`, in milliseconds. The first one, and the first after [`Pace::rest`], has
    /// nothing to catch up on.
    pub fn turn(&mut self, now: f64) -> Turn {
        // A clock that goes back or says nothing is one that stands.
        let gone = self.last.map_or(0.0, |last| (now - last).max(0.0));
        if now.is_finite() {
            self.last = Some(now);
        }
        let gone = if gone.is_finite() { gone } else { 0.0 };
        self.owed += gone;
        // The browser's own clock is a little off a picture's length; a step that is due but for a rounding is due.
        let due = (self.owed / STEP_MS + 1.0e-6).floor();
        self.owed = (self.owed - due * STEP_MS).max(0.0);
        let steps = if due > f64::from(MOST_STEPS) {
            MOST_STEPS
        } else {
            due as u32
        };
        let lost = (due - f64::from(steps)) * STEP_MS;
        Turn {
            steps,
            into: (self.owed / STEP_MS).min(1.0),
            seconds: (gone - lost).max(0.0) / 1000.0,
            lost: lost / 1000.0,
        }
    }

    /// The page is not seen: the time until its next picture does not count.
    pub fn rest(&mut self) {
        self.last = None;
    }
}

#[cfg(test)]
mod tests;
