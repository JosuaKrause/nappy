//! A warning that begins when she sees the thing whole: the loose dog's.
//!
//! Replaces `src/events/simulation/behaviours/event_seen_warning.gd`.

use base::{Json, OrderedMap, Vec2};
use ports::{Ability, AbilityKind, AroundAnEvent, EventCore, EventState, GroundAndPlans};

/// The share of its box in her picture that is the whole of it, short of 1 by what a moving camera's rounding takes.
const THE_WHOLE: f64 = 0.999;

/// Until it is over it makes no noise. **It makes none at who gets out of its way either**: the noise is for whoever walks
/// on toward it, so that crossing the street from it is always cheaper than walking on, however late she begins. Once over
/// it stays over; unseen, its clock stands.
#[derive(Clone, Copy, Debug, Default)]
pub(super) struct SeenWarning {
    seen_for: f64,
    is_over: bool,
}

/// She walks at least as much across the line it goes along as down it, within its noise.
fn spares_her(core: &dyn EventState) -> bool {
    let Some(her) = core.her() else {
        return false;
    };
    let (along, going) = (core.heading(), her.velocity);
    going != Vec2::ZERO
        && core.field_reaches(her.place)
        && going.dot(along.orthogonal()).abs() >= going.dot(along).abs()
}

impl Ability for SeenWarning {
    fn kind(&self) -> AbilityKind {
        AbilityKind::SeenWarning
    }
    fn is_stepped(&self) -> bool {
        false
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {}
    fn keeps_the_notice(&self) -> bool {
        true
    }
    fn mind_the_notice(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) {
        if self.is_over {
            return;
        }
        if core.share_in_her_view(around) >= THE_WHOLE {
            self.seen_for += delta;
        }
        if spares_her(&*core) {
            return;
        }
        let gap = core.her().map_or(f64::INFINITY, |her| {
            around
                .on
                .ground
                .ground_rule()
                .reach()
                .length(her.place - core.place())
        });
        let warning = core.row().warning();
        self.is_over = self.seen_for >= warning.telegraphs_for() || gap <= warning.over_within();
    }
    fn is_its_warning_over(&self) -> Option<bool> {
        Some(self.is_over)
    }
    /// No noise at all, and not a warning's share of it: a rim says what costs her, and this costs her nothing yet.
    fn loudness(&self, core: &dyn EventState) -> Option<f64> {
        (!self.is_over || spares_her(core)).then_some(0.0)
    }
    fn save(&self, _core: &dyn EventState) -> Option<(&'static str, Json)> {
        let mut state = OrderedMap::default();
        state.insert("seen_for".to_owned(), Json::Number(self.seen_for));
        state.insert("is_over".to_owned(), Json::Bool(self.is_over));
        Some(("EventSeenWarning", Json::Record(state)))
    }
    fn restore(&mut self, state: &Json, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        self.seen_for = state.get("seen_for").and_then(Json::as_f64).unwrap_or(0.0);
        self.is_over = state
            .get("is_over")
            .and_then(Json::as_bool)
            .unwrap_or(false);
    }
}

#[cfg(test)]
mod tests;
