//! What joins the day's plan and its live events. Replaces `src/events/simulation/event_streaming.gd` and
//! `src/events/model/plans_within_reach.gd`.
//!
//! The day follows from its seed whatever her path, and an event **waits** for her: a plan comes into the world as she comes
//! near it and leaves it as she goes, keeping what it was in the middle of. A plan that comes again does so on its own
//! clock, and one that is over is spent for the day.

use super::around::AroundTheEvents;
use super::living::Living;
use base::{Vec2, tuning};
use facts::{BodyOwner, BodyStance, EventId, EventSave, PlanId, Standing};
use ports::{
    ChargeEnd, DaysPlans, EventPhase, EventWord, GroundAndPlans, LiveEvents, Spawn, Told,
    obstruct_with,
};

/// When a planned event is in the world.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum StreamsBy {
    /// While she is within so many px of it, and a stretch further before it goes again.
    HowNearSheIs(f64),
    /// The whole day at once, as in the escape's building.
    AllAtOnce,
}

impl StreamsBy {
    /// How near she has to be, without end for a day that is there at once.
    pub fn radius(self) -> f64 {
        match self {
            Self::HowNearSheIs(px) => px,
            Self::AllAtOnce => f64::INFINITY,
        }
    }
}

/// What streaming keeps of one plan that has been in the world or that comes again.
#[derive(Clone, Copy, Debug, Default)]
pub struct Streamed {
    pub(super) live: Option<EventId>,
    /// Seconds until it comes next, for one that comes again.
    comes_in: f64,
    /// Seconds the first one, due while she stood on ground its plan stays off, still waits once she has left it.
    waits_off_it: f64,
}

/// How far she walks before the plans near her are looked for among all again.
const NEAR_FOR: f64 = 128.0;
/// Room for what a distance of 32 bits is off.
const ROUNDING: f64 = 1.0;

/// The plans near enough to her to be asked at every step, in the day's order. The day holds several hundred, and only
/// these are asked; those laid since are looked at as they come.
#[derive(Clone, Debug, Default)]
pub struct Reach {
    picked: Vec<PlanId>,
    /// From where they were picked, how far, and how many plans had been looked at.
    from: Option<Vec2>,
    radius: f64,
    looked_at: usize,
}

impl Reach {
    /// What was picked holds no more: a plan has moved, or is in the world without her near it.
    pub fn pick_again(&mut self) {
        self.from = None;
    }

    /// Keeps one that is in the world among those that are asked.
    fn hold(&mut self, plan: PlanId) {
        if !self.picked.contains(&plan) {
            self.pick_again();
        }
    }

    fn pick(&mut self, at: Vec2, radius: f64, plans: &dyn DaysPlans) {
        let all = plans.ids();
        let from = match self.from {
            Some(from)
                if radius == self.radius
                    && all.len() >= self.looked_at
                    && from.distance_squared_to(at) <= NEAR_FOR * NEAR_FOR =>
            {
                from
            }
            _ => {
                self.picked.clear();
                self.looked_at = 0;
                self.radius = radius;
                self.from = Some(at);
                at
            }
        };
        let within = radius + NEAR_FOR + ROUNDING;
        for id in all.iter().skip(self.looked_at) {
            let today = plans.today(*id);
            if today.is_in_the_world()
                || today.streaming_distance_from(plans.plan(*id), from) <= within
            {
                self.picked.push(*id);
            }
        }
        self.looked_at = all.len();
    }
}

impl Living {
    /// How plans come into the world. [`StreamsBy::AllAtOnce`] for a world she does not walk about in.
    pub fn stream_by(&mut self, by: StreamsBy) {
        self.streams_by = by;
    }

    pub fn stream_radius(&self) -> f64 {
        self.streams_by.radius()
    }

    pub(super) fn advance_the_broadcast(&mut self, delta: f64) {
        self.broadcast += delta;
    }

    /// What is over leaves, what it leaves behind joins at the end, and what comes again comes.
    pub(super) fn repeats(&mut self, delta: f64, around: &mut AroundTheEvents<'_>) {
        let her = around.she_is_here.then_some(around.her.place);
        self.retire_the_gone(&mut around.on());
        self.bring_back_what_repeats(delta, her, &mut around.on());
    }

    fn retire_the_gone(&mut self, on: &mut GroundAndPlans<'_>) {
        let walked = self.begin_a_walk();
        for &id in &walked {
            self.successor_of(on, id);
            let is_gone =
                LiveEvents::now(&self.live, id).is_some_and(|now| now.phase == EventPhase::Gone);
            if is_gone {
                self.spend_the_plan_of(on, id);
                self.take_out(on, id);
            }
        }
        self.has_walked(walked);
    }

    /// Its event is over, so walking back past the place does not start it anew; one that comes again waits for its time.
    fn spend_the_plan_of(&mut self, on: &mut GroundAndPlans<'_>, id: EventId) {
        let Some(plan) = self.plan_of.get(&id).copied() else {
            return;
        };
        if on.plans.plan(plan).repeats() {
            self.done_for_now(on, plan);
            return;
        }
        self.let_go_of_its_event(plan);
        let today = on.plans.today_mut(plan);
        let saved = today.saved().clone();
        today.leave_the_world(saved);
        today.spend();
        on.ground.release(BodyOwner::Plan(plan));
    }

    /// The plan has no live event from here on, though the event itself may stay.
    fn let_go_of_its_event(&mut self, plan: PlanId) {
        let held = self
            .streamed
            .get_mut(&plan)
            .and_then(|kept| kept.live.take());
        if let Some(id) = held {
            self.plan_of.erase(&id);
        }
    }

    /// Everything within reach of `at` comes into the world, and what is far out of it goes. The stretch between the two
    /// keeps a mother who paces on the edge from making an event anew at every turn, its warning never over.
    pub fn stream_around(&mut self, at: Vec2, on: &mut GroundAndPlans<'_>) {
        let radius = self.streams_by.radius();
        self.reach.pick(at, radius, &*on.plans);
        // By line, since each that comes in asks the list whether it is in it. Nothing in the walk picks anew.
        for line in 0..self.reach.picked.len() {
            let plan = self.reach.picked[line];
            let distance = on
                .plans
                .today(plan)
                .streaming_distance_from(on.plans.plan(plan), at);
            if distance == f64::INFINITY {
                continue;
            }
            let kept = self.streamed.get(&plan).copied().unwrap_or_default();
            // One that waits to come again comes by its clock and not by her.
            if kept.comes_in > 0.0 {
                continue;
            }
            match kept.live {
                None if distance <= radius => {
                    self.stream_in(on, plan);
                }
                Some(id)
                    if distance > radius + tuning::EVENT_STREAM_HYSTERESIS
                        && !on.plans.today(plan).is_kept_in_the_world()
                        && !self.could_be_watched(id, at) =>
                {
                    self.stream_out(on, plan);
                }
                None | Some(_) => {}
            }
        }
    }

    /// Whether she may be watching it: it may be near her though the way it was given lies far behind.
    fn could_be_watched(&self, id: EventId, at: Vec2) -> bool {
        LiveEvents::now(&self.live, id)
            .is_some_and(|now| now.place.distance_to(at) <= now.reach.out_of_sight)
    }

    /// The plan's event comes into the world as what it was in the middle of. One that is there already stays.
    pub(super) fn stream_in(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) -> EventId {
        if let Some(id) = self.streamed.get(&plan).and_then(|kept| kept.live) {
            return id;
        }
        let today = on.plans.today(plan);
        let is_the_first_time = !today.has_been_in_the_world() && !today.is_waiting_to_be_seen();
        let asked = Spawn::of_plan(on.plans.plan(plan));
        let id = self.create(on, &asked, is_the_first_time);
        let of_it = on.plans.plan(plan);
        if is_the_first_time && of_it.is_a_set_piece_on_her_way() {
            on.told.push(Told::OneShotSpent(of_it.row().id()));
        }
        // A mast's age is the day's own clock, so that masts met minutes apart speak in one beat.
        let is_a_mast = !of_it.mast_id().is_empty();
        let today = on.plans.today(plan);
        let is_silenced = today.is_silenced();
        let save = if is_a_mast {
            today.saved().at_age(self.broadcast)
        } else {
            today.saved().clone()
        };
        self.enters_as(on, plan, id, &save);
        if is_silenced && let Some(event) = self.live.get_mut(id) {
            event.hear(&EventWord::Silence, None, on);
        }
        id
    }

    fn enters_as(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        plan: PlanId,
        id: EventId,
        save: &EventSave,
    ) {
        let event = self.live.get_mut(id).expect("it was just made");
        event.restore(save, on);
        let now = event.now();
        on.plans.today_mut(plan).enter_the_world(Standing {
            at: now.place,
            facing: now.facing,
        });
        self.streamed
            .get_or_insert_with(plan, Streamed::default)
            .live = Some(id);
        self.plan_of.insert(id, plan);
        self.reach.hold(plan);
    }

    /// The plan's event leaves the world, and the plan keeps what it was in the middle of. **One on its way out is over**: it
    /// would otherwise stand again where it had just left, but for a guard who walks away from his barrier, which comes back
    /// as the barrier alone.
    pub(super) fn stream_out(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) {
        let Some(id) = self.streamed.get(&plan).and_then(|kept| kept.live) else {
            return;
        };
        let event = self.live.get(id).expect("a plan's event is in the list");
        let now = event.now();
        let is_over =
            now.phase == EventPhase::Leaving && !now.guard.is_some_and(|guard| guard.is_gone);
        let today = on.plans.today_mut(plan);
        today.leave_the_world(event.save());
        if is_over {
            today.spend();
            on.ground.release(BodyOwner::Plan(plan));
        }
        self.let_go_of_its_event(plan);
        self.take_out(on, id);
    }

    /// The day's plans that come again are found once, and each one's clock starts.
    pub fn find_what_repeats(&mut self, plans: &dyn DaysPlans) {
        self.repeating.clear();
        for id in plans.ids() {
            let plan = plans.plan(*id);
            if plan.repeats() {
                self.repeating.push(*id);
                self.streamed
                    .get_or_insert_with(*id, Streamed::default)
                    .comes_in = plan.first_comes_in();
            }
        }
    }

    fn bring_back_what_repeats(
        &mut self,
        delta: f64,
        her: Option<Vec2>,
        on: &mut GroundAndPlans<'_>,
    ) {
        for line in 0..self.repeating.len() {
            let id = self.repeating[line];
            if on.plans.today(id).is_spent() {
                continue;
            }
            // Its run is over as it sets off out of her sight, not as it is gone, which is later by as long as that takes.
            let is_over = self
                .streamed
                .get(&id)
                .and_then(|kept| kept.live)
                .is_some_and(|event| {
                    LiveEvents::now(&self.live, event)
                        .is_none_or(|now| now.phase >= EventPhase::Leaving)
                });
            if is_over {
                self.done_for_now(on, id);
            }
            let plan = on.plans.plan(id);
            // One a place sets off comes by what she does and has no clock.
            if plan.is_set_off_by_a_place() {
                continue;
            }
            let kept = self.streamed.get_or_insert_with(id, Streamed::default);
            kept.comes_in -= delta;
            if kept.live.is_some() || kept.comes_in > 0.0 {
                continue;
            }
            // The first one waits, its own clock running on, so that the one after it comes when it would have; a later one
            // is left out.
            if plan.comes_where_she_stands() && her.is_some_and(|her| plan.stays_off(her)) {
                if on.plans.today(id).has_been_in_the_world() {
                    kept.comes_in += plan.comes_again_every();
                } else {
                    kept.waits_off_it = plan.comes_after_it();
                }
                continue;
            }
            if kept.waits_off_it > 0.0 {
                kept.waits_off_it -= delta;
                continue;
            }
            kept.comes_in += plan.comes_again_every();
            if plan.comes_where_she_stands() {
                let Some(her) = her else {
                    // Nobody for its charge to stand on, and the bang goes off.
                    self.show_the_bang(plan.row(), on.told);
                    continue;
                };
                on.plans.plan_mut(id).came_at(her);
            }
            self.stream_in(on, id);
        }
    }

    /// Its event is done, and it will begin where every one of it begins. One that leaves walks on by itself.
    fn done_for_now(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId) {
        self.let_go_of_its_event(plan);
        on.ground.release(BodyOwner::Plan(plan));
        let arrives_aged = on.plans.plan(plan).arrives_aged();
        on.plans
            .today_mut(plan)
            .leave_the_world(EventSave::aged(arrives_aged));
    }

    /// Whether a plan a place sets off may come: it has a place, is not over for the day and has no event in the world.
    pub(super) fn waits_to_set_off(&self, plans: &dyn DaysPlans, plan: PlanId) -> bool {
        !plans.today(plan).is_spent()
            && plans.plan(plan).is_placed()
            && self
                .streamed
                .get(&plan)
                .is_none_or(|kept| kept.live.is_none())
    }

    /// What a place set off comes where its warning pointed, its telegraph spent, and what it leaves behind comes with it in
    /// this step: the ground was found out of her sight for both, and by the next step she may have walked on.
    pub(super) fn comes_from_its_place(
        &mut self,
        on: &mut GroundAndPlans<'_>,
        plan: PlanId,
    ) -> Option<EventId> {
        if !self.waits_to_set_off(&*on.plans, plan) {
            return None;
        }
        let of_it = on.plans.plan(plan);
        let today = on.plans.today(plan);
        let aged = of_it.row().age_when_warned();
        let asked = Spawn {
            was_warned: true,
            aged,
            ..Spawn::of_plan(of_it)
        };
        let is_the_first_time = !today.has_been_in_the_world();
        let id = self.create(on, &asked, is_the_first_time);
        self.enters_as(on, plan, id, &EventSave::aged(aged));
        self.successor_of(on, id);
        Some(id)
    }

    /// The last one of a plan that comes whenever she steps on its ground goes, so that a fresh one may start; one she could be
    /// watching stays.
    pub(super) fn let_the_last_go(&mut self, on: &mut GroundAndPlans<'_>, plan: PlanId, her: Vec2) {
        let Some(id) = self.streamed.get(&plan).and_then(|kept| kept.live) else {
            return;
        };
        if self.could_be_watched(id, her) {
            return;
        }
        self.charge_ends(id, ChargeEnd::Outlasted, on.told);
        self.done_for_now(on, plan);
        self.take_out(on, id);
    }

    /// Every mast is silent for the rest of the day, one she is far from as well. Answers how many there are.
    pub(super) fn silence_every_mast(&mut self, on: &mut GroundAndPlans<'_>) -> usize {
        let mut masts: Vec<String> = Vec::new();
        for line in 0..on.plans.ids().len() {
            let id = on.plans.ids()[line];
            let mast = on.plans.plan(id).mast_id();
            if mast.is_empty() {
                continue;
            }
            if masts.iter().all(|known| known != mast) {
                masts.push(mast.to_owned());
            }
            on.plans.today_mut(id).silence();
            let live = self.streamed.get(&id).and_then(|kept| kept.live);
            if let Some(event) = live.and_then(|live| self.live.get_mut(live)) {
                event.hear(&EventWord::Silence, None, on);
            }
        }
        masts.len()
    }

    /// The bodies of the day's plans as it begins are written on the ground, in the list's order. There is no car and no heap
    /// yet to give way.
    pub fn write_the_bodies(&self, on: &mut GroundAndPlans<'_>) {
        for line in 0..on.plans.ids().len() {
            let id = on.plans.ids()[line];
            let plan = on.plans.plan(id);
            if plan.is_placed() && plan.row().stands_as_a_fixed_body() {
                let stance = BodyStance::of_plan(&*on.ground, plan);
                obstruct_with(on.ground, BodyOwner::Plan(id), &stance);
            }
        }
    }

    pub(super) fn forget_the_plans(&mut self, plans: &mut dyn DaysPlans) {
        for id in plans.ids().to_vec() {
            let today = plans.today_mut(id);
            let saved = today.saved().clone();
            today.leave_the_world(saved);
        }
        self.streamed.clear();
        self.plan_of.clear();
        self.reach.pick_again();
        self.repeating.clear();
        self.broadcast = 0.0;
    }
}
