//! EventPursuit, EventOfficer, EventInvestigation, EventGrab against `Ability` and `EventCore`.
use base::*;
use facts::*;
use ports::*;
use rows::pursuit_spec::Start;
use std::rc::Rc;

pub struct Pursuit {
    held_for: f64,
    looked_round: bool,
    goes_round: bool,
    lunge_held: bool,
    outrun_for: f64,
    set_on_her: bool,
    is_after_a_passer_by: bool,
    has_a_way_round: bool,
}

fn world<'a>(around: &'a AroundAnEvent<'_>) -> &'a dyn WorldMap {
    &*around.on.ground
}
fn clear(core: &dyn EventCore, around: &AroundAnEvent<'_>, to: Vec2) -> bool {
    around.ways.clear_line(
        world(around),
        core.place(),
        to,
        mover_for(core.row()),
        core.own_tiles(),
    )
}

impl Pursuit {
    fn warns_by_radius(&self, core: &dyn EventCore) -> bool {
        core.row().waits_for_her()
            && !core.row().starts_by(Start::SetsOffBesideHer)
            && !self.set_on_her
    }
    fn chase(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64) {
        let Some(her) = around.her.map(|h| h.place) else {
            return;
        };
        let toward = her - core.place();
        let range = toward.length();
        if range < 1.0 {
            return;
        }
        if core.phase() == EventPhase::Waiting {
            if range > core.row().notice_within() || !clear(core, around, her) {
                return;
            }
            core.notice_her();
            if self.warns_by_radius(core) {
                core.warning_went_up(&mut around.on);
            }
            core.turn_to(toward.normalized());
            return;
        }
        if core.phase() != EventPhase::Telegraphing {
            core.charge_began(&mut around.on);
        }
        if self.outrun_for >= tuning::PURSUIT_SHAKEN_OFF {
            core.give_up(&mut around.on);
            return;
        }
        let mover = mover_for(core.row());
        let step = (core.row().chase_speed() * delta).min(range);
        if self.has_a_way_round {
            around
                .chase
                .keep_fresh(&*around.on.ground, mover, her, core.place());
            if self.goes_round
                && around
                    .chase
                    .tiles_from(&*around.on.ground, mover, core.place())
                    .is_some()
            {
                core.is_shut_off(&mut around.on);
                return;
            }
            let way =
                around
                    .chase
                    .toward(&*around.on.ground, mover, core.place(), her, core.heading());
            core.turn_to(way);
        }
        let by = core.heading() * step;
        let came = core.step_by(by, around);
        let _ = came;
    }
}
impl Ability for Pursuit {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Pursuit
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64) {
        if core.says(AbilityAsk::HasStoppedHer) {
            return;
        }
        self.chase(core, around, delta);
    }
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) -> bool {
        match what {
            Begin::TheChase { her, .. } => {
                self.set_on_her = true;
                self.lunge_held = (*her - core.place()).length() <= core.row().standoff_reach();
                true
            }
            _ => false,
        }
    }
    fn save(&self, core: &dyn EventState) -> Option<(&'static str, Json)> {
        Some(("EventPursuit", Json::Null))
    }
}

pub struct Officer {
    vehicle: Option<EventId>,
    trail: Vec<Vec2>,
    stopped_her_at: Option<f64>,
}
impl Ability for Officer {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Officer
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        let Some(her) = around.her.cloned() else {
            return;
        };
        if her.is_held_at_a_door
            || core.place().distance_to(her.place) > core.row().lethal_reach()
            || !clear(core, around, her.place)
        {
            return;
        }
        self.stopped_her_at = Some(core.age());
        core.stopped_her(&mut around.on);
        if let Some(van) = self
            .vehicle
            .and_then(|v| around.others.now(v))
            .and_then(|v| v.vehicle.as_ref())
        {
            for man in &van.officers {
                if *man != core.id() {
                    around.to_others.push((*man, EventWord::Retire));
                }
            }
        }
        core.turn_to((her.place - core.place()).normalized());
    }
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        _: Option<&HerNow>,
        _: &mut GroundAndPlans<'_>,
    ) -> bool {
        false
    }
}

pub struct Investigation {
    owed: u32,
    officers: Vec<EventId>,
    investigated: bool,
    as_row: Option<Rc<rows::EventDef>>,
}
impl Ability for Investigation {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Investigation
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        let gone = self.officers.iter().all(|o| {
            around
                .others
                .now(*o)
                .is_none_or(|e| e.phase == EventPhase::Gone)
        });
        if !self.investigated && self.owed == 0 && gone {
            self.investigated = true;
            let within = core.row().notice_within();
            core.begin(Begin::StandingForHer(within), &mut around.on);
        }
    }
    fn begin(
        &mut self,
        what: &Begin,
        _: &mut dyn EventCore,
        _: Option<&HerNow>,
        _: &mut GroundAndPlans<'_>,
    ) -> bool {
        false
    }
}

pub struct Grab {
    vehicle: String,
    held: Option<(Vec2, Color)>,
    quarry: Option<WalkerId>,
}
impl Ability for Grab {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Grab
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        let Some(city) = around.on.ground.city() else {
            return;
        };
        let picture = around.view.picture();
        let Some((who, at)) = around
            .passers_by
            .walker_near(city, core.place(), 100.0, picture)
        else {
            around
                .trace
                .note("taken", format!("'{}' takes nobody", self.vehicle));
            return;
        };
        self.held = around.passers_by.give_up_the_walker(city, who, around.huts);
        around.on.told.push(Told::PasserByTaken);
        core.go_to(EventPhase::Leaving);
    }
}
