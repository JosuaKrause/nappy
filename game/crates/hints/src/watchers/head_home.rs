//! The walk home: the first time the baby falls asleep, the bubble holds her thought of turning back.
//!
//! Replaces `src/player/hints/head_home_watcher.gd`.

use crate::{
    HintKind,
    frame::HintFrame,
    watcher::{Ask, Watcher},
};
use base::TileType;

/// **Once in a run, and it waits for its moment**: it asks on every step the baby sleeps, and its one show is
/// counted only once she has seen it and then stays counted through a lost day, since the way home is where a day
/// is often lost. It comes although she may already be walking home: it says what just happened. **A walk that
/// starts with the baby asleep asks nothing**, and nor does one on her own doorstep, where the day is won.
#[derive(Debug)]
pub(crate) struct HeadHome {
    is_the_first_question: bool,
    is_silent: bool,
}

impl Default for HeadHome {
    fn default() -> Self {
        Self {
            is_the_first_question: true,
            is_silent: false,
        }
    }
}

impl Watcher for HeadHome {
    fn kind(&self) -> HintKind {
        HintKind::HeadHome
    }

    fn shows_a_run(&self) -> i64 {
        1
    }

    fn stays_through_a_lost_day(&self) -> bool {
        true
    }

    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {
        *self = Self::default();
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        if self.is_silent {
            return false;
        }
        if self.is_the_first_question {
            self.is_the_first_question = false;
            self.is_silent = frame.asleep;
            return false;
        }
        frame.asleep && ask.around.city.tile_type_at_world(frame.position) != TileType::Home
    }

    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {}

    /// Whether she has woken, so that the line is no longer true.
    fn is_obsolete(&mut self, _ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        !frame.asleep
    }
}

#[cfg(test)]
mod tests;
