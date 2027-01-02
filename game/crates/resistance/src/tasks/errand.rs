//! **The errands to somebody in the street**: the note for a man shouting on day 6, the package at a delivery van's drop
//! on day 7. One of them is set down near the mark; where any of his kind will do, the one she comes within reach of is
//! the one she hands it to.

use super::arrow::{Arrow, Target};
use super::contact::{self, Touch};
use super::look_alikes::LookAlikes;
use super::{Lent, OnOffer, REACH, Task, near, way};
use base::{Vec2, words};
use facts::EventId;
use ports::{EventWord, Spawn};
use rows::resistance_steps::Step;

/// How long he goes on shouting once he has the note, in seconds.
const LINGERS_FOR: f64 = 2.5;

#[derive(Default)]
pub(super) struct Errand {
    /// Where any of his kind will do: those it may be, and which of them the arrow points at.
    alike: Option<LookAlikes>,
    arrow: Arrow,
    /// Who has the note, and how long he stays yet, in seconds.
    lingering: Option<(EventId, f64)>,
}

impl Task for Errand {
    fn place(&mut self, step: &Step, mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        let row = lent.around.rows.by_id(step.task_event_id)?;
        let candidates = near::tiles_of(lent.around, &step.placement);
        let ground = 
            way::openly_first(|by| near::pick_near(&candidates, &row, mark, by, lent))?;
        let around = &mut *lent.around;
        around.reach.keep_a_way_to(None);
        let at = around.on.ground.tile_to_world(ground);
        let facing = facts::unplanned_heading(&*around.on.ground, &row, at);
        let rider = around
            .events
            .spawn(&mut around.on, &Spawn::at(&row, at, facing));
        let at = contact::there(around, rider).map_or(at, |event| event.place);
        let mut offer = OnOffer::of_a_place(step.clone(), at, ground, Touch::Near, REACH);
        offer.rider = Some(rider);
        if !step.is_one_place {
            self.alike = Some(LookAlikes::of(step, rider));
            self.arrow = Arrow::at(Target::Event(rider));
        }
        Some(offer)
    }

    fn step(&mut self, delta: f64, offer: &mut OnOffer, lent: &mut Lent<'_, '_, '_>) {
        if let Some(alike) = &mut self.alike {
            alike.follow_her(offer, lent);
            self.arrow.choose_in_time(delta, alike, lent);
            self.arrow.sweep_on(alike, lent);
        }
    }

    fn arrow(&self) -> Option<EventId> {
        self.arrow.event()
    }

    fn done(&mut self, offer: &OnOffer, lent: &mut Lent<'_, '_, '_>) {
        if !offer.step.lingers_after_handover {
            return;
        }
        if let Some(rider) = offer.rider {
            self.lingering = Some((rider, LINGERS_FOR));
            let seconds = words::fixed(LINGERS_FOR, 1);
            let line = format!("he took it; keeps shouting for {seconds}s before he leaves");
            lent.around.trace.note("contact", line);
        }
    }

    fn after(&mut self, delta: f64, lent: &mut Lent<'_, '_, '_>) {
        let around = &mut *lent.around;
        let Some((rider, left)) = self.lingering else {
            return;
        };
        if contact::there(around, rider).is_none() {
            self.lingering = None;
            return;
        }
        let left = left - delta;
        if left > 0.0 {
            self.lingering = Some((rider, left));
            return;
        }
        self.lingering = None;
        let her = Some(around.her);
        let leave = EventWord::LeaveForACompletedTask;
        around.events.tell(&mut around.on, her, rider, leave);
        let line = "he stops shouting and leaves".to_owned();
        around.trace.note("contact", line);
    }
}

#[cfg(test)]
mod tests;
