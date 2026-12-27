//! **The errands to somebody in the street**: the note for a man shouting on day 6, the package at a delivery van's drop
//! on day 7. One of them is set down near the mark; where any of his kind will do, the one she comes within reach of is
//! the one she hands it to.

use super::contact::{self, Touch};
use super::{Lent, OnOffer, REACH, Task, near};
use base::{Vec2, tuning, words};
use facts::EventId;
use ports::{AroundHer, EventWord, Spawn};
use rows::resistance_steps::Step;

/// How long he goes on shouting once he has the note, in seconds.
const LINGERS_FOR: f64 = 2.5;

#[derive(Default)]
pub(super) struct Errand {
    /// Who has the note, and how long he stays yet, in seconds.
    lingering: Option<(EventId, f64)>,
}

impl Task for Errand {
    fn place(&mut self, step: &Step, mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        let row = lent.around.rows.by_id(step.task_event_id)?;
        let candidates = near::tiles_of(lent.around, &step.placement);
        let ground = near::pick_near(&candidates, &row, mark, lent)?;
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
        Some(offer)
    }

    fn step(&mut self, offer: &mut OnOffer, lent: &mut Lent<'_, '_, '_>) {
        if !offer.step.is_one_place {
            follow_her_between_look_alikes(offer, lent);
        }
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

    fn after(&mut self, delta: f64, around: &mut AroundHer<'_>) {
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

/// The task rides on the nearest of its kind within reach of her, once a way to where she stands is confirmed.
pub(super) fn follow_her_between_look_alikes(offer: &mut OnOffer, lent: &mut Lent<'_, '_, '_>) {
    let around = &mut *lent.around;
    let her = around.her.place;
    let mut best = None;
    let mut best_far = f64::INFINITY;
    for &id in around.events.ids() {
        let Some(event) = contact::there(around, id) else {
            continue;
        };
        if event.row.id() != offer.step.task_event_id {
            continue;
        }
        let far = her.distance_to(event.place);
        if far > touch_reach(event.row.solid_reach()) || far >= best_far {
            continue;
        }
        best_far = far;
        best = Some((id, event.place));
    }
    let Some((id, place)) = best.filter(|&(id, _)| Some(id) != offer.rider) else {
        return;
    };
    let stands = around.on.ground.world_to_tile(her);
    if !lent
        .ways
        .lead_to(stands, &mut |_| true, around, lent.task.confirms)
    {
        return;
    }
    offer.rider = Some(id);
    offer.off_the_rider = Vec2::ZERO;
    offer.at = place;
    let index = offer.step.index;
    let line = format!("step {index} retargeted onto the nearest look-alike in reach");
    around.trace.note("contact", line);
}

/// How near its middle a thing of this solid reach is touched.
fn touch_reach(solid: f64) -> f64 {
    if solid > 0.0 {
        contact::body_reach(solid, REACH)
    } else {
        tuning::PLAYER_BODY_RADIUS + REACH
    }
}

#[cfg(test)]
mod tests;
