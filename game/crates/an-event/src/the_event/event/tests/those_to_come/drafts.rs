//! The abilities of the two modules to come, cut down to what they ask of the core and nothing beyond: each is written
//! against the heads of `ports` alone, as its builder will write the whole one.

use crate::the_event::MakesTheOthers;
use base::{Json, OrderedMap, Vec2, tuning};
use facts::EventId;
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, EventCore, EventNow, EventPhase,
    EventSeen, EventState, EventWord, GroundAndPlans, HerNow, PostsSeen, mover_for,
};
use rows::{EventDef, event_boxes};
use std::rc::Rc;

pub struct Drafts;

impl MakesTheOthers for Drafts {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        match kind {
            AbilityKind::Departure => Box::new(Departure::default()),
            AbilityKind::Pursuit => Box::new(Pursuit::default()),
            AbilityKind::Officer => Box::new(Officer::default()),
            AbilityKind::BarrierPost => Box::new(Post::default()),
            AbilityKind::Investigation => Box::new(Investigation::default()),
            AbilityKind::CarDriving => Box::new(Car {
                speed: row.speed(),
                stood_at: Vec2::ZERO,
                travelled: 0.0,
                stride: 0.0,
            }),
            other => panic!("no draft of {other:?}"),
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
fn number(state: &Json, name: &str) -> f64 {
    state.get(name).and_then(Json::as_f64).unwrap_or(0.0)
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

/// Of `event_pursuit.gd`: it notices her, warns, comes for her and is shaken off.
#[derive(Default)]
struct Pursuit {
    outrun_for: f64,
}
impl Ability for Pursuit {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Pursuit
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64) {
        let Some(her) = around.her else { return };
        if core.says(AbilityAsk::HasStoppedHer) || core.phase() >= EventPhase::Parked {
            return;
        }
        let gap = core.place().distance_to(her.place);
        if core.is_waiting() {
            if gap <= core.row().notice_within() && core.would_stand_in_her_view(around) {
                core.notice_her();
                core.warning_went_up(&mut around.on);
                turn_toward(core, around.her);
            }
            return;
        }
        if core.is_telegraphing() {
            if core.notice_is_a_warning() {
                core.warning_went_up(&mut around.on);
            }
            turn_toward(core, around.her);
            return;
        }
        core.charge_began(&mut around.on);
        turn_toward(core, around.her);
        if her.run_excess > 0.0 {
            self.outrun_for += delta;
        }
        if self.outrun_for >= tuning::PURSUIT_SHAKEN_OFF {
            core.give_up(&mut around.on);
            return;
        }
        let px = (core.row().chase_speed() * delta).min(gap);
        let by = core.heading() * px;
        core.step_by(by, around);
    }
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        her: Option<&HerNow>,
        _: &mut GroundAndPlans<'_>,
    ) -> bool {
        if matches!(what, Begin::ComingOutOf(_)) {
            turn_toward(core, her);
        }
        matches!(what, Begin::ComingOutOf(_) | Begin::TheChase { .. })
    }
    fn save(&self, _: &dyn EventState) -> Option<Json> {
        record([("outrun_for", Json::Number(self.outrun_for))])
    }
    fn restore(&mut self, state: &Json, _: &mut dyn EventCore, _: &mut GroundAndPlans<'_>) {
        self.outrun_for = number(state, "outrun_for");
    }
}

/// How long he stands with whom he stopped, in seconds.
pub const STANDS_WITH_HER: f64 = 1.5;

/// Of `event_officer.gd`: he stops her, calls the others off, ends the event himself and walks back to his vehicle.
#[derive(Default)]
struct Officer {
    vehicle: Option<EventId>,
    trail: Vec<Vec2>,
    stopped_her_at: Option<f64>,
}
impl Ability for Officer {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Officer
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _: f64) {
        if let Some(when) = self.stopped_her_at {
            if core.age() - when >= STANDS_WITH_HER {
                core.be_done(true, &mut around.on);
            }
            return;
        }
        let stops = |chase: &rows::PursuitSpec| chase.stop_excitement() > 0.0;
        let reach = core.row().lethal_reach();
        let has_reached_her = around.her.is_some_and(|her| {
            core.place().distance_to(her.place) <= reach && !her.is_held_at_a_door
        });
        if has_reached_her && core.is_past_its_warning() && core.row().pursuit().is_some_and(stops)
        {
            self.stopped_her_at = Some(core.age());
            core.stopped_her(&mut around.on);
            let vehicle = self.vehicle.and_then(|id| around.others.now(id));
            let men = vehicle.and_then(|van| van.vehicle.as_ref());
            for man in men.map_or(&[][..], |van| &van.officers) {
                if *man != core.id() {
                    around.to_others.push((*man, EventWord::Retire));
                }
            }
        }
        if self
            .trail
            .last()
            .is_some_and(|last| core.place().distance_to(*last) >= 10.0)
        {
            self.trail.push(core.place());
        }
    }
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        _: Option<&HerNow>,
        _: &mut GroundAndPlans<'_>,
    ) -> bool {
        let Begin::ComingOutOf(vehicle) = what else {
            return false;
        };
        self.vehicle = Some(*vehicle);
        self.trail = vec![core.place()];
        true
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        match ask {
            AbilityAsk::WalksBack => !self.trail.is_empty(),
            AbilityAsk::HasStoppedHer => self.stopped_her_at.is_some(),
            _ => false,
        }
    }
    fn walk_back(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        px: f64,
    ) -> bool {
        let back: Vec<Vec2> = self.trail.iter().rev().copied().collect();
        let mover = mover_for(core.row());
        let world = &*around.on.ground;
        let walked = around.ways.walk(world, core.place(), &back, px, mover);
        core.turn_to(walked.heading);
        core.arrive_at(walked.at);
        core.cover(walked.travelled);
        self.trail = walked.left.into_iter().rev().collect();
        if self.trail.is_empty() {
            core.go_to(EventPhase::Gone);
        }
        !self.trail.is_empty()
    }
    fn save(&self, core: &dyn EventState) -> Option<Json> {
        let places = self.trail.iter();
        let places = places.map(|at| Json::List(vec![Json::Number(at.x()), Json::Number(at.y())]));
        let ago = self
            .stopped_her_at
            .map_or(f64::INFINITY, |at| core.age() - at);
        record([
            ("trail", Json::List(places.collect())),
            ("stopped_ago", Json::Number(ago)),
        ])
    }
    fn restore(&mut self, state: &Json, core: &mut dyn EventCore, _: &mut GroundAndPlans<'_>) {
        let places = state
            .get("trail")
            .and_then(Json::as_list)
            .unwrap_or_default();
        let part = |place: &Json, at: usize| {
            let parts = place.as_list().and_then(|parts| parts.get(at));
            parts.and_then(Json::as_f64).unwrap_or(0.0)
        };
        self.trail = places
            .iter()
            .map(|place| Vec2::new(part(place, 0), part(place, 1)))
            .collect();
        let ago = number(state, "stopped_ago");
        self.stopped_her_at = ago.is_finite().then(|| core.age() - ago);
    }
}

/// Of `event_barrier_post.gd`: the guard on her side sets off, and the barrier stays where it is.
#[derive(Default)]
struct Post {
    /// Where the barrier stands and the side its guard left.
    left: Option<(Vec2, i32)>,
}
impl Post {
    fn is_spent(&self, core: &dyn EventState) -> bool {
        match core.phase() {
            EventPhase::BarrierAlone => true,
            EventPhase::Leaving => self.left.is_some(),
            _ => false,
        }
    }
}
impl Ability for Post {
    fn kind(&self) -> AbilityKind {
        AbilityKind::BarrierPost
    }
    fn is_stepped(&self) -> bool {
        false
    }
    fn step(&mut self, _: &mut dyn EventCore, _: &mut AroundAnEvent<'_>, _: f64) {}
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        her: Option<&HerNow>,
        _: &mut GroundAndPlans<'_>,
    ) -> bool {
        match what {
            Begin::TheGuardsChase => {
                if self.left.is_none() {
                    let (at, up) = (core.place(), core.runs_up());
                    let toward = her.map_or(Vec2::ZERO, |her| her.place - at);
                    let side = event_boxes::guard_side_toward(up, toward);
                    self.left = Some((at, i32::try_from(side).unwrap_or(1)));
                    core.pin_its_body(Some(at));
                    core.arrive_at(at + event_boxes::guard_post_offset(up, side));
                    core.appear_where_it_stands();
                }
                true
            }
            Begin::TheFarGuardGoes => true,
            Begin::StandingAsTheBarrier => {
                let (at, _) = self.left.expect("he left it");
                core.be_only_its_barrier();
                core.arrive_at(at);
                core.appear_where_it_stands();
                true
            }
            _ => false,
        }
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        ask == AbilityAsk::HasLeftItsBody && self.left.is_some()
    }
    fn shows(&self, _: &mut EventNow, seen: &mut EventSeen) {
        let side = self.left.map_or(0, |(_, side)| side);
        seen.posts = Some(PostsSeen {
            chaser_side: side,
            posted: [-1, 1].into_iter().filter(|one| *one != side).collect(),
            far_guard: None,
        });
    }
    /// **Nothing before its guard is gone for good or on his way**, as the old one.
    fn save(&self, core: &dyn EventState) -> Option<Json> {
        if !self.is_spent(core) {
            return None;
        }
        let side = self.left.map_or(0, |(_, side)| side);
        record([("side", Json::Number(side.into()))])
    }
    fn restore(&mut self, state: &Json, core: &mut dyn EventCore, on: &mut GroundAndPlans<'_>) {
        core.be_only_its_barrier();
        core.begin(Begin::NoLongerLeaving, on);
        core.charge_is_over();
        self.left = Some((core.place(), number(state, "side") as i32));
        core.pin_its_body(Some(core.place()));
    }
}

/// Of `event_investigation.gd`: the vehicle stops for her where she sees its men get out, and waits for them.
#[derive(Default)]
struct Investigation {
    owed: u32,
    men: Vec<EventId>,
    is_done: bool,
}
impl Ability for Investigation {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Investigation
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _: f64) {
        if core.is_waiting() && !self.is_done {
            let notices = around.her.is_some_and(|her| {
                core.place().distance_to(her.place) <= core.row().notice_within()
            });
            if notices
                && core.would_stand_in_her_view(around)
                && core.would_let_its_men_out_clear_of_her(around)
                && core.has_someone_to_take(around)
            {
                core.notice_her();
                self.owed = u32::try_from(core.row().lets_out()).unwrap_or(0);
            }
            return;
        }
        let is_out = |man: &EventId| {
            let man = around.others.now(*man);
            man.is_some_and(|man| man.phase != EventPhase::Gone)
        };
        self.men.retain(is_out);
        if self.owed == 0 && self.men.is_empty() {
            self.is_done = true;
        }
    }
    fn begin(
        &mut self,
        what: &Begin,
        _: &mut dyn EventCore,
        _: Option<&HerNow>,
        _: &mut GroundAndPlans<'_>,
    ) -> bool {
        let Begin::LettingOut(man) = what else {
            return false;
        };
        self.owed = self.owed.saturating_sub(1);
        self.men.push(*man);
        true
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        ask == AbilityAsk::MenAreOut && !self.men.is_empty()
    }
    fn shows(&self, now: &mut EventNow, _: &mut EventSeen) {
        if let Some(vehicle) = &mut now.vehicle {
            vehicle.officers_owed = self.owed;
            vehicle.officers.clone_from(&self.men);
        }
    }
    fn save(&self, _: &dyn EventState) -> Option<Json> {
        record([
            ("owed", Json::Number(self.owed.into())),
            ("is_done", Json::Bool(self.is_done)),
        ])
    }
    fn restore(&mut self, state: &Json, _: &mut dyn EventCore, _: &mut GroundAndPlans<'_>) {
        self.owed = number(state, "owed") as u32;
        self.is_done = is(state, "is_done");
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
