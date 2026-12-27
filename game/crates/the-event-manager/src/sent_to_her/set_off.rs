//! What waits at a place and sets off as she comes to it: an explosion on the way out of the city, the masked man on the
//! stairs. Its badge goes up first, and only while all it will draw is out of her sight.
//!
//! Replaces `src/events/simulation/set_off_watch.gd` and the list of `src/events/model/walk_events.gd` it goes through.

use super::down_her_line;
use base::{OrderedMap, Vec2, floats, tuning};
use facts::PlanId;
use ports::{AroundHer, Comes, ComesBy, DaysPlans, Sight, StartAsk, StartRule, Warned, WarnedBy};
use rows::{EventDef, event_boxes};

#[cfg(test)]
mod tests;

/// See the module.
#[derive(Clone, Debug, Default)]
pub(super) struct SetOff {
    /// The plans that are set off by a place, out of the first `looked_at` of the day's list.
    waiting: Vec<PlanId>,
    looked_at: usize,
    /// Those whose badge is up.
    warned: Vec<PlanId>,
    /// How near she has to come to each, worked out once.
    how_near: OrderedMap<PlanId, f64>,
    was: Option<Vec2>,
}

impl SetOff {
    pub(super) fn step(&mut self, around: &mut AroundHer<'_>) {
        self.catch_up(&*around.on.plans);
        let here = around.her.place;
        for id in self.waiting.clone() {
            if self.warned.contains(&id) {
                continue;
            }
            let plan = around.on.plans.plan(id);
            if plan.comes_whenever_she_steps_on_it() {
                let has_stepped = self.was.is_some_and(|was| {
                    was.distance_to(here) <= tuning::TILE_SIZE as f64
                        && plan.is_stepped_onto(was, here)
                });
                if !has_stepped {
                    continue;
                }
                around.events.let_go_of_the_last(&mut around.on, id, here);
            } else if here.distance_to(plan.placed_at()) > self.how_near(id, around) {
                continue;
            }
            if around.events.may_set_off(&*around.on.plans, id) {
                self.warn_of(id, here, around);
            }
        }
        self.was = Some(here);
    }

    /// The badge has run: it sets off from where it waits, unless that is in her sight by now.
    pub(super) fn comes(&mut self, id: PlanId, around: &mut AroundHer<'_>) -> Comes {
        let plan = around.on.plans.plan(id);
        if !is_out_of_sight(plan.row(), plan.placed_at(), 0.0, around) {
            return Comes::NotYet;
        }
        self.is_free_again(id);
        match around.events.set_off(&mut around.on, id) {
            Some(event) => Comes::Came(vec![event]),
            None => Comes::Never,
        }
    }

    /// Its badge is down, so it may be warned of again.
    pub(super) fn is_free_again(&mut self, id: PlanId) {
        self.warned.retain(|warned| *warned != id);
    }

    fn warn_of(&mut self, id: PlanId, here: Vec2, around: &mut AroundHer<'_>) {
        let plan = around.on.plans.plan(id);
        let (row, start) = (plan.row().clone(), plan.placed_at());
        // One that comes all at once has no notice but its badge, so her running for the whole of it must not bring the
        // place into her sight.
        if !is_out_of_sight(&row, start, comes_nearer_meanwhile(&row), around) {
            return;
        }
        let row = super::as_warned(&row);
        around.warnings.put_up(Warned {
            logged_name: row.id().to_owned(),
            row,
            is_the_pelican: false,
            by: WarnedBy::Sender,
            way: ComesBy::SetsOff(id),
            place: start,
            her: here,
            along: None,
        });
        self.warned.push(id);
    }

    fn how_near(&mut self, id: PlanId, around: &AroundHer<'_>) -> f64 {
        *self.how_near.get_or_insert_with(id, || {
            works_out_how_near(around.on.plans.plan(id).row(), around)
        })
    }

    /// Plans join the day's list as it goes on and leave it never.
    fn catch_up(&mut self, plans: &dyn DaysPlans) {
        let ids = plans.ids();
        let new = ids.get(self.looked_at..).unwrap_or_default();
        self.waiting.extend(
            new.iter()
                .copied()
                .filter(|id| plans.plan(*id).is_set_off_by_a_place()),
        );
        self.looked_at = ids.len();
    }
}

fn works_out_how_near(row: &EventDef, around: &AroundHer<'_>) -> f64 {
    if !row.comes_all_at_once() {
        return row.sets_off_within();
    }
    let drawn = event_boxes::footprint_of(around.sizes, row);
    let (one, other) = (drawn.position.abs(), drawn.end().abs());
    let reaches = Vec2::new(
        floats::maxf(one.x(), other.x()),
        floats::maxf(one.y(), other.y()),
    );
    floats::maxf(
        row.sets_off_within(),
        tuning::OUT_OF_SIGHT + comes_nearer_meanwhile(row) + reaches.length(),
    )
}

fn comes_nearer_meanwhile(row: &EventDef) -> f64 {
    if row.comes_all_at_once() {
        down_her_line::reach_with_the_growth(row)
    } else {
        0.0
    }
}

fn is_out_of_sight(row: &EventDef, at: Vec2, margin: f64, around: &AroundHer<'_>) -> bool {
    let sight = Sight {
        world: &*around.on.ground,
        view: around.view,
    };
    let asked = StartAsk {
        her: around.her.place,
        drawing: event_boxes::arriving_footprint_of(around.sizes, row).grow(margin),
        mover: None,
        in_sight: true,
    };
    around
        .starts
        .allows(sight, &[StartRule::OutOfSight], &asked, at)
}
