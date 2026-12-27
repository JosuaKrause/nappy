//! The abilities of the module to come, cut down to what they ask of the core and nothing beyond: each is written
//! against the heads of `ports` alone, as its builder will write the whole one.

use crate::the_event::MakesTheOthers;
use base::{Json, OrderedMap, Vec2, tuning};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, EventCore, EventNow, EventPhase,
    EventSeen, EventState, GroundAndPlans, HerNow, mover_for,
};
use rows::EventDef;
use std::rc::Rc;

pub struct Drafts;

impl MakesTheOthers for Drafts {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        match kind {
            AbilityKind::Departure => Box::new(Departure::default()),
            AbilityKind::CarDriving => Box::new(Car {
                speed: row.speed(),
                stood_at: Vec2::ZERO,
                travelled: 0.0,
                stride: 0.0,
            }),
            other => crate::make_one_that_chases(other, row).expect("one that chases"),
        }
    }
}

fn record<const N: usize>(of: [(&str, Json); N]) -> Option<Json> {
    let mut state = OrderedMap::default();
    for (name, value) in of {
        state.insert(name.to_owned(), value);
    }
    Some(Json::Record(state))
}
fn is(state: &Json, name: &str) -> bool {
    state.get(name).and_then(Json::as_bool).unwrap_or(false)
}
fn turn_away(core: &mut dyn EventCore, her: Option<&HerNow>) {
    if let Some(her) = her.filter(|her| her.place != core.place()) {
        core.turn_to(her.place.direction_to(core.place()));
    }
}
fn turn_toward(core: &mut dyn EventCore, her: Option<&HerNow>) {
    if let Some(her) = her.filter(|her| her.place != core.place()) {
        core.turn_to(core.place().direction_to(her.place));
    }
}

/// Of `event_departure.gd`: a way it is given, a man's walk back, a guard's walk off his barrier, straight on for others.
#[derive(Default)]
struct Departure {
    has_begun: bool,
    /// She stands beside it, so its time alone does not end it.
    must_clear_her_sight: bool,
    leaving_for: f64,
    faces_her_for: f64,
    way: Vec<Vec2>,
    speed: Option<f64>,
}
impl Ability for Departure {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Departure
    }
    fn step(&mut self, _: &mut dyn EventCore, _: &mut AroundAnEvent<'_>, _: f64) {}
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) -> bool {
        match what {
            Begin::Leaving { way, speed, .. } => {
                self.has_begun = true;
                if way.is_empty() {
                    turn_away(core, her);
                    self.must_clear_her_sight = core.says(AbilityAsk::WalksBack);
                    if core.says(AbilityAsk::HasLeftItsBody) {
                        self.must_clear_her_sight = true;
                        core.begin(Begin::TheFarGuardGoes, on);
                    }
                } else {
                    self.must_clear_her_sight = true;
                    (self.way, self.speed) = (way.clone(), *speed);
                }
            }
            Begin::FacingHerFirst(seconds) => {
                self.faces_her_for = *seconds;
                turn_toward(core, her);
            }
            Begin::NoLongerLeaving => *self = Self::default(),
            _ => return false,
        }
        true
    }
    fn step_leaving(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) {
        if self.faces_her_for > 0.0 {
            self.faces_her_for -= delta;
            if self.faces_her_for <= 0.0 {
                turn_away(core, around.her);
            }
            return;
        }
        self.leaving_for += delta;
        let px = self.leaves_at(core).unwrap_or(0.0) * delta;
        if !self.way.is_empty() {
            let mover = mover_for(core.row());
            let world = &*around.on.ground;
            let walked = around.ways.walk(world, core.place(), &self.way, px, mover);
            core.arrive_at(walked.at);
            core.cover(walked.travelled);
            core.turn_to(walked.heading);
            self.way = walked.left;
        } else if core.says(AbilityAsk::WalksBack) {
            if !core.walk_back(around, px) {
                return;
            }
        } else {
            let by = core.heading() * px;
            core.step_by(by, around);
        }
        let beyond = core.row().out_of_sight_beyond();
        let is_out_of_sight = around
            .her
            .is_some_and(|her| core.place().distance_to(her.place) > beyond);
        if !is_out_of_sight && (self.must_clear_her_sight || self.leaving_for < 6.0) {
            return;
        }
        if core.says(AbilityAsk::HasLeftItsBody) {
            core.begin(Begin::StandingAsTheBarrier, &mut around.on);
            *self = Self::default();
        } else {
            core.go_to(EventPhase::Gone);
        }
    }
    fn leaves_at(&self, core: &dyn EventState) -> Option<f64> {
        let row = core.row();
        Some(self.speed.unwrap_or_else(|| {
            if core.says(AbilityAsk::HasLeftItsBody) {
                row.chase_speed()
            } else {
                row.departure_speed()
            }
        }))
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        ask == AbilityAsk::IsFacingHer && self.faces_her_for > 0.0
    }
    fn shows(&self, now: &mut EventNow, _: &mut EventSeen) {
        now.way_left.clone_from(&self.way);
    }
    /// **Nothing before it has begun**, as the old one.
    fn save(&self, _: &dyn EventState) -> Option<Json> {
        if !self.has_begun {
            return None;
        }
        record([("must_clear_sight", Json::Bool(self.must_clear_her_sight))])
    }
    fn restore(&mut self, state: &Json, _: &mut dyn EventCore, _: &mut GroundAndPlans<'_>) {
        self.has_begun = true;
        self.must_clear_her_sight = is(state, "must_clear_sight");
    }
}

/// Of `event_car_driving.gd` and the route it drives: it goes along its way, and a step that would touch her is taken back.
struct Car {
    speed: f64,
    stood_at: Vec2,
    travelled: f64,
    stride: f64,
}
impl Car {
    fn stand_at(&self, core: &mut dyn EventCore, on: &mut GroundAndPlans<'_>) {
        let mut left = core.travelled();
        let way = core.walks().to_vec();
        for leg in way.windows(2) {
            let length = leg[0].distance_to(leg[1]);
            core.turn_to(leg[0].direction_to(leg[1]));
            if left < length {
                core.arrive_at(leg[0].move_toward(leg[1], left));
                return;
            }
            core.arrive_at(leg[1]);
            left -= length;
        }
        core.end_its_route(on);
    }
    /// The nearest its nose or side comes, taken as a circle.
    fn gap(core: &dyn EventState, her: &HerNow) -> f64 {
        let half = core.ground().map_or(0.0, |ground| ground.reach());
        core.place().distance_to(her.place) - half - tuning::PLAYER_BODY_RADIUS
    }
}
impl Ability for Car {
    fn kind(&self) -> AbilityKind {
        AbilityKind::CarDriving
    }
    fn before_its_step(&mut self, core: &mut dyn EventCore, _: &mut AroundAnEvent<'_>, _: f64) {
        (self.stood_at, self.travelled, self.stride) =
            (core.place(), core.travelled(), core.stride());
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64) {
        let drives = core.is_waiting() || !core.row().investigates();
        if core.walks().len() > 1 && drives && !core.has_parked() {
            core.cover(self.speed * delta);
            self.stand_at(core, &mut around.on);
        }
    }
    fn check_its_step(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        ends_its_route: bool,
    ) -> bool {
        if around.her.is_none_or(|her| Self::gap(core, her) >= 0.0) {
            return ends_its_route;
        }
        let id = core.its_move();
        if let Some(its_move) = around.on.moves.proposed.the_move_mut(id) {
            its_move.step_to(self.stood_at);
        }
        core.take_back_its_step(core.heading(), self.travelled, self.stride);
        false
    }
    fn is_clear_of_her(&self, core: &dyn EventState) -> Option<bool> {
        Some(core.her().is_none_or(|her| Self::gap(core, her) >= 0.0))
    }
    fn stand_on_its_route(&mut self, core: &mut dyn EventCore, on: &mut GroundAndPlans<'_>) {
        self.stand_at(core, on);
    }
}
