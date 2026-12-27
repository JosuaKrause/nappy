//! Whether a way is clear for a thing she is sent: off the ground of the day's doors, and beside nothing that keeps its
//! field to itself. Asked before it is sent, and by the event itself at each corner it comes to.
//!
//! Replaces `clear_to_send()` and `clear_to_go_on()` of `src/events/simulation/event_director.gd` and
//! `src/events/simulation/nearby_plans.gd`.

use base::{Rect, Vec2, floats, polygons, tuning};
use facts::{EventPlan, PlanId};
use ports::{DaysPlans, GoesOnBy, MayGoOn, WhatStands};
use rows::EventDef;
use rows::event_rules::EVENT_SPACING_ANY;
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// How far round her a sweep reads the plans ahead. A way that leaves it is judged among all of them.
const SWEEP_ROOM: f64 = 2000.0;

/// The doors of the day: a thing sent keeps clear of each by its own field and the gap a checkpoint keeps to events.
#[derive(Clone, Debug, Default)]
pub(super) struct ClearWays {
    doors: Vec<Vec2>,
}

/// The plans round her, read once for a question that is asked at every half tile she could walk. While a sweep is under
/// way nothing is laid, so what was read holds.
#[derive(Clone, Debug)]
pub(super) struct Sweep {
    room: Rect,
    near: Vec<PlanId>,
}

/// What a way is asked of: the doors, and the plans of a sweep where one is under way.
#[derive(Clone, Copy)]
pub(super) struct Clear<'a> {
    ways: &'a ClearWays,
    sweep: Option<&'a Sweep>,
}

impl ClearWays {
    pub(super) fn of_the_day(plans: &dyn DaysPlans) -> Self {
        let doors = plans.ids().iter().map(|id| plans.plan(*id));
        let doors = doors.filter(|plan| plan.is_door() && plan.is_placed());
        Self {
            doors: doors.map(EventPlan::placed_at).collect(),
        }
    }

    pub(super) fn has_doors(&self) -> bool {
        !self.doors.is_empty()
    }

    pub(super) fn among_all(&self) -> Clear<'_> {
        Clear {
            ways: self,
            sweep: None,
        }
    }

    pub(super) fn among<'a>(&'a self, sweep: &'a Sweep) -> Clear<'a> {
        Clear {
            ways: self,
            sweep: Some(sweep),
        }
    }

    fn keeps_off_the_doors(&self, path: &[Vec2], reach: f64) -> bool {
        let limit = tuning::CHECKPOINT_EVENT_GAP + reach;
        self.doors
            .iter()
            .all(|door| distance_to_way(*door, path) >= limit)
    }
}

impl Sweep {
    pub(super) fn round(her: Vec2, plans: &dyn DaysPlans) -> Self {
        let room = Rect::at(her, Vec2::ZERO).grow(SWEEP_ROOM);
        let all = standing(plans);
        let among: Vec<&EventPlan> = all.iter().map(|id| plans.plan(*id)).collect();
        let near = ports::plans_near(room, EVENT_SPACING_ANY, &among);
        Self {
            room,
            near: near
                .into_iter()
                .filter_map(|line| all.get(line).copied())
                .collect(),
        }
    }
}

impl Clear<'_> {
    /// Whether the row may be sent down `path`: past no door too near, and, for one sent ahead of her, created beside
    /// nothing and through nothing's own field.
    pub(super) fn to_send(self, path: &[Vec2], row: &Rc<EventDef>, plans: &dyn DaysPlans) -> bool {
        let Some(start) = path.first().copied() else {
            return false;
        };
        self.ways.keeps_off_the_doors(path, row.field_reach())
            && (!row.is_sent_ahead()
                || self.meets_nothing(path, row, plans, |plan| {
                    plan.distance_from(start) < EVENT_SPACING_ANY
                }))
    }

    /// Whether it may go on down `path`, which starts where it already is: what stands beside it no longer counts.
    pub(super) fn to_go_on(self, path: &[Vec2], row: &Rc<EventDef>, plans: &dyn DaysPlans) -> bool {
        !path.is_empty()
            && self.ways.keeps_off_the_doors(path, row.field_reach())
            && self.meets_nothing(path, row, plans, |_| false)
    }

    fn meets_nothing(
        self,
        path: &[Vec2],
        row: &Rc<EventDef>,
        plans: &dyn DaysPlans,
        stands_too_near: impl Fn(&EventPlan) -> bool,
    ) -> bool {
        let ground = box_round(path);
        let read = self.sweep.filter(|sweep| sweep.room.encloses(ground));
        let among: Vec<&EventPlan> = match read {
            Some(sweep) => sweep.near.iter().map(|id| plans.plan(*id)).collect(),
            None => standing(plans).iter().map(|id| plans.plan(*id)).collect(),
        };
        let near = ports::plans_near(ground, EVENT_SPACING_ANY, &among);
        if near.is_empty() {
            return true;
        }
        let sent = EventPlan::new(row, path.first().copied().unwrap_or(Vec2::INF), path);
        near.into_iter()
            .filter_map(|line| among.get(line))
            .all(|plan| {
                !stands_too_near(plan)
                    && !(plan.keeps_its_field_clear() && sent.gap_to(plan) < plan.field_reach())
            })
    }
}

impl MayGoOn for Clear<'_> {
    fn may_take(
        &self,
        on: WhatStands<'_>,
        rule: GoesOnBy,
        row: &Rc<EventDef>,
        leg: &[Vec2],
    ) -> bool {
        match rule {
            GoesOnBy::ItsRouteAlone => false,
            GoesOnBy::AnyWay => true,
            GoesOnBy::TheDaysRule => self.to_go_on(leg, row, on.plans),
        }
    }
}

fn standing(plans: &dyn DaysPlans) -> Vec<PlanId> {
    let stands = |id: &PlanId| plans.plan(*id).is_placed() && !plans.today(*id).is_spent();
    plans.ids().iter().copied().filter(stands).collect()
}

fn distance_to_way(door: Vec2, path: &[Vec2]) -> f64 {
    if let [only] = path {
        return door.distance_to(*only);
    }
    path.windows(2).fold(f64::INFINITY, |best, leg| {
        floats::minf(
            best,
            door.distance_to(polygons::closest_on_segment(door, leg[0], leg[1])),
        )
    })
}

fn box_round(path: &[Vec2]) -> Rect {
    let first = path.first().copied().unwrap_or_default();
    let (mut low, mut high) = (first, first);
    for point in path {
        low = Vec2::new(
            floats::minf(low.x(), point.x()),
            floats::minf(low.y(), point.y()),
        );
        high = Vec2::new(
            floats::maxf(high.x(), point.x()),
            floats::maxf(high.y(), point.y()),
        );
    }
    Rect::at(low, high - low)
}
