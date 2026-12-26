//! An event is a core and its abilities, in separate fields, so that an ability is lent the core while it runs.
//!
//! `an-event` owns the core and implements [`EventCore`]; `events-that-chase` and `events-that-drive-or-leave` own the
//! abilities and implement [`Ability`]; the root's kit reads a row and puts the abilities in, in the old order. An
//! ability that needs another asks the core for what the other would do ([`EventCore::begin`]), so no ability names one.
//!
//! What the manager does with the whole of it is [`crate::LiveEvent`], which `an-event` implements as well; what the kit
//! puts together it hands over as [`crate::MakesEvents`].

use crate::{
    BabyNow, ChaseWays, EventPhase, EventWord, Fronts, GroundAndPlans, HerNow, HerOnTheStreet,
    HerOrder, HutLines, InView, LaysLegs, LiveEvents, MayGoOn, PassersBy, PastHer, Turns,
    WayFinder,
};
use base::{GroundShape, Vec2};
use facts::{EventId, EventSave};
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
    /// Another ability or a word from outside asks it to begin. False where it cannot. It begins at once and goes on in
    /// its own next turn, so it is lent where she is and what an event is written on, and no ways.
    fn begin(
        &mut self,
        _what: &Begin,
        _core: &mut dyn EventCore,
        _her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
    ) -> bool {
        false
    }
    /// What another ability of the same event asks of it.
    fn says(&self, _ask: AbilityAsk) -> bool {
        false
    }
    /// The barrier's tiles under its band, which whoever leaves it goes round.
    fn tiles_under_the_band(&self) -> Vec<base::Cell> {
        Vec::new()
    }
    /// The one that steps out of her way is asked by the one that walks. See [`Aside`] for each answer.
    fn step_aside(
        &mut self,
        _aside: Aside,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
    ) -> Option<Vec2> {
        None
    }
    /// The event leaves the world: the hut in whose line it stands, whose place the manager gives back.
    fn leave_the_world(&mut self) -> Option<facts::GateId> {
        None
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
    /// It keeps the place in a hut's line of a figure that goes in at a door as well.
    RouteWalk,
    Departure,
}

/// What one ability asks another. An event without one that can say it says no.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum AbilityAsk {
    /// The barrier's guard has walked away from it.
    HasLeftItsBody,
    /// The officer goes back the way he came.
    WalksBack,
    /// The car that looks for her drives its own route and not at her.
    RunsItsRoute,
}

/// What a walk has the bump of the same event do, while she pushed it off its way.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Aside {
    /// It comes nearer its way in these seconds: where it stands beside this place of the way; `None` where it cannot
    /// stand there, and then it goes back.
    Beside { on_its_way: Vec2, delta: f64 },
    /// It goes back to this place of its way; the place, `None` where it stands on it.
    GoesBackTo(Vec2),
    /// It takes its next step back: where that brought it, `None` where it is not on its way back or cannot go on.
    StepsBack { delta: f64 },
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
    /// The far guard of a roadblock goes; and the barrier stands on without anybody.
    TheFarGuardGoes,
    StandingAsTheBarrier,
    /// The officer goes back along the way he came.
    WalkingBack,
    /// The car stops where she is within this many px of it.
    StandingForHer(f64),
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
    /// Another ability of the same event says something, is asked for its band's tiles, or steps out of her way: the
    /// calls of the same names on [`Ability`].
    fn says(&self, ask: AbilityAsk) -> bool;
    fn tiles_under_the_band(&self) -> Vec<base::Cell>;
    fn step_aside(&mut self, aside: Aside, around: &mut AroundAnEvent<'_>) -> Option<Vec2>;
}

/// What an event's step is lent: her, the ground, the other events, the crowd it may ask, and the lists to tell by. There
/// are no draws among it: an event takes none that anybody else shares ([`crate::MakesEvents`]).
pub struct AroundAnEvent<'a> {
    /// `None` while she is nobody's: behind the title and until she has stepped out of her door. Then nobody notices her.
    pub her: Option<&'a HerNow>,
    /// What she is to a vehicle, and what has landed on her meter.
    pub on_the_street: &'a HerOnTheStreet,
    pub baby: &'a BabyNow,
    pub rows: &'a EventCatalogue,
    /// What the event is written on. Its body is written on the ground, a leg is judged by ground and plans, it proposes
    /// its step in the list of moves before it takes it, an event's car asks there for its road, and what happens to it is
    /// told there.
    pub on: GroundAndPlans<'a>,
    /// Every other live event as it stands at this moment: one that stepped before this one is where it came to. Its own
    /// number finds nothing here.
    pub others: &'a dyn LiveEvents,
    /// What this event says to others: the officer who stopped her calls the vehicle's other men off. The manager has
    /// each of them hear it right after this event's step and before the next one's, in this order.
    pub to_others: &'a mut Vec<(EventId, EventWord)>,
    pub view: &'a dyn InView,
    pub ways: &'a dyn WayFinder,
    pub chase: &'a mut dyn ChaseWays,
    pub may_go_on: &'a dyn MayGoOn,
    pub legs: &'a dyn LaysLegs,
    pub turns: &'a dyn Turns,
    pub past_her: &'a dyn PastHer,
    pub fronts: &'a dyn Fronts,
    /// The street's lamps, for whether its own burns.
    pub lamps: &'a crate::LampsNow,
    /// The traffic lights as the crowd left them in the step before: its keeper advances them, and the events step first.
    pub lights: &'a facts::TrafficSignals,
    pub passers_by: &'a mut dyn PassersBy,
    pub huts: &'a mut dyn HutLines,
    pub orders: &'a mut Vec<HerOrder>,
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
        _her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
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
    /// What its other abilities say yes to.
    pub says: Vec<AbilityAsk>,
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
            says: Vec::new(),
        }
    }
}

impl EventCore for FakeCore {
    fn says(&self, ask: AbilityAsk) -> bool {
        self.says.contains(&ask)
    }
    fn tiles_under_the_band(&self) -> Vec<base::Cell> {
        Vec::new()
    }
    fn step_aside(&mut self, aside: Aside, _around: &mut AroundAnEvent<'_>) -> Option<Vec2> {
        match aside {
            Aside::Beside { on_its_way, .. } => Some(on_its_way),
            Aside::GoesBackTo(_) | Aside::StepsBack { .. } => None,
        }
    }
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
