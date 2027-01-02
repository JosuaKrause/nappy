//! **The things of one kind that answer a task alike**: any man shouting takes the note, any roadblock is the one. The one
//! she comes within touch of is the one the task is done at, and the red arrow has all of them to choose among.

use super::arrow::{Place, PointedAt, Target};
use super::{Lent, OnOffer, REACH, contact};
use base::{Vec2, tuning};
use facts::EventId;
use ports::{EventNow, WayOnFoot, goal_of};
use rows::resistance_steps::Step;

pub(super) struct LookAlikes {
    row: &'static str,
    /// The step's number, for the log.
    index: i64,
    /// The one the task rides on.
    rider: EventId,
}

impl LookAlikes {
    pub(super) fn of(step: &Step, rider: EventId) -> Self {
        Self {
            row: step.task_event_id,
            index: step.index,
            rider,
        }
    }

    /// The task rides on the nearest of its kind within reach of her, once a way to where she stands is confirmed.
    pub(super) fn follow_her(&mut self, offer: &mut OnOffer, lent: &mut Lent<'_, '_, '_>) {
        let around = &mut *lent.around;
        let her = around.her.place;
        let mut best = None;
        let mut best_far = f64::INFINITY;
        for &id in around.events.ids() {
            let Some(event) = contact::there(around, id) else {
                continue;
            };
            if event.row.id() != self.row {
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
            // She stands there, however she came.
            .lead_to(
                stands,
                WayOnFoot::AlongARoad,
                &mut |_| true,
                around,
                lent.task.confirms,
            )
        {
            return;
        }
        offer.rider = Some(id);
        self.rider = id;
        offer.off_the_rider = Vec2::ZERO;
        offer.at = place;
        let index = offer.step.index;
        let line = format!("step {index} retargeted onto the nearest look-alike in reach");
        around.trace.note("contact", line);
    }
}

impl PointedAt for LookAlikes {
    /// Those an open way leads to, and all of them only where it leads to none.
    fn places(&self, lent: &mut Lent<'_, '_, '_>) -> Vec<Place> {
        let events = &*lent.around.events;
        let ids = events.ids().iter();
        let all = ids
            .filter_map(|&id| contact::there(lent.around, id))
            .filter(|event| event.row.id() == self.row)
            .map(place_of);
        let (mut open, others): (Vec<Place>, Vec<Place>) =
            all.partition(|place| an_open_way_leads_to(place, lent));
        if open.is_empty() {
            open = others;
        }
        open
    }

    fn own(&self) -> Option<Target> {
        Some(Target::Event(self.rider))
    }

    fn is_there(&self, target: Target, lent: &Lent<'_, '_, '_>) -> bool {
        matches!(target, Target::Event(id) if contact::there(lent.around, id).is_some())
    }

    /// The arrow alone goes there: the task stays on the one it rides on until she comes within touch of another.
    fn may_point_at(&mut self, _: &Place, _: &mut Lent<'_, '_, '_>) -> bool {
        true
    }

    fn index(&self) -> i64 {
        self.index
    }
}

/// One of them for the arrow. Beside any place of the beat it paces is beside it.
fn place_of(event: &EventNow) -> Place {
    let beat = if event.row.paces_a_beat() {
        event.ways.clone()
    } else {
        Vec::new()
    };
    Place {
        target: Target::Event(event.id),
        at: event.place,
        reach: touch_reach(event.row.solid_reach()),
        beat,
    }
}

/// Whether an open way leads to where a touch of it counts.
fn an_open_way_leads_to(place: &Place, lent: &Lent<'_, '_, '_>) -> bool {
    let (world, reach) = (&*lent.around.on.ground, &*lent.around.reach);
    let (_, tiles) = goal_of(world, 0, place.at, place.reach, &place.beat);
    tiles
        .into_iter()
        .any(|tile| reach.reaches(tile, WayOnFoot::Open))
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
