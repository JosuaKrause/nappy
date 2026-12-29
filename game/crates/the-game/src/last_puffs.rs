//! What is left in the air over a vent of the basement once it has blown its time: its event is gone by then, so the root
//! keeps the place. Pictures only.
//!
//! Replaces `LastPuffs` of `src/events/simulation/views/steam_look.gd`.

use base::Vec2;
use event_looks::steam_puffs;
use paint::{DrawList, Pictures};

/// A vent whose steam rises or blows now.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Blowing {
    pub at: Vec2,
    /// How long it is still once this blow is over, before it blows again, in seconds.
    pub rests_for: f64,
}

#[derive(Debug, Default)]
pub(crate) struct LastPuffs {
    blowing: Vec<Blowing>,
    /// Each vent that has stopped, with the seconds since.
    over: Vec<(Blowing, f64)>,
}

impl LastPuffs {
    /// Behind the events' own step, `delta` seconds long: whatever blew before it and does not any more leaves its last puffs.
    pub fn step(&mut self, delta: f64, blowing: Vec<Blowing>) {
        for (_, seconds) in &mut self.over {
            *seconds += delta;
        }
        self.over
            .retain(|(vent, seconds)| *seconds < vent.rests_for);
        let was = std::mem::replace(&mut self.blowing, blowing);
        let has_stopped = |vent: &Blowing| self.blowing.iter().all(|now| now.at != vent.at);
        let stopped = was.into_iter().filter(has_stopped);
        self.over.extend(stopped.map(|vent| (vent, 0.0)));
    }

    /// A try that begins finds clear air.
    pub fn clear(&mut self) {
        *self = Self::default();
    }

    pub fn draw(&self, pictures: &dyn Pictures, list: &mut DrawList) {
        for (vent, seconds) in &self.over {
            steam_puffs(*seconds, vent.rests_for, vent.at, pictures, list);
        }
    }
}

#[cfg(test)]
mod tests;
