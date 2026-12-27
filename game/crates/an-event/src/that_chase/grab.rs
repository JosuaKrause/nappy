//! **The man a van lets out who takes a passer-by instead of coming for her.** Through the second his hand is up he stands
//! as the man who comes for her does, but that he looks at the one he is after. Then he runs at them, and the crowd gives
//! them up as he reaches them; or nobody is in his reach, or he reaches nobody in time, and he walks back alone as a man
//! who was shaken off does.
//!
//! **The one he looks at stays his**, seen or not and whoever stands nearer, until he has them, they are out of his reach
//! or his time is up. **Her running changes nothing, and he never chases, catches or stops her**: the pursuit leaves him
//! alone once his notice is over.
//!
//! Replaces `src/events/simulation/behaviours/event_grab.gd`.

use super::kept::{as_numbers, number, numbers, record};
use base::floats::minf;
use base::{Color, Json, Vec2, run_trace, words};
use facts::EventId;
use ports::{
    Ability, AbilityKind, AroundAnEvent, Begin, EventCore, EventNow, EventPhase, EventSeen,
    EventState, GroundAndPlans, HerNow, Told, WalkerId,
};
use rows::TakeSpec;

/// How far somebody he is after can have gone between two of his steps, in px: more than the fastest walker does.
const QUARRY_MOVES_WITHIN: f64 = 24.0;

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
enum Stage {
    /// He stands through his notice, and for the step that ends it.
    #[default]
    Waiting,
    Running,
    /// He holds somebody on the walk back to the door.
    Holding,
    /// He walks back with nobody.
    Over,
}
const STAGES: [Stage; 4] = [Stage::Waiting, Stage::Running, Stage::Holding, Stage::Over];

#[derive(Default)]
pub(super) struct Grab {
    stage: Stage,
    /// Where the one he is after stood in his last step. Not saved: he picks the nearest in her view again.
    quarry_at: Option<Vec2>,
    runs_for: f64,
    /// Whom he holds: where they stood, and their coat.
    holds: Option<(Vec2, Color)>,
    vehicle: Option<EventId>,
    /// The row of the van that let him out, for his one line in the log; nothing for one no van let out.
    vehicle_name: String,
}

/// Somebody of the crowd and where they stand.
type Quarry = (WalkerId, Vec2);

impl Grab {
    /// The one he was after a step ago, or else the nearest in her view, within his reach.
    fn the_one_he_is_after(
        &self,
        take: &TakeSpec,
        core: &dyn EventCore,
        around: &AroundAnEvent<'_>,
    ) -> Option<Quarry> {
        // There are walkers on a city's streets alone.
        let city = around.on.ground.city()?;
        let (here, reach) = (core.place(), take.grabs_within());
        let still = self.quarry_at.and_then(|at| {
            around
                .passers_by
                .walker_still_near(city, at, QUARRY_MOVES_WITHIN)
        });
        still
            .filter(|(_, at)| here.distance_to(*at) <= reach)
            .or_else(|| {
                around
                    .passers_by
                    .walker_near(city, here, reach, around.view.picture())
            })
    }

    /// With nobody in his reach he goes on looking the way he looked.
    fn look_at_the_one_he_is_after(
        &mut self,
        take: &TakeSpec,
        core: &mut dyn EventCore,
        around: &AroundAnEvent<'_>,
    ) {
        let quarry = self.the_one_he_is_after(take, core, around);
        self.quarry_at = quarry.map(|(_, at)| at);
        if let Some(at) = self.quarry_at.filter(|at| *at != core.place()) {
            core.turn_to((at - core.place()).normalized());
        }
    }

    fn grab(&mut self, who: WalkerId, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>) {
        let taken = around
            .on
            .ground
            .city()
            .and_then(|city| around.passers_by.give_up_the_walker(city, who, around.huts));
        if taken.is_none() {
            self.give_up("none reached in time", core, around);
            return;
        }
        self.holds = taken;
        self.stage = Stage::Holding;
        let from_her = around
            .her
            .map_or(0.0, |her| core.place().distance_to(her.place));
        around.trace.note(
            "taken",
            format!(
                "'{}' takes a passer-by at {}, {}px from her",
                self.vehicle_name,
                run_trace::tile(around.on.ground.world_to_tile(core.place())),
                words::fixed(from_her, 0)
            ),
        );
        around.on.told.push(Told::PasserByTaken);
        core.be_done(true, &mut around.on);
    }

    fn give_up(&mut self, why: &str, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>) {
        self.stage = Stage::Over;
        around.trace.note(
            "taken",
            format!(
                "'{}' takes nobody at {}: {why}",
                self.vehicle_name,
                run_trace::tile(around.on.ground.world_to_tile(core.place())),
            ),
        );
        core.give_up(&mut around.on);
    }
}

impl Ability for Grab {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Grab
    }

    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64) {
        if let Some(vehicle) = self.vehicle.take().and_then(|id| around.others.now(id)) {
            vehicle.row.id().clone_into(&mut self.vehicle_name);
        }
        if matches!(self.stage, Stage::Holding | Stage::Over) || core.phase() >= EventPhase::Leaving
        {
            return;
        }
        let row = std::rc::Rc::clone(core.row());
        let Some(take) = row.pursuit().and_then(|chase| chase.take()) else {
            return;
        };
        if core.is_telegraphing() {
            self.look_at_the_one_he_is_after(take, core, around);
            return;
        }
        let quarry = self.the_one_he_is_after(take, core, around);
        if self.stage == Stage::Waiting {
            if quarry.is_none() {
                self.give_up("no passer-by in reach", core, around);
                return;
            }
            self.stage = Stage::Running;
        }
        self.quarry_at = quarry.map(|(_, at)| at);
        self.runs_for += delta;
        let Some((who, at)) = quarry.filter(|_| self.runs_for < take.gives_up_after()) else {
            self.give_up("none reached in time", core, around);
            return;
        };
        if core.place().distance_to(at) <= take.contact() {
            self.grab(who, core, around);
            return;
        }
        let toward = at - core.place();
        let px = minf(take.runs_at() * delta, toward.length());
        core.turn_to(toward.normalized());
        let by = core.heading() * px;
        core.step_by(by, around);
    }

    /// He looks at the one he is after from his first turn on. **Here he cannot choose them**, since the word that puts him
    /// down is lent no crowd, so until that turn he looks away from the van as the core turned him.
    fn begin(
        &mut self,
        what: &Begin,
        _core: &mut dyn EventCore,
        _her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
    ) -> bool {
        let Begin::ComingOutOf(vehicle) = what else {
            return false;
        };
        self.vehicle = Some(*vehicle);
        true
    }

    fn shows(&self, now: &mut EventNow, seen: &mut EventSeen) {
        now.is.holding_somebody = self.holds.is_some();
        seen.holds = self.holds;
    }

    fn save(&self, _core: &dyn EventState) -> Option<Json> {
        let stage = STAGES.iter().position(|stage| *stage == self.stage);
        let holds = self.holds.map(|(at, coat)| {
            numbers([
                at.x(),
                at.y(),
                coat.r.into(),
                coat.g.into(),
                coat.b.into(),
                coat.a.into(),
            ])
        });
        Some(record([
            ("stage", Json::Number(stage.unwrap_or(0) as f64)),
            ("runs_for", Json::Number(self.runs_for)),
            ("vehicle", Json::Text(self.vehicle_name.clone())),
            ("held", holds.unwrap_or(Json::Null)),
        ]))
    }
    fn restore(&mut self, state: &Json, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        let stage = number(state, "stage").unwrap_or(0.0) as usize;
        self.stage = STAGES.get(stage).copied().unwrap_or_default();
        self.runs_for = number(state, "runs_for").unwrap_or(0.0);
        self.vehicle_name = state
            .get("vehicle")
            .and_then(Json::as_str)
            .unwrap_or_default()
            .to_owned();
        self.holds = state
            .get("held")
            .and_then(as_numbers)
            .map(|[x, y, r, g, b, a]| {
                let part = |of: f64| of as f32;
                let coat = Color {
                    r: part(r),
                    g: part(g),
                    b: part(b),
                    a: part(a),
                };
                (Vec2::new(x, y), coat)
            });
    }
}

#[cfg(test)]
mod tests;
