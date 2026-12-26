//! An event is a core and its abilities, in separate fields, so that an ability is lent the core while it runs.
//!
//! `an-event` owns the core and implements [`EventCore`]; `events-that-chase` and `events-that-drive-or-leave` own the
//! abilities and implement [`Ability`]; the root's kit reads a row and puts the abilities in, in the old order. An
//! ability that needs another asks the core for what the other would do ([`EventCore::begin`]), so no ability names one.

use crate::{
    BabyNow, ChaseWays, EventPhase, Fronts, GroundAndPlans, HerNow, HerOnTheStreet, HerOrder,
    HutLines, InView, LaysLegs, MayGoOn, PassersBy, PastHer, Told, Turns, WayFinder,
};
use base::{GroundShape, Random, Vec2};
use facts::{EventSave, Moves};
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

/// One thing an event can do. Replaces `src/events/simulation/behaviours/event_behaviour.gd`.
pub trait Ability {
    /// Which it is; an event has at most one of each.
    fn kind(&self) -> AbilityKind;
    /// Whether it wants a turn in every step.
    fn is_stepped(&self) -> bool {
        true
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64);
    /// Its turn once the event is on its way out.
    fn step_leaving(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
    }
    /// Another ability or a word from outside asks it to begin. False where it cannot.
    fn begin(
        &mut self,
        _what: &Begin,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
    ) -> bool {
        false
    }
    /// What it keeps while its plan is out of the world. An ability that keeps state and does not write it comes back
    /// fresh, and nothing says so.
    fn save(&self, _into: &mut EventSave) {}
    fn restore(&mut self, _from: &EventSave) {}
}

/// The sixteen abilities, each one old behaviour script.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum AbilityKind {
    SeenWarning,
    Unreachable,
    Trail,
    Hold,
    Bump,
    SetOffRun,
    NoticeRun,
    Pursuit,
    Investigation,
    Grab,
    Officer,
    Flock,
    BarrierPost,
    CarDriving,
    RouteWalk,
    Departure,
}

/// What one ability has another begin.
#[derive(Clone, Debug, PartialEq)]
pub enum Begin {
    /// She was noticed here, with this notice in place of the row's, and it stands for it or not.
    TheChase {
        her: Vec2,
        notice: Option<f64>,
        stand: bool,
    },
    /// Whoever stands at the barrier goes after her.
    TheGuardsChase,
    /// It goes, by this way where one is given.
    Leaving {
        way: Vec<Vec2>,
        speed: Option<f64>,
        keep_off: base::CellRect,
    },
    /// It walks these points from here on.
    ItsWalk(Vec<Vec2>),
    /// It goes in at a door.
    GoingIn(crate::DoorIn),
    /// The thing it holds is let go.
    LettingGo,
}

/// The core of an event as its abilities see it.
pub trait EventCore {
    fn id(&self) -> facts::EventId;
    fn row(&self) -> &Rc<EventDef>;
    fn place(&self) -> Vec2;
    fn heading(&self) -> Vec2;
    /// px covered since it began.
    fn travelled(&self) -> f64;
    fn phase(&self) -> EventPhase;
    fn age(&self) -> f64;
    /// Seconds since it noticed her, and since it set off after her.
    fn notice_time(&self) -> f64;
    fn chase_age(&self) -> f64;
    /// The points it still walks.
    fn walks(&self) -> &[Vec2];
    fn has_parked(&self) -> bool;
    /// The way its long side runs, and its ground.
    fn axis(&self) -> Vec2;
    fn ground(&self) -> Option<GroundShape>;
    /// The ground its own body shuts, open to itself.
    fn own_tiles(&self) -> &[base::Cell];

    /// It stands here, wherever it came from.
    fn arrive_at(&mut self, at: Vec2);
    /// It goes `by`, as the ground lets it, and says how far it came.
    fn step_by(&mut self, by: Vec2, around: &AroundAnEvent<'_>) -> f64;
    fn turn_to(&mut self, heading: Vec2);
    /// Its walk goes on along these points.
    fn walk_on(&mut self, points: Vec<Vec2>);
    fn turn_its_body_to(&mut self, axis: Vec2);
    /// Its solid part stays here while it walks away; `None` takes it along again.
    fn pin_its_body(&mut self, at: Option<Vec2>);
    fn be_only_its_barrier(&mut self);
    fn go_to(&mut self, phase: EventPhase);
    /// The clock of its notice stands still in this step.
    fn hold_the_notice(&mut self);
    fn wait_for_her_again(&mut self);
    /// Another ability of the same event begins something. False where the event has none that can.
    fn begin(&mut self, what: Begin) -> bool;
}

/// What an event's step is lent: her, the ground, the crowd it may ask, and two lists to tell by.
pub struct AroundAnEvent<'a> {
    /// `None` while she is nobody's: behind the title and until she has stepped out of her door. Then nobody notices her.
    pub her: Option<&'a HerNow>,
    /// What she is to a vehicle, and what has landed on her meter.
    pub on_the_street: &'a HerOnTheStreet,
    pub baby: &'a BabyNow,
    pub rows: &'a EventCatalogue,
    /// The ground and the plans of now: the event's body is written on the one, a leg is judged by both.
    pub on: GroundAndPlans<'a>,
    /// Who stands where and means to step where: an event proposes its step here before it takes it, and an event's car
    /// asks for its road.
    pub moves: &'a mut Moves,
    pub view: &'a dyn InView,
    pub ways: &'a dyn WayFinder,
    pub chase: &'a mut dyn ChaseWays,
    pub may_go_on: &'a dyn MayGoOn,
    pub legs: &'a dyn LaysLegs,
    pub turns: &'a dyn Turns,
    pub past_her: &'a dyn PastHer,
    pub fronts: &'a dyn Fronts,
    pub passers_by: &'a mut dyn PassersBy,
    pub huts: &'a mut dyn HutLines,
    pub draws: &'a mut Random,
    pub orders: &'a mut Vec<HerOrder>,
    pub told: &'a mut Vec<Told>,
}

/// An ability that writes down when it was stepped and what it was asked to begin.
#[derive(Clone, Debug)]
pub struct FakeAbility {
    pub kind: AbilityKind,
    pub steps: u32,
    pub steps_leaving: u32,
    pub asked: Vec<Begin>,
    /// Whether it can begin what it is asked.
    pub can_begin: bool,
}

impl Ability for FakeAbility {
    fn kind(&self) -> AbilityKind {
        self.kind
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {
        self.steps += 1;
    }
    fn step_leaving(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
        self.steps_leaving += 1;
    }
    fn begin(
        &mut self,
        what: &Begin,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
    ) -> bool {
        self.asked.push(what.clone());
        self.can_begin
    }
}

/// A core of a test: open fields, every step arrives, and what an ability begins is written down.
#[derive(Clone, Debug)]
pub struct FakeCore {
    pub id: facts::EventId,
    pub row: Rc<EventDef>,
    pub place: Vec2,
    pub heading: Vec2,
    pub travelled: f64,
    pub phase: EventPhase,
    pub age: f64,
    pub notice_time: f64,
    pub chase_age: f64,
    pub walks: Vec<Vec2>,
    pub has_parked: bool,
    pub axis: Vec2,
    pub ground: Option<GroundShape>,
    pub own_tiles: Vec<base::Cell>,
    pub body_at: Option<Vec2>,
    pub begun: Vec<Begin>,
    /// Whether [`EventCore::begin`] finds an ability that can.
    pub can_begin: bool,
}

impl FakeCore {
    /// A running event of `row` at `place`, headed down the picture.
    pub fn of(row: &Rc<EventDef>, place: Vec2) -> Self {
        let down = Vec2::new(0.0, 1.0);
        Self {
            id: facts::EventId {
                seat: 0,
                filling: 1,
            },
            row: Rc::clone(row),
            place,
            heading: down,
            travelled: 0.0,
            phase: EventPhase::Running,
            age: 0.0,
            notice_time: 0.0,
            chase_age: 0.0,
            walks: Vec::new(),
            has_parked: false,
            axis: down,
            ground: None,
            own_tiles: Vec::new(),
            body_at: None,
            begun: Vec::new(),
            can_begin: true,
        }
    }
}

impl EventCore for FakeCore {
    fn id(&self) -> facts::EventId {
        self.id
    }
    fn row(&self) -> &Rc<EventDef> {
        &self.row
    }
    fn place(&self) -> Vec2 {
        self.place
    }
    fn heading(&self) -> Vec2 {
        self.heading
    }
    fn travelled(&self) -> f64 {
        self.travelled
    }
    fn phase(&self) -> EventPhase {
        self.phase
    }
    fn age(&self) -> f64 {
        self.age
    }
    fn notice_time(&self) -> f64 {
        self.notice_time
    }
    fn chase_age(&self) -> f64 {
        self.chase_age
    }
    fn walks(&self) -> &[Vec2] {
        &self.walks
    }
    fn has_parked(&self) -> bool {
        self.has_parked
    }
    fn axis(&self) -> Vec2 {
        self.axis
    }
    fn ground(&self) -> Option<GroundShape> {
        self.ground
    }
    fn own_tiles(&self) -> &[base::Cell] {
        &self.own_tiles
    }
    fn arrive_at(&mut self, at: Vec2) {
        self.travelled += self.place.distance_to(at);
        self.place = at;
    }
    fn step_by(&mut self, by: Vec2, _around: &AroundAnEvent<'_>) -> f64 {
        self.arrive_at(self.place + by);
        by.length()
    }
    fn turn_to(&mut self, heading: Vec2) {
        self.heading = heading;
    }
    fn walk_on(&mut self, points: Vec<Vec2>) {
        self.walks = points;
    }
    fn turn_its_body_to(&mut self, axis: Vec2) {
        self.axis = axis;
    }
    fn pin_its_body(&mut self, at: Option<Vec2>) {
        self.body_at = at;
    }
    fn be_only_its_barrier(&mut self) {}
    fn go_to(&mut self, phase: EventPhase) {
        self.phase = phase;
    }
    fn hold_the_notice(&mut self) {}
    fn wait_for_her_again(&mut self) {
        self.phase = EventPhase::Waiting;
    }
    fn begin(&mut self, what: Begin) -> bool {
        self.begun.push(what);
        self.can_begin
    }
}
