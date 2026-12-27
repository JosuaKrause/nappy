//! What waits for her and then does its own thing without chasing her: the alley mouse, the pigeons.
//!
//! Replaces `src/events/simulation/behaviours/event_notice_run.gd`; the walk along its route is the route's own turn, right
//! after this one.

use base::tuning;
use ports::{Ability, AbilityKind, AroundAnEvent, EventCore, EventPhase};

/// It notices her within its radius, with no clear line asked, and a flock goes up once she is among the birds: a clock
/// cannot know when she reaches them, so its telegraph is only for a flock she came near and never reached.
#[derive(Clone, Copy, Debug, Default)]
pub(super) struct NoticeRun;

impl Ability for NoticeRun {
    fn kind(&self) -> AbilityKind {
        AbilityKind::NoticeRun
    }
    fn step(&mut self, core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {
        let Some(her) = core.her().map(|her| her.place) else {
            return;
        };
        if core.is_waiting() {
            let toward = her - core.place();
            if toward.length() <= core.row().notice_within() {
                core.notice_her();
                core.turn_to(toward.normalized());
            }
        }
        if !core.row().is_a_flock()
            || core.notice_has_run()
            || core.is_waiting()
            || !core.is_telegraphing()
        {
            return;
        }
        let among_them = core.row().flock().spread() + tuning::PLAYER_BODY_RADIUS;
        if core.place().distance_to(her) <= among_them {
            core.go_to(EventPhase::Running);
        }
    }
}

#[cfg(test)]
mod tests;
