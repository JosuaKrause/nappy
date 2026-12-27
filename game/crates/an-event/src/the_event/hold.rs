//! She is held: the talk of a chatting mother, the look a hut takes at her.
//!
//! Replaces `src/events/simulation/behaviours/event_hold.gd`.

use base::floats::maxf;
use base::{Json, OrderedMap, tuning};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, EventCore, EventState, GroundAndPlans,
    HerNow,
};

/// The clock of a hold. A row that does not hold her again is spent as soon as its first hold begins.
#[derive(Clone, Copy, Debug, Default)]
pub(super) struct Hold {
    has_held: bool,
    seconds_left: f64,
}

impl Ability for Hold {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Hold
    }
    fn is_stepped(&self) -> bool {
        false
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64) {
        self.seconds_left = maxf(0.0, self.seconds_left - delta);
        if self.seconds_left <= 0.0 && !core.row().detains_again() {
            core.be_done(true, &mut around.on);
        }
    }
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        _her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
    ) -> bool {
        if *what != Begin::TheChat {
            return false;
        }
        self.has_held = true;
        self.seconds_left = core.row().detains_for();
        true
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        (ask == AbilityAsk::IsChatting && self.seconds_left > 0.0)
            || (ask == AbilityAsk::HasChatted && self.has_held)
    }
    /// The same all through the talk, since she stands at its core, and nothing while the baby sleeps: then the talk costs
    /// her time alone.
    fn loudness(&self, core: &dyn EventState) -> Option<f64> {
        (self.seconds_left > 0.0).then(|| {
            if core.her().is_none_or(|her| her.baby_is_awake) {
                tuning::CHAT_EXCITEMENT / core.row().detains_for()
            } else {
                0.0
            }
        })
    }
    fn save(&self, _core: &dyn EventState) -> Option<(&'static str, Json)> {
        let mut state = OrderedMap::default();
        state.insert("has_chatted".to_owned(), Json::Bool(self.has_held));
        state.insert("seconds_left".to_owned(), Json::Number(self.seconds_left));
        Some(("EventHold", Json::Record(state)))
    }
    fn restore(&mut self, state: &Json, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        self.has_held = state
            .get("has_chatted")
            .and_then(Json::as_bool)
            .unwrap_or(false);
        self.seconds_left = state
            .get("seconds_left")
            .and_then(Json::as_f64)
            .unwrap_or(0.0);
    }
}

#[cfg(test)]
mod tests;
