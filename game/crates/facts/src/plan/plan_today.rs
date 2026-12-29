//! What the walk makes of a plan: whether its event is in the world, is spent, was silenced, and what it was in the
//! middle of when it left.
//!
//! Replaces `src/events/model/event_plan.gd` for what changes while she walks, and `src/events/model/where_it_stands.gd`.
//! The plan itself (`EventPlan`) is what dawn decided and stays as it is but for a row the walk finds a place for; this
//! is kept beside it by the live events, one for each `PlanId`.

use crate::below::*;

/// Where the live event of a plan stands, noted by the live events each time it moves.
///
/// The old game keeps a handle to the event itself. Whether its *field* reaches a place is asked of the live events
/// (`ports`), since only they know how far it reaches now.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Standing {
    pub at: Vec2,
    pub facing: Vec2,
}

/// The state of one plan while its day is walked. It begins as the plan has it (`PlanToday::of()`), never empty: dawn
/// itself silences a mast and gives an event its age.
#[derive(Clone, Debug, PartialEq)]
pub struct PlanToday {
    /// Where its live event stands; none while it is not in the world.
    stands: Option<Standing>,
    /// Its live event is over and still in the world.
    event_is_over: bool,
    /// It ran its course, so coming back does not start it again.
    spent: bool,
    /// It stays in the world for the rest of the day wherever she walks.
    kept_in_the_world: bool,
    has_been_in_the_world: bool,
    /// It comes to pass only as she sees it: until then it leaves no scar and is not spent.
    waits_to_be_seen: bool,
    /// The resistance silenced it for the rest of the day.
    silenced: bool,
    /// What it was in the middle of when it was last taken out of the world.
    saved: EventSave,
}

impl PlanToday {
    /// The state `plan` begins its day in: silent where dawn silenced it, and its first instance as old as the plan says
    /// (`EventPlan::arrives_aged()`), which is what the old `arrive_aged()` puts into the save.
    pub fn of(plan: &EventPlan) -> Self {
        Self {
            stands: None,
            event_is_over: false,
            spent: false,
            kept_in_the_world: false,
            has_been_in_the_world: false,
            waits_to_be_seen: false,
            silenced: plan.is_silent_from_dawn(),
            saved: EventSave::aged(plan.arrives_aged()),
        }
    }

    /// Notes that its live event is over. The live events say it in the step it happens; `leave_the_world()` and
    /// `enter_the_world()` forget it.
    pub fn its_event_ended(&mut self) {
        self.event_is_over = true;
    }

    /// Notes where its live event stands after a step of its own.
    pub fn moved_to(&mut self, stands: Standing) {
        if self.is_in_the_world() {
            self.stands = Some(stands);
        }
    }

    /// True once the event has run its course, so walking back past it does not start it again.
    pub fn is_spent(&self) -> bool {
        self.spent
    }

    /// Spends this plan for the rest of the day (`is_spent()`): it is not streamed in again.
    pub fn spend(&mut self) {
        self.spent = true;
    }

    /// Whether this plan's instance is in the world now: its handle says there is a live event to ask
    /// (`WhereItStands.is_there()`).
    pub fn is_in_the_world(&self) -> bool {
        self.stands.is_some()
    }

    /// Whether this plan's instance has been in the world at least once, however long ago: what the director asks
    /// before it moves a plan, since a plan streamed in once has done what is done exactly once (a scar recorded, a
    /// block moved along its arc).
    pub fn has_been_in_the_world(&self) -> bool {
        self.has_been_in_the_world
    }

    /// From here on its instance comes to pass only as she sees it: a set piece that is put before her may still be put
    /// elsewhere while she has not, so what is done exactly once (its scar, the one-shot spent) waits for that.
    pub fn wait_to_be_seen(&mut self) {
        self.waits_to_be_seen = true;
    }

    /// She has seen it: what is done exactly once is done by whoever says so.
    pub fn has_come_to_pass(&mut self) {
        self.waits_to_be_seen = false;
    }

    pub fn is_waiting_to_be_seen(&self) -> bool {
        self.waits_to_be_seen
    }

    /// Tells the plan its instance has entered the world, standing where `where` says: streaming says it as it puts
    /// the instance there (`EventStreaming.stream_in()`).
    pub fn enter_the_world(&mut self, stands: Standing) {
        self.stands = Some(stands);
        self.event_is_over = false;
        self.has_been_in_the_world = true;
    }

    /// Keeps this plan's instance in the world for the rest of the day, wherever she walks: the streaming never
    /// takes it out (`is_kept_in_the_world()`).
    pub fn keep_in_the_world(&mut self) {
        self.kept_in_the_world = true;
    }

    /// Whether something asked for this plan's instance to stay in the world for the rest of the day
    /// (`keep_in_the_world()`), which streaming asks before it takes the instance away.
    pub fn is_kept_in_the_world(&self) -> bool {
        self.kept_in_the_world
    }

    /// What its instance was in the middle of when it was last streamed out (`leave_the_world()`).
    pub fn saved(&self) -> &EventSave {
        &self.saved
    }

    /// Tells the plan its instance has left the world carrying `save`: back to nowhere, the save kept for when it
    /// comes back. Streaming says it as it takes the instance away, and as it lets go of a finished one
    /// (`EventStreaming`).
    pub fn leave_the_world(&mut self, save: EventSave) {
        self.stands = None;
        self.event_is_over = false;
        self.saved = save;
    }

    /// Silences it for the rest of the day, so a mast silenced while out of reach is still silent the next time she
    /// comes near it.
    pub fn silence(&mut self) {
        self.silenced = true;
    }

    /// Whether something has silenced it today (`silence()`).
    pub fn is_silenced(&self) -> bool {
        self.silenced
    }

    /// Whether its live event is in the world and over (`EventInstance.is_gone()`), in the moment before streaming
    /// takes it off this plan; false while it is not in the world.
    pub fn its_event_is_gone(&self) -> bool {
        self.is_in_the_world() && self.event_is_over
    }

    /// Where this event stands now: its instance's position while it is in the world, where it stands as placed
    /// otherwise (`body_at()`).
    pub fn where_it_stands_now(&self, plan: &EventPlan) -> Vec2 {
        self.stands
            .map_or_else(|| plan.body_at(), |stands| stands.at)
    }

    /// Which way it faces now: its live event's facing while it is in the world (`EventInstance.facing_now()`), the
    /// way its siting decided (`faces()`) otherwise.
    pub fn faces_now(&self, plan: &EventPlan) -> Vec2 {
        self.stands
            .map_or_else(|| plan.faces(), |stands| stands.facing)
    }

    /// Whether it is a loudspeaker mast still speaking today: a mast's own plan (`mast_id()`, of a row that is a
    /// mast) that nothing has silenced (`silence()`).
    pub fn is_a_live_mast(&self, plan: &EventPlan) -> bool {
        !plan.mast_id().is_empty() && plan.is_a_mast() && !self.silenced
    }

    /// How far she is from this plan for the streaming's sake, `INF` for a plan streaming does not look at: one
    /// that is spent or not placed. It measures from where the plan was placed (`placed_at()`) for a plan that
    /// stands at one point, and to the nearest point of its route for one that walks, the number `distance_from()`
    /// answers for a route.
    pub fn streaming_distance_from(&self, plan: &EventPlan, at: Vec2) -> f64 {
        if self.spent
            || !plan.is_placed()
            || plan.is_set_off_by_a_place()
            || plan.comes_where_she_stands()
        {
            f64::INFINITY
        } else if plan.stands_still() {
            plan.placed_at().distance_to(at)
        } else {
            plan.distance_from(at)
        }
    }
}

#[cfg(test)]
mod tests;
