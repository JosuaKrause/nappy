//! What a place set off to run its line at her: the masked man on the escape's stairs.
//!
//! Replaces `src/events/simulation/behaviours/event_set_off_run.gd`; the run itself is the route's own turn, right after.

use ports::{Ability, AbilityKind, AroundAnEvent, EventCore};

/// Its warning was its badge and its run is its charge, each told once, in its first step.
#[derive(Clone, Copy, Debug, Default)]
pub(super) struct SetOffRun;

impl Ability for SetOffRun {
    fn kind(&self) -> AbilityKind {
        AbilityKind::SetOffRun
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        core.warning_went_up(&mut around.on);
        core.charge_began(&mut around.on);
    }
}

#[cfg(test)]
mod tests;
