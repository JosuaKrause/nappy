//! What stands on her way because she walks it: what the day left her walk to place, what a unit drawn since hands it, and
//! what a marble of her route names; not the house that burns, which `burning_front.rs` lights. Once she has walked for a while and is away from home, a look a second gives each its
//! place ahead of her, and one she has turned away from another.
//!
//! Replaces `site_what_is_on_her_way()` of `src/events/simulation/event_director.gd` and of
//! `src/events/simulation/events_ahead.gd`.

use super::siting::{Siting, ToLay};
use base::{Vec2, compass, run_trace};
use facts::{EventPlan, PlanId};
use ports::{AroundHer, DaysPlans};
use rows::{EventDef, event_rules};
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// How long she has to have walked today, in seconds, and how far from home she is, in px.
const AFTER: f64 = 18.0;
pub(super) const BEYOND_HOME: f64 = 400.0;
/// How often she is looked at, in seconds of walking.
const LOOKS_EVERY: f64 = 1.0;
/// How long a place is behind her before it is given up for another, and how far round she has to have turned: the cosine
/// between her way and the way to it.
const TURNED_AWAY_FOR: f64 = 3.0;
const BEHIND: f64 = -0.5;

/// One thing that is to stand on her way.
#[derive(Clone, Debug)]
struct Waiting {
    it: ToLay,
    is_just_ahead: bool,
    /// How long its place has been behind her.
    behind_her_for: f64,
}

/// See the module.
#[derive(Clone, Debug, Default)]
pub(super) struct OnHerWay {
    waiting: Vec<Waiting>,
    walked: f64,
    since_the_last_look: f64,
}

/// Something laid in a look, and whether it came onto the day's list by it.
struct Laid {
    id: PlanId,
    is_new: bool,
}

impl OnHerWay {
    pub(super) fn of_the_day(plans: &dyn DaysPlans) -> Self {
        let mut on_her_way = Self::default();
        for id in plans.ids() {
            let plan = plans.plan(*id);
            if plan.is_sited_from_her_walk()
                && !plan.is_a_set_piece_on_her_way()
                && !plan.is_placed()
            {
                on_her_way.owe(*id);
            }
        }
        on_her_way
    }

    /// The rows of what waits, whose ground is read before the walk begins.
    pub(super) fn rows(&self, plans: &dyn DaysPlans) -> Vec<Rc<EventDef>> {
        let waiting = self.waiting.iter();
        waiting
            .map(|waiting| plan_of(&waiting.it, plans).row().clone())
            .collect()
    }

    /// A plan of the day's list that has no place yet.
    pub(super) fn owe(&mut self, id: PlanId) {
        self.wait_for(ToLay::Listed(id), false);
    }

    /// A row a marble of her route names. Its plan comes onto the day's list with its first place.
    pub(super) fn owe_from_her_route(&mut self, row: &Rc<EventDef>, is_just_ahead: bool) {
        let plan = EventPlan::new(row, Vec2::INF, &[]);
        self.wait_for(ToLay::New(Box::new(plan)), is_just_ahead);
    }

    fn wait_for(&mut self, it: ToLay, is_just_ahead: bool) {
        self.waiting.push(Waiting {
            it,
            is_just_ahead,
            behind_her_for: 0.0,
        });
    }

    /// One step. `siting` is `None` on a day whose walk lays nothing.
    pub(super) fn step(
        &mut self,
        delta: f64,
        siting: Option<&mut Siting>,
        around: &mut AroundHer<'_>,
    ) {
        self.forget_what_was_real(&*around.on.plans);
        if !super::is_under_way(around) {
            return;
        }
        self.walked += delta;
        let Some(siting) = siting.filter(|_| !self.waiting.is_empty()) else {
            return;
        };
        self.since_the_last_look += delta;
        if self.walked < AFTER || self.since_the_last_look < LOOKS_EVERY {
            return;
        }
        let elapsed = std::mem::take(&mut self.since_the_last_look);
        let at = around.her.place;
        let is_away = around
            .on
            .ground
            .city()
            .is_some_and(|city| at.distance_to(city.map.home_world_position()) >= BEYOND_HOME);
        if !is_away {
            return;
        }
        for laid in self.look(elapsed, siting, around) {
            put_down(&laid, around);
        }
    }

    fn look(&mut self, elapsed: f64, siting: &mut Siting, around: &mut AroundHer<'_>) -> Vec<Laid> {
        let (at, velocity) = (around.her.place, around.her.velocity);
        let heading = velocity / velocity.length();
        let mut laid = Vec::new();
        siting.begin_look(at, heading);
        for line in 0..self.waiting.len() {
            let has_a_place = place_of(&self.waiting[line].it, &*around.on.plans).is_some();
            let is_left_alone = if has_a_place {
                !self.is_given_up(line, heading, elapsed, around)
            } else {
                self.waits_its_turn(line, &*around.on.plans)
            };
            if is_left_alone {
                continue;
            }
            let waiting = &mut self.waiting[line];
            let place = if waiting.is_just_ahead {
                siting.lay_just_ahead(&waiting.it, around)
            } else {
                siting.lay_ahead(&waiting.it, around)
            };
            let Some(id) = place else { continue };
            waiting.behind_her_for = 0.0;
            let is_new = matches!(waiting.it, ToLay::New(_));
            waiting.it = ToLay::Listed(id);
            laid.push(Laid { id, is_new });
        }
        siting.end_look();
        laid
    }

    /// One crew of a row at a time: the next waits until the one with a place is real.
    fn waits_its_turn(&self, line: usize, plans: &dyn DaysPlans) -> bool {
        let plan = plan_of(&self.waiting[line].it, plans);
        self.waiting.iter().enumerate().any(|(other, waiting)| {
            other != line
                && plan_of(&waiting.it, plans).is_the_same_row_as(plan)
                && place_of(&waiting.it, plans).is_some()
        })
    }

    /// Whether its place has been behind her for long enough.
    fn is_given_up(
        &mut self,
        line: usize,
        heading: Vec2,
        elapsed: f64,
        around: &AroundHer<'_>,
    ) -> bool {
        let at = around.her.place;
        let Some(place) = place_of(&self.waiting[line].it, &*around.on.plans) else {
            return false;
        };
        let toward = place - at;
        let is_still_ahead = toward.length_squared() < 1.0
            || (toward.normalized().dot(heading) > BEHIND
                && around
                    .routes
                    .is_none_or(|routes| routes.is_ahead(at, heading, place)));
        let waiting = &mut self.waiting[line];
        if is_still_ahead {
            waiting.behind_her_for = 0.0;
            return false;
        }
        waiting.behind_her_for += elapsed;
        waiting.behind_her_for >= TURNED_AWAY_FOR
    }

    /// One she has come near is an event like any other from then on.
    fn forget_what_was_real(&mut self, plans: &dyn DaysPlans) {
        self.waiting.retain(|waiting| match waiting.it {
            ToLay::Listed(id) => {
                let today = plans.today(id);
                !today.has_been_in_the_world() && !today.is_spent()
            }
            ToLay::New(_) => true,
        });
    }
}

fn plan_of<'a>(it: &'a ToLay, plans: &'a dyn DaysPlans) -> &'a EventPlan {
    match it {
        ToLay::Listed(id) => plans.plan(*id),
        ToLay::New(plan) => plan,
    }
}

fn place_of(it: &ToLay, plans: &dyn DaysPlans) -> Option<Vec2> {
    let plan = plan_of(it, plans);
    plan.is_placed().then(|| plan.placed_at())
}

/// Its ground is taken, and the log says where, since no seed does: her walk chose it.
fn put_down(laid: &Laid, around: &mut AroundHer<'_>) {
    let plan = around.on.plans.plan(laid.id);
    if laid.is_new && plan.is_a_mast() || !plan.mast_id().is_empty() {
        name_the_mast(laid.id, around);
    }
    if laid.is_new {
        around.on.take_the_ground_of(laid.id);
    } else {
        around.events.move_the_body(&mut around.on, laid.id);
    }
    let plan = around.on.plans.plan(laid.id);
    let world = &*around.on.ground;
    let (at, place) = (around.her.place, plan.placed_at());
    let text = format!(
        "{} is {} {:.0}px ahead of her at {}, {} of where she is at {}",
        plan.row_id(),
        if laid.is_new {
            "put on her route"
        } else {
            "sited"
        },
        place.distance_to(at),
        run_trace::tile(world.world_to_tile(place)),
        compass::heading_name(around.her.velocity.normalized()),
        run_trace::tile(world.world_to_tile(at)),
    );
    around.trace.note("ahead", text);
}

/// A mast is named by its foot, so one that is moved before anybody saw it is named anew.
pub(super) fn name_the_mast(id: PlanId, around: &mut AroundHer<'_>) {
    let name = event_rules::added_mast_id(around.on.plans.plan(id).placed_at());
    around.on.plans.plan_mut(id).stand_as_a_mast(&name);
}
