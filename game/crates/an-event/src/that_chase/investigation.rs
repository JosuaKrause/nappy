//! **A vehicle that investigates**: it waits, on its route where it drives one, and stops on the first step that has all of
//! this: she is within its notice along a clear line, no part of its body is in a junction's box, it and the men it lets
//! out would stand whole in her view, no place they may get out at is nearer her than their row allows, and, for a van
//! whose man takes a passer-by, one is in his reach. It then owes those men, stands while they are out and is done once
//! each is back in: a car drives on along its route, standing first while she is in its way, and a van stays. The vehicle
//! itself never chases.
//!
//! Its walk is the ability right after it, which asks [`AbilityAsk::StandsForHer`].
//!
//! Replaces `src/events/simulation/behaviours/event_investigation.gd`.

use super::kept::{is, number, record};
use base::floats::lerpf;
use base::{Cell, Json, Vec2};
use facts::{EventId, WorldMap};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, EventCore, EventNow, EventPhase,
    EventSeen, EventState, GroundAndPlans, HerNow,
};
use rows::EventDef;
use std::rc::Rc;

/// How many steps along its body it is looked for in a box: a third of a tile each for the police car across the screen,
/// so that no tile under it is stepped over.
const JUNCTION_SAMPLES: u32 = 8;

pub(super) struct Investigation {
    /// It has not stopped for her yet.
    waits: bool,
    /// The men it stopped for and that have not been put down.
    owed: u32,
    /// Those that are out. **Not saved**: they are events of their own, and a vehicle that comes back waits for none.
    men: Vec<EventId>,
    /// Every man is back in. It does not stop for her a second time.
    is_done: bool,
    /// Done with its man, it has been outside its own noise's reach of her: an ordinary car from then on.
    has_left_her: bool,
}

impl Investigation {
    pub(super) fn of(row: &Rc<EventDef>) -> Self {
        Self {
            waits: row.waits_for_her(),
            owed: 0,
            men: Vec::new(),
            is_done: false,
            has_left_her: false,
        }
    }

    fn stands_for_her(&self) -> bool {
        !self.waits && !self.is_done
    }

    fn investigate(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>) {
        if self.is_done {
            self.has_left_her = self.has_left_her || is_out_of_reach_of_her(core, around.her);
            return;
        }
        if core.is_waiting() {
            if notices_her(core, around)
                && !stands_in_a_junction(core, &*around.on.ground)
                && core.would_stand_in_her_view(around)
                && core.would_let_its_men_out_clear_of_her(around)
                && core.has_someone_to_take(around)
            {
                core.notice_her();
                self.owed = u32::try_from(core.row().lets_out()).unwrap_or(0);
            }
            return;
        }
        if self.owed > 0 || !self.men.is_empty() {
            return;
        }
        self.is_done = true;
        // A car that stood pulls away only once she is out of its way.
        let within = core.row().notice_within();
        core.begin(Begin::StandingForHer(within), &mut around.on);
    }
}

fn notices_her(core: &dyn EventCore, around: &AroundAnEvent<'_>) -> bool {
    around.her.is_some_and(|her| {
        core.place().distance_to(her.place) <= core.row().notice_within()
            && core.clear_line_to(&*around.on.ground, around.ways, her.place)
    })
}

fn is_out_of_reach_of_her(core: &dyn EventCore, her: Option<&HerNow>) -> bool {
    let row = core.row();
    let body = row.ground_shape().map_or(0.0, |shape| shape.reach());
    her.is_none_or(|her| core.place().distance_to(her.place) > row.heard_within() + body)
}

/// Whether any part of a car's body stands in a junction's box: nothing stands in a box it cannot leave, and the crossing
/// street's cars would wait behind it.
fn stands_in_a_junction(core: &dyn EventCore, world: &dyn WorldMap) -> bool {
    let Some(ground) = core.row().vehicle_ground().filter(|_| core.row().drives()) else {
        return false;
    };
    let (axis, at) = (core.axis(), core.place());
    let reach = ground.half_extents(axis).x();
    (0..=JUNCTION_SAMPLES).any(|sample| {
        let along = lerpf(
            -reach,
            reach,
            f64::from(sample) / f64::from(JUNCTION_SAMPLES),
        );
        let point: Vec2 = at + axis * along;
        world.junction_box_at(world.world_to_tile(point)) != Cell::new(-1, -1)
    })
}

impl Ability for Investigation {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Investigation
    }

    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        let others = around.others;
        self.men.retain(|man| {
            others
                .now(*man)
                .is_some_and(|man| man.phase != EventPhase::Gone)
        });
        self.investigate(core, around);
        self.waits = core.is_waiting();
    }

    fn begin(
        &mut self,
        what: &Begin,
        _core: &mut dyn EventCore,
        _her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
    ) -> bool {
        let Begin::LettingOut(man) = what else {
            return false;
        };
        self.owed = self.owed.saturating_sub(1);
        self.men.push(*man);
        true
    }

    fn says(&self, ask: AbilityAsk) -> bool {
        match ask {
            AbilityAsk::RunsItsRoute => !self.stands_for_her(),
            AbilityAsk::StandsForHer => self.stands_for_her(),
            AbilityAsk::MenAreOut => !self.men.is_empty(),
            AbilityAsk::HasLeftItsBody
            | AbilityAsk::WalksBack
            | AbilityAsk::HasStoppedHer
            | AbilityAsk::IsChatting
            | AbilityAsk::HasChatted
            | AbilityAsk::IsFacingHer => false,
        }
    }

    /// **A car that stood for its man is quiet until it has left her: the man is the encounter.** What it costs her is his
    /// notice, his chase and his stop, never the end of a calm day by itself.
    fn loudness(&self, core: &dyn EventState) -> Option<f64> {
        (core.row().drives() && !core.is_waiting() && !self.has_left_her).then_some(0.0)
    }

    fn shows(&self, now: &mut EventNow, _seen: &mut EventSeen) {
        let is_over = now.phase >= EventPhase::Leaving;
        if let Some(vehicle) = &mut now.vehicle {
            vehicle.officers_owed = if is_over { 0 } else { self.owed };
            vehicle.officers.clone_from(&self.men);
        }
    }

    fn save(&self, _core: &dyn EventState) -> Option<Json> {
        Some(record([
            ("officers_owed", Json::Number(self.owed.into())),
            ("investigated", Json::Bool(self.is_done)),
            ("left_her_once", Json::Bool(self.has_left_her)),
        ]))
    }
    fn restore(&mut self, state: &Json, core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        self.waits = core.is_waiting();
        self.owed = number(state, "officers_owed").unwrap_or(0.0) as u32;
        self.is_done = is(state, "investigated");
        self.has_left_her = is(state, "left_her_once");
    }
}

#[cfg(test)]
mod tests;
