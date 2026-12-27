//! What was sent down her line and cannot reach her any more is gone, out of her sight.
//!
//! Replaces `src/events/simulation/behaviours/event_unreachable.gd`.

use base::{Json, OrderedMap};
use ports::{
    Ability, AbilityKind, AroundAnEvent, EventCore, EventPhase, EventState, GroundAndPlans,
};

/// How long it may be out of sight and not closing on her, in seconds.
const GIVES_UP: f64 = 2.0;
/// How often the gap is looked at, in seconds, and what it has to shrink by in a second to count as closing, in px: a dog
/// that runs after a walker closes at about 40, one that runs after a runner at none.
const LOOK_EVERY: f64 = 0.5;
const CLOSING_AT_LEAST: f64 = 10.0;

/// The gap to her as it was looked at last, the seconds since, and how long it has not shrunk.
#[derive(Clone, Copy, Debug)]
pub(super) struct Unreachable {
    gap_looked_at: f64,
    look_clock: f64,
    not_closing_for: f64,
}

impl Default for Unreachable {
    fn default() -> Self {
        Self {
            gap_looked_at: f64::INFINITY,
            look_clock: 0.0,
            not_closing_for: 0.0,
        }
    }
}

impl Ability for Unreachable {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Unreachable
    }
    fn step(&mut self, core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, delta: f64) {
        let Some(her) = core.her() else {
            return;
        };
        if core.phase() >= EventPhase::Leaving {
            return;
        }
        let gap = core.place().distance_to(her.place);
        if gap <= core.row().out_of_sight_beyond() {
            *self = Self::default();
            return;
        }
        self.look_clock += delta;
        if self.look_clock < LOOK_EVERY {
            return;
        }
        let shrinks_by = (self.gap_looked_at - gap) / self.look_clock;
        if self.gap_looked_at != f64::INFINITY && shrinks_by < CLOSING_AT_LEAST {
            self.not_closing_for += self.look_clock;
        } else {
            self.not_closing_for = 0.0;
        }
        self.gap_looked_at = gap;
        self.look_clock = 0.0;
        if self.not_closing_for >= GIVES_UP {
            core.go_to(EventPhase::Gone);
        }
    }
    fn save(&self, _core: &dyn EventState) -> Option<(&'static str, Json)> {
        let mut state = OrderedMap::default();
        state.insert("gap_looked_at".to_owned(), Json::Number(self.gap_looked_at));
        state.insert("look_clock".to_owned(), Json::Number(self.look_clock));
        state.insert(
            "not_closing_for".to_owned(),
            Json::Number(self.not_closing_for),
        );
        Some(("EventUnreachable", Json::Record(state)))
    }
    fn restore(&mut self, state: &Json, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        let read = |key: &str| state.get(key).and_then(Json::as_f64);
        self.gap_looked_at = read("gap_looked_at").unwrap_or(f64::INFINITY);
        self.look_clock = read("look_clock").unwrap_or(0.0);
        self.not_closing_for = read("not_closing_for").unwrap_or(0.0);
    }
}

#[cfg(test)]
mod tests;
