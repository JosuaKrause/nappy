//! An event is a core and its abilities, in separate fields, so that an ability is lent the core while it runs.
//!
//! `an-event` owns the core and implements [`EventCore`], and its abilities, which implement [`Ability`]; the root's kit reads a row and puts the abilities in, in the old order. An
//! ability that needs another asks the core for what the other would do ([`EventCore::begin`]), so no ability names one.
//!
//! **Most of this file is the business of `an-event` alone, and its author changes it without asking the keeper**: the
//! abilities are modules of that crate, so [`Ability`], [`EventCore`], [`EventState`], [`Begin`], [`Aside`],
//! [`AbilityAsk`], [`AbilityKind`] and the two fakes are how its modules speak with each other, and may move into it when
//! it is begun. No other part is lent any of them, and `tools/game_contracts.py` takes none as an answer to another part.
//! **[`AroundAnEvent`] alone is shared**: the event manager puts it together and lends it, so a change of it is the
//! keeper's.
//!
//! **What an event asks of its abilities in its step**, in this order (`EventInstance.step()` and `_tick()`):
//!
//! | When | It calls |
//! |---|---|
//! | its move is proposed | [`Ability::before_its_step`] of each |
//! | its clocks have gone on, its notice is not settled yet | [`Ability::mind_the_notice`], of the one that [`Ability::keeps_the_notice`] or else of each; not while it waits, nor once the notice has run, nor where the core holds the clock itself (it warns by how near she is and does not see her) |
//! | the notice is settled | by [`Ability::is_its_warning_over`] where one answers, else by the clock |
//! | then, whatever it does | [`Ability::go_on_beside_it`] of each |
//! | it is on its way out | [`Ability::step_leaving`] of each, the departure standing first of those that have one, and nothing below |
//! | she is held in talk ([`AbilityAsk::IsChatting`]) | [`Ability::step`] of the [`AbilityKind::Hold`] alone, and nothing below |
//! | else | [`Ability::step`] of each that [`Ability::is_stepped`]; then [`Begin::TheGuardsChase`] for a barrier whose guard is after her; then it may be over by its time, but for [`AbilityAsk::MenAreOut`] |
//! | the move is where it wants to go | [`Ability::check_its_step`] of each |
//! | the move is made | [`Ability::after_its_step`] of each |
//! | at the end | [`Ability::shows`] of each, into what others and the look read |
//!
//! What the manager does with the whole of it is [`crate::LiveEvent`], which `an-event` implements as well; what the kit
//! puts together it hands over as [`crate::MakesEvents`].

use crate::{
    BabyNow, ChaseWays, EventNow, EventPhase, EventSeen, EventWord, Fronts, GoesOnBy,
    GroundAndPlans, HerNow, HerOnTheStreet, HerOrder, HutLines, InView, LaysLegs, LiveEvents,
    MayGoOn, PassersBy, PastHer, Turns, WayFinder, sees_along,
};
use base::{GroundShape, Json, RunTrace, Vec2};
use facts::{EventId, MoveId, WorldMap};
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
    /// The event stands where it was made and has had no step: a flock scatters round its place. Asked once, before the
    /// event is seen by anybody and before a save is given back.
    fn is_set_down(&mut self, _core: &dyn EventState) {}
    /// Its turn, in the order of the kit's list.
    ///
    /// **Nobody but the route's walk drives the route.** In the old game four behaviors called it from their own turn;
    /// here the kit puts the walk ([`AbilityKind::RouteWalk`]) at that place of the list and the walk decides by itself
    /// whether it goes: right **before** the pursuit, and then only while the event waits; right **after** the
    /// investigation, and then only while [`AbilityAsk::StandsForHer`] is no; right after the run from a notice, and then
    /// only once it neither waits nor holds still through its telegraph; right after the run that a place sets off. A row
    /// with none of these has it where it stood.
    ///
    /// **A car and its route are one ability**, since the car reads the way ahead and the route drives beside its lane as
    /// far as the car says. The one box is of kind [`AbilityKind::CarDriving`], stands where the walk would, and answers
    /// for both; a row that drives and has no route is the car alone.
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64);
    /// Before anything of the event's step: a car notes how it stands and looks ahead.
    fn before_its_step(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
    }
    /// Whether the clock of the notice is its alone: the warning that runs only while she sees it.
    fn keeps_the_notice(&self) -> bool {
        false
    }
    /// The notice's clock has gone on by `delta` and is not settled yet: a warning that runs while she sees it runs on, a
    /// pursuit that stands at her holds it ([`EventCore::hold_the_notice`]).
    fn mind_the_notice(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
    }
    /// Whether the event's warning is over, `None` where that is the clock's to say.
    fn is_its_warning_over(&self) -> Option<bool> {
        None
    }
    /// What goes on beside the event whatever it does itself: the far guard of a barrier walks away.
    fn go_on_beside_it(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
    }
    /// The event has come where its step would bring it and the move is not made yet
    /// ([`facts::MoveProposal`], by [`EventState::its_move`]). `ends_its_route` where the route ran out in this step. A car
    /// that may not go on takes its step back, and answers false where the route is not over after all.
    fn check_its_step(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        ends_its_route: bool,
    ) -> bool {
        ends_its_route
    }
    /// The move is made: a car's body turns after it.
    fn after_its_step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>) {}
    /// Its turn once the event is on its way out.
    fn step_leaving(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
    }
    /// The event has just been put down out of a vehicle and is lent the crowd ([`EventWord::GotOutOf`]): the grab
    /// turns its man to the one he is after, so that his first picture has him looking there.
    fn look_as_put_down(
        &mut self,
        _core: &mut dyn EventCore,
        _crowd: &crate::CrowdAtHand<'_>,
        _on: &mut GroundAndPlans<'_>,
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
    /// She meets the event: it steps aside and answers with the push it gives her, `None` for an ability that is not met.
    /// The one that is met tells the bump ([`crate::Told::CrowdBumped`]).
    fn meet_her(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
    ) -> Option<Vec2> {
        None
    }
    /// Whether the event ends her day with her here, `None` where that is not this ability's to say. A car that does says
    /// it for the whole event: neither the row's deadly reach nor the event's phase counts beside it.
    fn strikes(
        &self,
        _core: &dyn EventState,
        _world: &dyn WorldMap,
        _her: &HerNow,
    ) -> Option<bool> {
        None
    }
    /// Whether its own way brings its deadly reach over her where she stands.
    fn will_strike(&self, _core: &dyn EventState, _world: &dyn WorldMap, _her: &HerNow) -> bool {
        false
    }
    /// Whether the car that drives comes at her where she stands within its horn's time: what raises the mark over her head.
    fn closes_on(&self, _core: &dyn EventState, _world: &dyn WorldMap, _her: &HerNow) -> bool {
        false
    }
    /// How loud the event is now in place of what its row says, a second; `None` leaves it to the row. The first that
    /// answers decides, in the order of the list: a car that waits for its man and a warning she has not seen are
    /// silent, an officer who stopped her fades, a guard's chat has its own. Where she is stands in the core.
    fn loudness(&self, _core: &dyn EventState) -> Option<f64> {
        None
    }
    /// What it adds at `at` beside the event's own noise: somebody she startled cries out.
    fn adds_at(&self, _core: &dyn EventState, _at: Vec2) -> f64 {
        0.0
    }
    /// How far each bird of a flock is heard. The event's noise is then the sum over [`EventSeen::flock`], each with its
    /// share, in that order.
    fn bird_reach(&self) -> Option<f64> {
        None
    }
    /// How fast it takes the event away, in px a second, `None` for all but the departure. The core asks it to know
    /// whether an event that is over walks off or is gone at once ([`EventCore::be_done`]). A guard who left his barrier
    /// ([`AbilityAsk::HasLeftItsBody`]) goes at the speed he chased at, since the row of a barrier has none of its own.
    fn leaves_at(&self, _core: &dyn EventState) -> Option<f64> {
        None
    }
    /// Whether a car stands clear of her where it is, so that its solid body may come down there; `None` for all that is
    /// no car. The core asks it as the event is made and at each step until the body is down: **it never comes down round
    /// her**. From then on the body lies under the car the way it heads, and nobody has to turn it.
    fn is_clear_of_her(&self, _core: &dyn EventState) -> Option<bool> {
        None
    }
    /// It writes its share of what others and the look read, over what the core has written: the men a car still owes and
    /// has out, whom a man holds, each bird, who stands where at a barrier, that it is quiet or at her. Called for each in
    /// the list's order at the end of the event's step and after whatever else changed the event.
    fn shows(&self, _now: &mut EventNow, _seen: &mut EventSeen) {}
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
    /// The officer goes `px` back along the way he came; false where he has none left, and then he is gone. The departure
    /// asks it in the middle of its own turn.
    fn walk_back(
        &mut self,
        _core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        _px: f64,
    ) -> bool {
        false
    }
    /// The way the event came, the oldest place first and its own last; empty for one that keeps none.
    fn trail(&self) -> &[Vec2] {
        &[]
    }
    /// The event leaves the world: the hut in whose line it stands, whose place the manager gives back.
    fn leave_the_world(&mut self) -> Option<facts::GateId> {
        None
    }
    /// What it keeps while its plan is out of the world, `None` for nothing; the core writes it under
    /// [`AbilityKind::saved_as`]. An ability that keeps state and does not write it comes back fresh, and nothing says so.
    /// A moment on the event's clock is written as how long ago it is, so the core is lent.
    fn save(&self, _core: &dyn EventState) -> Option<Json> {
        None
    }
    /// The event was given back its clocks and how far it had come: the walk sets it there on its route, which is as an
    /// advance of no time. Before any [`Ability::restore`], and only for an event that had begun.
    fn stand_on_its_route(&mut self, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {}
    /// It is given what the event's save holds of its kind, and is not called where that is nothing: what it would write
    /// itself, made anew, is not asked. The barrier whose guard had gone makes the event only its barrier again here.
    fn restore(&mut self, _state: &Json, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {}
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

impl AbilityKind {
    /// The name its state stands under in the save of its event: its old class's.
    pub fn saved_as(self) -> &'static str {
        match self {
            Self::SeenWarning => "EventSeenWarning",
            Self::Unreachable => "EventUnreachable",
            Self::Trail => "EventTrail",
            Self::Hold => "EventHold",
            Self::Bump => "EventBump",
            Self::SetOffRun => "EventSetOffRun",
            Self::NoticeRun => "EventNoticeRun",
            Self::Pursuit => "EventPursuit",
            Self::Investigation => "EventInvestigation",
            Self::Grab => "EventGrab",
            Self::Officer => "EventOfficer",
            Self::Flock => "EventFlock",
            Self::BarrierPost => "EventBarrierPost",
            Self::CarDriving => "EventCarDriving",
            Self::RouteWalk => "EventRouteWalk",
            Self::Departure => "EventDeparture",
        }
    }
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
    /// The car that looks for her stands for her: the other half of the above, so that an event with no such car says no
    /// to both.
    StandsForHer,
    /// One of its men is still out, so it may not be over by its time.
    MenAreOut,
    /// The officer has reached her and stands with her.
    HasStoppedHer,
    /// She is held in talk, and she was before.
    IsChatting,
    HasChatted,
    /// The way to her is shut and it stands facing her before it goes.
    IsFacingHer,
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
    /// It is over and goes. With no way it goes as it can: on along its route, away from her, back along the way a man
    /// came ([`AbilityAsk::WalksBack`]), out of the barrier a guard left. **Where a way was chosen for it
    /// ([`EventWord::LeaveAlong`]) it hears this a second time, with the way**, after it began to go as it can or while it
    /// was going already.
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
    /// The guard comes back to his barrier, since she left his notice.
    BackAtTheBarrier,
    /// The guard holds her in talk.
    TheChat,
    /// It goes as one whose task is done: away from her at once.
    LeavingACompletedTask,
    /// It stands facing her this many seconds before it goes.
    FacingHerFirst(f64),
    /// It does not leave any more: a barrier stays though its guard went.
    NoLongerLeaving,
    /// One of the car's men is out, as this event.
    LettingOut(EventId),
    /// The man came out of this vehicle ([`EventWord::GotOutOf`]). The officer keeps it to call its other men off, and the
    /// one who takes a passer-by reads its row for the log in his first turn, when it is surely there. **The core has
    /// turned him away from the vehicle by now. To the one he is after he is turned here**, by the pursuit or the one who
    /// takes a passer-by, where there is one: he is drawn before his first turn and has to look there already.
    ComingOutOf(EventId),
    /// The rule it goes on by at the end of its route, and as it leaves.
    GoingOnBy(GoesOnBy),
    /// How long she has outrun it is forgotten.
    ForgettingHerRun,
}

impl Begin {
    /// Whether every ability is asked. These two concern more than one: the officer and the one who takes a passer-by, the
    /// route and the departure. Of all others the first that can begins it and nobody after it is asked.
    pub fn is_for_all(&self) -> bool {
        matches!(self, Self::ComingOutOf(_) | Self::GoingOnBy(_))
    }
}

/// The core of an event to read, and what the abilities of the same event answer.
///
/// **It knows where she is.** `an-event` puts it together for one turn and gives it the same she that the turn is lent, so
/// what the event begins or ends in that turn reads her without being handed her again. Where nothing changes
/// ([`Ability::save`], [`Ability::strikes`], [`Ability::loudness`]) it is lent this half alone, which asks for no more
/// than `&self` of the event.
pub trait EventState {
    fn id(&self) -> facts::EventId;
    fn row(&self) -> &Rc<EventDef>;
    fn place(&self) -> Vec2;
    fn heading(&self) -> Vec2;
    /// px covered since it began.
    fn travelled(&self) -> f64;
    fn phase(&self) -> EventPhase;
    /// Its row waits for her and no notice of it runs. **Not the same as [`EventPhase::Waiting`]**: a barrier whose guard
    /// is gone waits by this answer.
    fn is_waiting(&self) -> bool;
    /// Its telegraph or its notice runs. **Not the same as [`EventPhase::Telegraphing`]**: one that leaves before its
    /// notice is over still answers yes.
    fn is_telegraphing(&self) -> bool;
    /// It holds still through a telegraph that runs.
    fn is_telegraphing_still(&self) -> bool;
    /// Its telegraph or notice ended in the event itself, run out or cut short.
    fn notice_has_run(&self) -> bool;
    /// In the world, not on its way out, neither waiting nor telegraphing.
    fn is_past_its_warning(&self) -> bool;
    /// It warns by how near she is and not by a clock, until something sets it on her.
    fn warns_by_radius(&self) -> bool;
    /// Its notice is a warning it stands for or shows, and not its approach.
    fn notice_is_a_warning(&self) -> bool;
    fn is_standing_for_its_notice(&self) -> bool;
    /// Where one that closes on her stops until its notice is over, in px from her.
    fn charge_radius(&self) -> f64;
    /// Its noise reaches this place.
    fn field_reaches(&self, at: Vec2) -> bool;
    /// Where she is, as the turn was lent her.
    fn her(&self) -> Option<&HerNow>;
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
    /// Where its solid part stands: under it, or where a guard left it.
    fn body_place(&self) -> Vec2;
    /// A barrier's long side runs up the picture.
    fn runs_up(&self) -> bool;
    /// Where its stride is, for a step that is taken back.
    fn stride(&self) -> f64;
    /// Its line in the list of moves.
    fn its_move(&self) -> MoveId;
    /// It sees `to` along the straight line, its own body no hindrance.
    fn clear_line_to(&self, world: &dyn WorldMap, ways: &dyn WayFinder, to: Vec2) -> bool {
        ways.clear_line(
            world,
            self.place(),
            to,
            sees_along(self.row()),
            self.own_tiles(),
        )
    }
    /// Its warning, or the men it would let out, would stand whole in her picture.
    fn would_stand_in_her_view(&self, around: &AroundAnEvent<'_>) -> bool;
    /// How much of what it draws is in her picture, 0 to 1.
    fn share_in_her_view(&self, around: &AroundAnEvent<'_>) -> f64;
    /// Wherever its men may get out is far enough from her, and somebody they could take is near enough to there.
    fn would_let_its_men_out_clear_of_her(&self, around: &AroundAnEvent<'_>) -> bool;
    fn has_someone_to_take(&self, around: &AroundAnEvent<'_>) -> bool;
    /// Another ability of the same event says something, is asked for its band's tiles, or steps out of her way: the
    /// calls of the same names on [`Ability`].
    fn says(&self, ask: AbilityAsk) -> bool;
    fn tiles_under_the_band(&self) -> Vec<base::Cell>;
    fn trail(&self) -> &[Vec2];
}

/// The core of an event as an ability changes it while it runs, and the abilities beside it.
pub trait EventCore: EventState {
    /// It stands here, wherever it came from. That is no way covered.
    fn arrive_at(&mut self, at: Vec2);
    /// It covered `px` more of its way, which its stride goes by.
    fn cover(&mut self, px: f64);
    /// It goes `by`, as the ground lets it, has covered the length of what it moved, and says how far that is. Who counts
    /// another length asks the way-finder itself, then calls [`EventCore::arrive_at`] and [`EventCore::cover`].
    fn step_by(&mut self, by: Vec2, around: &AroundAnEvent<'_>) -> f64;
    fn turn_to(&mut self, heading: Vec2);
    /// Its walk goes on along these points, the first of which is where it ends now and is not added again. What it covered
    /// counts on.
    fn walk_on(&mut self, points: Vec<Vec2>);
    /// Its walk is these points from here on, and what it covered starts at 0.
    fn walk_anew(&mut self, points: Vec<Vec2>);
    /// The step is taken back: it faces so, has covered this much, its stride is there again, and it stood still.
    fn take_back_its_step(&mut self, heading: Vec2, travelled: f64, stride: f64);
    /// It is inside a hut, drawn nowhere, standing at `at`; and out again at `at`, drawn from there at once.
    fn go_inside(&mut self, at: Vec2);
    fn come_out(&mut self, at: Vec2);
    /// It is drawn from where it stands at once, and not slid there from the step before.
    fn appear_where_it_stands(&mut self);
    /// Its solid part stays here while it walks away; `None` takes it along again.
    fn pin_its_body(&mut self, at: Option<Vec2>);
    /// Its guard is gone for good: [`EventPhase::BarrierAlone`], and its notice is over.
    fn be_only_its_barrier(&mut self);
    /// It is in this phase and nothing else happens. An event that is over ends by [`EventCore::be_done`].
    fn go_to(&mut self, phase: EventPhase);
    /// The clock of its notice stands still in this step.
    fn hold_the_notice(&mut self);
    fn wait_for_her_again(&mut self);
    /// It noticed her: its notice's clock starts now, and a notice of no length is over at once.
    fn notice_her(&mut self);
    /// Its warning at her went up ([`crate::Told::PursuitWarned`]), and its charge began
    /// ([`crate::Told::PursuitBegan`]). Each is told once however often it is said, and only for a row whose charges are
    /// counted.
    fn warning_went_up(&mut self, on: &mut GroundAndPlans<'_>);
    fn charge_began(&mut self, on: &mut GroundAndPlans<'_>);
    /// Its charge was told and over before it left the world, so nothing of it is told again.
    fn charge_is_over(&mut self);
    /// It is over, and nothing where it is so already. The charge ends, which is told ([`crate::Told::PursuitEnded`]).
    /// Then it parks where its row parks and `may_park` is true; or it is gone at once where nothing takes it away
    /// ([`Ability::leaves_at`]) or it leaves something behind; or it is [`EventPhase::Leaving`] and the departure begins
    /// ([`Begin::Leaving`] with no way).
    ///
    /// The phase is the new one as this returns. **The departure begins once the ability that says this has ended its
    /// turn**, so that it can ask that one too: the officer who stopped her ends the event himself and is the one who says
    /// that he walks back. So nothing that hangs on the way out may follow this call in the same turn.
    fn be_done(&mut self, may_park: bool, on: &mut GroundAndPlans<'_>);
    /// Its route ran out: [`EventCore::be_done`] at once, or for a car in the middle of its step once that is checked
    /// ([`Ability::check_its_step`]). One that comes back to the end of its route is in no step, and parks there at once.
    fn end_its_route(&mut self, on: &mut GroundAndPlans<'_>);
    /// She shook it off: it is over, and the end of its charge says so (`shaken_off`).
    fn give_up(&mut self, on: &mut GroundAndPlans<'_>);
    /// The way to her is shut: it is over, she has not outrun it, and it stands facing her for 1.2 s before it goes
    /// ([`Begin::FacingHerFirst`], right after [`Begin::Leaving`] and as late as that).
    fn is_shut_off(&mut self, on: &mut GroundAndPlans<'_>);
    /// Its man reached her: [`EventPhase::Stopped`], and its charge caught her ([`crate::Told::PursuitCaught`]). The
    /// officer calls the other men of his car off himself ([`AroundAnEvent::to_others`]).
    fn stopped_her(&mut self, on: &mut GroundAndPlans<'_>);
    /// Another ability of the same event begins something, at once and within this call. False where the event has none
    /// that can. See [`Begin::is_for_all`] for who is asked.
    fn begin(&mut self, what: Begin, on: &mut GroundAndPlans<'_>) -> bool;
    fn step_aside(&mut self, aside: Aside, around: &mut AroundAnEvent<'_>) -> Option<Vec2>;
    fn walk_back(&mut self, around: &mut AroundAnEvent<'_>, px: f64) -> bool;
}

/// What an event's step is lent: her, the ground, the other events, the crowd it may ask, and the lists to tell by. There
/// are no draws among it: an event takes none that anybody else shares ([`crate::MakesEvents`]).
pub struct AroundAnEvent<'a> {
    /// `None` while she is nobody's: behind the title and until she has stepped out of her door. Then nobody notices her.
    pub her: Option<&'a HerNow>,
    /// What she is to a vehicle, and what has landed on her meter.
    pub on_the_street: &'a HerOnTheStreet,
    pub baby: &'a BabyNow,
    /// What the last picture found of everything that charges her, for the event's caret ([`crate::expected_impact`]);
    /// `None` before the first of the day.
    pub lands: Option<&'a crate::AllThatLands>,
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
    /// This event's own way round to her, which the root keeps for it.
    pub chase: &'a mut dyn ChaseWays,
    pub may_go_on: &'a dyn MayGoOn,
    pub legs: &'a dyn LaysLegs,
    pub turns: &'a dyn Turns,
    pub past_her: &'a dyn PastHer,
    pub fronts: &'a dyn Fronts,
    /// The street's lamps, for whether its own burns.
    pub lamps: &'a crate::LampsNow,
    /// Where the resistance's arrow points in this step, for the placards of a protest; the resistance steps before the
    /// events. `None` where it points nowhere.
    pub placards_point_at: Option<&'a Vec2>,
    /// The traffic lights as the crowd left them in the step before: its keeper advances them, and the events step first.
    pub lights: &'a facts::TrafficSignals,
    pub passers_by: &'a mut dyn PassersBy,
    pub huts: &'a mut dyn HutLines,
    pub orders: &'a mut Vec<HerOrder>,
    /// The run log, line for line that of the old game.
    pub trace: &'a mut RunTrace,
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
    pub her: Option<HerNow>,
    pub is_waiting: bool,
    pub is_telegraphing: bool,
    pub notice_has_run: bool,
    pub warns_by_radius: bool,
    pub stands_for_its_notice: bool,
    pub charge_radius: f64,
    /// Its noise reaches so far, and this much of it is in her picture; its men would be clear of her and find somebody.
    pub heard: f64,
    pub share_in_view: f64,
    pub may_let_men_out: bool,
    pub stride: f64,
    /// It is inside a hut.
    pub is_inside: bool,
    pub its_move: MoveId,
    /// What it was told of its charge and its end, in order.
    pub ended: Vec<CoreWord>,
    pub trail: Vec<Vec2>,
}

/// What a [`FakeCore`] was told, by the name of the call.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum CoreWord {
    NoticedHer,
    WarningWentUp,
    ChargeBegan,
    ChargeIsOver,
    Done { may_park: bool },
    RouteEnded,
    GaveUp,
    ShutOff,
    StoppedHer,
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
            her: None,
            is_waiting: false,
            is_telegraphing: false,
            notice_has_run: true,
            warns_by_radius: false,
            stands_for_its_notice: false,
            charge_radius: 0.0,
            heard: 0.0,
            share_in_view: 1.0,
            may_let_men_out: true,
            stride: 0.0,
            is_inside: false,
            its_move: MoveId(0),
            ended: Vec::new(),
            trail: Vec::new(),
        }
    }
}

impl EventState for FakeCore {
    fn says(&self, ask: AbilityAsk) -> bool {
        self.says.contains(&ask)
    }
    fn tiles_under_the_band(&self) -> Vec<base::Cell> {
        Vec::new()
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
    fn is_waiting(&self) -> bool {
        self.is_waiting
    }
    fn is_telegraphing(&self) -> bool {
        self.is_telegraphing
    }
    fn is_telegraphing_still(&self) -> bool {
        self.is_telegraphing && self.row.holds_still()
    }
    fn notice_has_run(&self) -> bool {
        self.notice_has_run
    }
    fn is_past_its_warning(&self) -> bool {
        self.phase < EventPhase::Leaving && !self.is_waiting && !self.is_telegraphing
    }
    fn warns_by_radius(&self) -> bool {
        self.warns_by_radius
    }
    fn notice_is_a_warning(&self) -> bool {
        self.warns_by_radius || self.stands_for_its_notice
    }
    fn is_standing_for_its_notice(&self) -> bool {
        self.stands_for_its_notice && self.is_telegraphing
    }
    fn charge_radius(&self) -> f64 {
        self.charge_radius
    }
    fn field_reaches(&self, at: Vec2) -> bool {
        self.place.distance_to(at) < self.heard
    }
    fn her(&self) -> Option<&HerNow> {
        self.her.as_ref()
    }
    fn body_place(&self) -> Vec2 {
        self.body_at.unwrap_or(self.place)
    }
    fn runs_up(&self) -> bool {
        self.axis.y().abs() > self.axis.x().abs()
    }
    fn stride(&self) -> f64 {
        self.stride
    }
    fn its_move(&self) -> MoveId {
        self.its_move
    }
    fn would_stand_in_her_view(&self, _around: &AroundAnEvent<'_>) -> bool {
        self.share_in_view >= 1.0
    }
    fn share_in_her_view(&self, _around: &AroundAnEvent<'_>) -> f64 {
        self.share_in_view
    }
    fn would_let_its_men_out_clear_of_her(&self, _around: &AroundAnEvent<'_>) -> bool {
        self.may_let_men_out
    }
    fn has_someone_to_take(&self, _around: &AroundAnEvent<'_>) -> bool {
        self.may_let_men_out
    }
    fn trail(&self) -> &[Vec2] {
        &self.trail
    }
}

impl EventCore for FakeCore {
    fn step_aside(&mut self, aside: Aside, _around: &mut AroundAnEvent<'_>) -> Option<Vec2> {
        match aside {
            Aside::Beside { on_its_way, .. } => Some(on_its_way),
            Aside::GoesBackTo(_) | Aside::StepsBack { .. } => None,
        }
    }
    fn arrive_at(&mut self, at: Vec2) {
        self.place = at;
    }
    fn cover(&mut self, px: f64) {
        self.travelled += px;
    }
    fn step_by(&mut self, by: Vec2, _around: &AroundAnEvent<'_>) -> f64 {
        self.arrive_at(self.place + by);
        self.cover(by.length());
        by.length()
    }
    fn turn_to(&mut self, heading: Vec2) {
        self.heading = heading;
    }
    fn walk_on(&mut self, points: Vec<Vec2>) {
        self.walks.extend(points.into_iter().skip(1));
    }
    fn walk_anew(&mut self, points: Vec<Vec2>) {
        self.walks = points;
        self.travelled = 0.0;
    }
    fn take_back_its_step(&mut self, heading: Vec2, travelled: f64, stride: f64) {
        self.heading = heading;
        self.travelled = travelled;
        self.stride = stride;
    }
    fn go_inside(&mut self, at: Vec2) {
        self.is_inside = true;
        self.place = at;
    }
    fn come_out(&mut self, at: Vec2) {
        self.is_inside = false;
        self.place = at;
    }
    fn appear_where_it_stands(&mut self) {}
    fn pin_its_body(&mut self, at: Option<Vec2>) {
        self.body_at = at;
    }
    fn be_only_its_barrier(&mut self) {
        self.phase = EventPhase::BarrierAlone;
        self.is_waiting = self.row.waits_for_her();
    }
    fn go_to(&mut self, phase: EventPhase) {
        self.phase = phase;
    }
    fn hold_the_notice(&mut self) {}
    fn wait_for_her_again(&mut self) {
        self.phase = EventPhase::Waiting;
        self.is_waiting = true;
        self.is_telegraphing = false;
    }
    fn notice_her(&mut self) {
        self.phase = EventPhase::Telegraphing;
        self.is_waiting = false;
        self.is_telegraphing = true;
        self.ended.push(CoreWord::NoticedHer);
    }
    fn warning_went_up(&mut self, _on: &mut GroundAndPlans<'_>) {
        self.ended.push(CoreWord::WarningWentUp);
    }
    fn charge_began(&mut self, _on: &mut GroundAndPlans<'_>) {
        self.ended.push(CoreWord::ChargeBegan);
    }
    fn charge_is_over(&mut self) {
        self.ended.push(CoreWord::ChargeIsOver);
    }
    fn be_done(&mut self, may_park: bool, _on: &mut GroundAndPlans<'_>) {
        self.phase = EventPhase::Leaving;
        self.ended.push(CoreWord::Done { may_park });
    }
    fn end_its_route(&mut self, _on: &mut GroundAndPlans<'_>) {
        self.phase = EventPhase::Leaving;
        self.ended.push(CoreWord::RouteEnded);
    }
    fn give_up(&mut self, _on: &mut GroundAndPlans<'_>) {
        self.phase = EventPhase::Leaving;
        self.ended.push(CoreWord::GaveUp);
    }
    fn is_shut_off(&mut self, _on: &mut GroundAndPlans<'_>) {
        self.phase = EventPhase::Leaving;
        self.ended.push(CoreWord::ShutOff);
    }
    fn stopped_her(&mut self, _on: &mut GroundAndPlans<'_>) {
        self.phase = EventPhase::Stopped;
        self.ended.push(CoreWord::StoppedHer);
    }
    fn begin(&mut self, what: Begin, _on: &mut GroundAndPlans<'_>) -> bool {
        self.begun.push(what);
        self.can_begin
    }
    fn walk_back(&mut self, _around: &mut AroundAnEvent<'_>, _px: f64) -> bool {
        false
    }
}
