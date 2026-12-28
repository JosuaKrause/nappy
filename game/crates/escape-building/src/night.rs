//! When the building's windows flash. Replaces the night and the flash of `src/interior/interior_scene.gd`.
//!
//! Every window flashes with every other, for a bang that costs her and for one too far off to hear alike: what tells them
//! apart is how often they come and what is on the meter.

use base::Random;
use base::floats::maxf;
use rows::distant_flash::distant_flash_wait;

/// How long the windows stay lit, in seconds.
const LIT_FOR: f64 = 0.12;

/// The night behind the windows, on the clock of the steps.
#[derive(Clone, Debug)]
pub struct Night {
    /// The least time between the beginnings of two flashes, in seconds, 0 for none.
    gap: f64,
    clock: f64,
    last_began: f64,
    /// One came inside the gap and waits for it to end, however many came.
    one_waits: bool,
    lit_left: f64,
    /// The distant ones: the time to the next and the draws of the waits; `None` once she has left the building.
    distant: Option<(f64, Random)>,
}

impl Night {
    /// A night in which nothing flashes yet, with this least time between two flashes.
    pub fn new(gap: f64) -> Self {
        Self {
            gap: maxf(0.0, gap),
            clock: 0.0,
            last_began: f64::NEG_INFINITY,
            one_waits: false,
            lit_left: 0.0,
            distant: None,
        }
    }

    /// The night begins again, the same for the same seed: each time she sets out in the building, a lost section too.
    pub fn begin(&mut self, seed: i64) {
        let mut draws = Random::new(seed);
        let wait = distant_flash_wait(draws.randf());
        self.distant = Some((wait, draws));
    }

    /// She has left the building.
    pub fn end(&mut self) {
        self.distant = None;
    }

    /// A step, at [`ports::StepPart::BuildingClock`].
    pub fn step(&mut self, delta: f64) {
        self.clock += delta;
        if self.one_waits && self.clock - self.last_began >= self.gap {
            self.one_waits = false;
            self.flash();
        }
        let Some((until_the_next, draws)) = &mut self.distant else {
            return;
        };
        *until_the_next -= delta;
        if *until_the_next <= 0.0 {
            *until_the_next = distant_flash_wait(draws.randf());
            self.flash();
        }
    }

    /// A flash, now or as soon as the last one is long enough ago: also for each [`ports::Told::BangOutside`].
    pub fn flash(&mut self) {
        if self.clock - self.last_began >= self.gap {
            self.last_began = self.clock;
            self.lit_left = LIT_FOR;
        } else {
            self.one_waits = true;
        }
    }

    /// A picture of a game that is not stopped: the light in the windows runs down.
    pub fn picture(&mut self, delta: f64) {
        self.lit_left = maxf(0.0, self.lit_left - delta);
    }

    pub fn windows_flash(&self) -> bool {
        self.lit_left > 0.0
    }
}

#[cfg(test)]
mod tests;
