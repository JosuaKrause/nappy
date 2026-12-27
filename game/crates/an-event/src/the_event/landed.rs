//! What an event has put on her meter, in the window its halo is colored by and since it exists.
//!
//! Replaces the ledger of `src/world/excitement_source.gd` for events.

use ports::{LANDED_WINDOW, Landed};
use std::collections::VecDeque;

/// A true sum of what landed in the window, not an average that fades: a burst of 35 points reads as 35 until the window
/// has passed it.
#[derive(Clone, Debug, Default)]
pub(super) struct Ledger {
    lately: VecDeque<(f64, f64)>,
    ever: f64,
}

impl Ledger {
    /// These points landed at `clock`, which is the event's own: it stands still once the event is gone.
    pub fn take(&mut self, clock: f64, points: f64) {
        while self
            .lately
            .front()
            .is_some_and(|first| first.0 < clock - LANDED_WINDOW)
        {
            self.lately.pop_front();
        }
        if points > 0.0 {
            self.lately.push_back((clock, points));
            self.ever += points;
        }
    }
    pub fn at(&self, clock: f64) -> Landed {
        let mut lately = 0.0;
        for (when, points) in &self.lately {
            if *when >= clock - LANDED_WINDOW {
                lately += points;
            }
        }
        Landed {
            lately,
            ever: self.ever,
        }
    }
}
