//! **A man on foot who may stop her and walk back**: everybody who pursues has this. A man a vehicle or a checkpoint's hut
//! let out lays a trail from its door while he chases and walks back along it to get in; one whose catch is a stop stands with her through it
//! instead of ending the day. For one whom nothing let out and whose catch ends the day it does nothing.
//!
//! Replaces `src/events/simulation/behaviours/event_officer.gd`.

use super::kept::{as_place, number, place, record};
use base::floats::clampf;
use base::{CellRect, Json, Vec2, tuning};
use facts::{EventId, WorldMap};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, EventCore, EventPhase, EventState,
    EventWord, GroundAndPlans, HerNow, PathAsk, mover_for,
};

/// How far apart the places of a man's trail are, in px: a third of a tile, so a corner he went round is a corner on the
/// way back.
const TRAIL_STEP: f64 = 10.0;
/// How many places of his trail are left as the door is opened for him.
const AT_HIS_DOOR: usize = 4;

#[derive(Default)]
pub(super) struct Officer {
    /// The vehicle or the hut that let him out. **Not saved**: it is an event of its own.
    vehicle: Option<EventId>,
    /// The way he came, from the door on: ground he has walked already, so no house stands between him and his vehicle.
    trail: Vec<Vec2>,
    /// The event's age as he stopped her.
    stopped_her_at: Option<f64>,
}

impl Officer {
    /// **A man who would stop her waits outside a door's hold**: a stop is a cost on the meter, and inside a hold nothing
    /// but the door's toll reaches her, so he keeps after her and stops her once she is let out.
    fn stop_her_if_he_has_reached_her(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
    ) {
        let Some(her) = around.her.filter(|her| !her.is_held_at_a_door) else {
            return;
        };
        let row = core.row();
        let stops = row
            .pursuit()
            .is_some_and(|chase| chase.stop_excitement() > 0.0);
        if !stops
            || !core.is_past_its_warning()
            || core.place().distance_to(her.place) > row.lethal_reach()
            || !core.clear_line_to(&*around.on.ground, around.ways, her.place)
        {
            return;
        }
        self.stopped_her_at = Some(core.age());
        core.stopped_her(&mut around.on);
        // One stop is what the vehicle costs her, however many men it let out: the others walk back.
        let vehicle = self.vehicle.and_then(|id| around.others.now(id));
        for man in vehicle
            .and_then(|event| event.vehicle.as_ref())
            .map_or(&[][..], |vehicle| &vehicle.officers)
        {
            if *man != core.id() {
                around.to_others.push((*man, EventWord::Retire));
            }
        }
        core.turn_to((her.place - core.place()).normalized());
    }
}

impl Ability for Officer {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Officer
    }

    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        if let Some(stopped_at) = self.stopped_her_at {
            if core.age() - stopped_at >= tuning::OFFICER_STOP_SECONDS {
                core.be_done(true, &mut around.on);
            }
            return;
        }
        self.stop_her_if_he_has_reached_her(core, around);
        if self
            .trail
            .last()
            .is_some_and(|last| core.place().distance_to(*last) >= TRAIL_STEP)
        {
            self.trail.push(core.place());
        }
    }

    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        _her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
    ) -> bool {
        let Begin::ComingOutOf(vehicle) = what else {
            return false;
        };
        self.vehicle = Some(*vehicle);
        self.trail = vec![core.place()];
        true
    }

    fn says(&self, ask: AbilityAsk) -> bool {
        match ask {
            AbilityAsk::WalksBack => !self.trail.is_empty(),
            AbilityAsk::HasStoppedHer => self.stopped_her_at.is_some(),
            AbilityAsk::HasLeftItsBody
            | AbilityAsk::RunsItsRoute
            | AbilityAsk::StandsForHer
            | AbilityAsk::MenAreOut
            | AbilityAsk::IsChatting
            | AbilityAsk::HasChatted
            | AbilityAsk::IsFacingHer => false,
        }
    }

    /// **The stop**: from twice its mean rate to nothing over its length, so that the whole of it lands as many points as
    /// it costs on her standing beside him, and walking away takes some of it off.
    fn loudness(&self, core: &dyn EventState) -> Option<f64> {
        let stopped_for = core.age() - self.stopped_her_at?;
        let into = clampf(stopped_for / tuning::OFFICER_STOP_SECONDS, 0.0, 1.0);
        let costs = core
            .row()
            .pursuit()
            .map_or(0.0, |chase| chase.stop_excitement());
        Some(2.0 * costs / tuning::OFFICER_STOP_SECONDS * (1.0 - into))
    }

    /// Back along his own trail, since a chase can take him round a corner the straight line would cut. Where something
    /// solid now stands across it he goes round it to the next place of the trail, and where nothing goes round he has no
    /// way back and is not gone.
    fn walk_back(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        px: f64,
    ) -> bool {
        if !self.trail.is_empty() {
            let mover = mover_for(core.row());
            let world: &dyn WorldMap = &*around.on.ground;
            self.trail.reverse();
            let walked = around
                .ways
                .walk(world, core.place(), &self.trail, px, mover);
            if walked.heading != Vec2::ZERO {
                core.turn_to(walked.heading);
            }
            core.arrive_at(walked.at);
            core.cover(walked.travelled);
            self.trail = walked.left;
            self.trail.reverse();
            if let Some(next) = self.trail.last().filter(|_| walked.stopped) {
                let round = around.ways.path(
                    world,
                    &PathAsk {
                        from: core.place(),
                        to: *next,
                        mover,
                        avoid: CellRect::default(),
                        inner: CellRect::default(),
                        near: 0.0,
                    },
                );
                match round.split_last() {
                    // It ends at the trail's place itself; the rest goes on the trail's end, the nearest last.
                    Some((_, before)) => self.trail.extend(before.iter().rev()),
                    None => {
                        self.trail.clear();
                        return false;
                    }
                }
            }
            if self.trail.len() <= AT_HIS_DOOR
                && let Some(door) = self.vehicle
            {
                around.to_others.push((door, EventWord::OpenTheDoor));
            }
            if !self.trail.is_empty() {
                return true;
            }
        }
        core.go_to(EventPhase::Gone);
        false
    }

    fn save(&self, core: &dyn EventState) -> Option<Json> {
        let ago = self.stopped_her_at.map(|at| core.age() - at);
        Some(record([
            (
                "trail",
                Json::List(self.trail.iter().map(|at| place(*at)).collect()),
            ),
            ("stopped_ago", Json::Number(ago.unwrap_or(f64::INFINITY))),
        ]))
    }
    fn restore(&mut self, state: &Json, core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        let trail = state.get("trail").and_then(Json::as_list);
        self.trail = trail
            .unwrap_or_default()
            .iter()
            .filter_map(as_place)
            .collect();
        self.stopped_her_at = number(state, "stopped_ago")
            .filter(|ago| *ago != f64::INFINITY)
            .map(|ago| core.age() - ago);
    }
}

#[cfg(test)]
mod tests;
