//! What is sent to her while she walks, as the manager, the resistance and the day ask for it. Implemented by
//! `the-event-manager`.

use crate::{
    BuildsPlans, Comes, DawnsDraw, DayReach, EventsAtHand, FrontOrder, Fronts, GroundAndPlans,
    GroundForRows, HerNow, InView, LaysLegs, LocationId, MayGoOn, Owed, OwnsWarnings, PlaceBook,
    PlaceJudge, Told, Warned, WarningBoard, WarningId, WayFinder, WayOnFoot, WhatStands, WhereToStart,
    WorkClock,
};
use base::{Cell, RunTrace, Vec2};
use facts::{EventId, EventPlan, FireStreets, PlanId, RouteTree, RunState, TutorialRoute};
use rows::{DaySpec, EventCatalogue, EventDef, PictureSizes};
use std::rc::Rc;

/// Everything who sends things to her asks, lent for one call. The root puts it together from the parts it owns in
/// separate fields; nothing of it is kept.
///
/// The three hardest askers stand as calls against it in `tests/sent_to_her.rs` of this crate.
pub struct AroundHer<'a> {
    pub her: &'a HerNow,
    pub rows: &'a EventCatalogue,
    /// How large everything is drawn, for whether a thing is out of her picture ([`rows::event_boxes`]).
    pub sizes: &'a PictureSizes,
    /// The day's routes, as questions: what lies ahead of her on them. `None` for a walk that grows none, the escape's.
    pub routes: Option<&'a RouteTree>,
    /// The first day's way with its lessons; `None` on every other day.
    pub first_days_route: Option<&'a TutorialRoute>,
    /// Where a house may burn today, empty where the day keeps no street open for an engine. A fire on her way is laid
    /// on one of them only where it is about as near as the nearest front of all.
    pub fires: &'a FireStreets,
    /// The run. **Only the resistance changes it**, in the middle of its step: the arc of a block goes on now, and the
    /// answer decides whether the market goes at all; a step is done or failed; the package is taken up or put down; a
    /// tile of an alley is used; something is left standing for the days that come. What it reads next in the same call reads the change, and the line the change writes in
    /// the log stands before its own. It tells each change it makes ([`crate::Told::ResistanceStepCompleted`] and its
    /// like), and the root changes nothing for it again.
    pub run: &'a mut RunState,
    pub view: &'a dyn InView,
    /// The crowd's people, lent on with the word to a man a vehicle lets out ([`crate::CrowdAtHand`]).
    pub passers_by: &'a dyn crate::PassersBy,
    pub ways: &'a dyn WayFinder,
    pub starts: &'a dyn WhereToStart,
    pub ground: &'a dyn GroundForRows,
    pub builds: &'a dyn BuildsPlans,
    pub legs: &'a dyn LaysLegs,
    pub fronts: &'a dyn Fronts,
    /// As in [`crate::AroundAnEvent::lands`], lent on by the manager too.
    pub lands: Option<&'a crate::AllThatLands>,
    /// As in [`crate::AroundAnEvent::lights`], which the manager lends on out of this.
    pub lights: &'a facts::TrafficSignals,
    pub clock: &'a dyn WorkClock,
    /// The ground of now and the day's plans: what she stands among, and what is changed. What happened is told there.
    pub on: GroundAndPlans<'a>,
    pub judge: &'a mut dyn PlaceJudge,
    pub book: &'a mut dyn PlaceBook,
    pub draw: &'a mut dyn DawnsDraw,
    pub reach: &'a mut dyn DayReach,
    pub events: &'a mut dyn EventsAtHand,
    /// The warnings that are up.
    pub warnings: &'a mut WarningBoard,
    /// What is asked of the house fronts. `houses` carries it out right after the part that asked
    /// ([`crate::StepPart::FrontOrders`]).
    pub fronts_do: &'a mut Vec<FrontOrder>,
    pub trace: &'a mut RunTrace,
}

/// Who sends things to her. The manager calls the first five in its own order ([`crate::EVENTS_STEP`]); the other calls
/// come from the day's beginning and from the resistance, before the events' step.
///
/// It is also what answers [`MayGoOn`], and for the warnings it put up.
pub trait SendsToHer: MayGoOn + OwnsWarnings {
    /// Units near her are drawn and stand in the world before she can see their ground.
    fn draw_what_comes_near(&mut self, around: &mut AroundHer<'_>);
    /// What her walk is owed is laid on her way ahead, off her picture.
    fn site_what_is_on_her_way(&mut self, delta: f64, around: &mut AroundHer<'_>);
    /// What the director's clock is due to send goes out.
    fn place_what_is_owed(&mut self, delta: f64, around: &mut AroundHer<'_>);
    /// What waits out of her sight sets off.
    fn watch_what_sets_off(&mut self, around: &mut AroundHer<'_>);
    /// The men of a vehicle that has stopped get out.
    fn let_the_officers_out(&mut self, around: &mut AroundHer<'_>);

    /// Which encounters she sees, is touched by and passes, for the counts.
    fn watch_the_encounters(&mut self, delta: f64, around: &mut AroundHer<'_>);
    /// This one ended her day: the encounter with it is looked at once more, so that it is counted
    /// ([`crate::EventsPart::HardFails`]). It counts no time.
    fn caught_by(&mut self, event: EventId, around: &mut AroundHer<'_>);
    /// A day begins with her at the door. **The judge lent here holds the day's poster walls already**: the fronts a row
    /// may stand at are read now and kept, so with walls handed over afterwards no crew is laid all day.
    fn begin_day(&mut self, spec: &DaySpec, around: &mut AroundHer<'_>);
    /// The day is over, and with it every encounter that was still open. **The answer is what influenced her and was never
    /// seen**, under the day it was: whoever runs the day hands it on at that moment.
    fn end_day(&mut self) -> Vec<Told>;
    /// What it will send her on the first day's route on her way to the park, as it stands before she sets off, each as a
    /// plan that is on no list: the opening shot shows him where he will come from. Asking sends and spends nothing. Empty
    /// on a day with no such lesson and once he was sent.
    fn what_the_route_will_send(&self, around: &AroundHer<'_>) -> Vec<EventPlan>;
    /// How many things her walk is still owed.
    fn owed(&self) -> u32;
    /// Something asked for by the resistance, the day or a dev flag.
    fn ask(&mut self, ask: SendAsk, around: &mut AroundHer<'_>) -> Sent;
}

/// Says whether she can get to a place fixed for her, by a way of the kind asked for, while the city is
/// still being drawn. The ground along her way is drawn for it, a few passes at most, and after each `still_stands` says whether the place is one to go to after all.
/// Implemented by `dawn-phases`, asked by `resistance`. Replaces `src/events/model/way_confirmation.gd`.
pub trait ConfirmsAWay {
    fn a_way_stands(
        &mut self,
        tile: Cell,
        by: WayOnFoot,
        still_stands: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
        around: &mut AroundHer<'_>,
    ) -> bool;
    /// **The plans her walk is owed out of the units drawn for the ways asked about**, each told once: a row a unit draws
    /// for her walk and gives no place (the poster crew). They are on the day's list and stand nowhere until who sends
    /// things to her lays them on her way, so whoever runs the day takes them after the part that asked and hands each on
    /// ([`SendAsk::OnHerWay`]), as the manager does with those of its own draws. Whoever draws nothing owes nothing.
    fn take_what_her_walk_is_owed(&mut self) -> Vec<PlanId> {
        Vec::new()
    }
}

/// Confirms every way, or none, once `still_stands` agrees.
#[derive(Clone, Copy, Debug)]
pub struct FakeConfirms(pub bool);

impl ConfirmsAWay for FakeConfirms {
    fn a_way_stands(
        &mut self,
        _tile: Cell,
        _by: WayOnFoot,
        still_stands: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
        around: &mut AroundHer<'_>,
    ) -> bool {
        self.0 && still_stands(around)
    }
}

/// What may be asked of who sends things to her, and when whoever runs the day asks it.
#[derive(Clone, Debug)]
pub enum SendAsk {
    /// The walk home is owed its things. Asked as the baby falls asleep, on a day that owes her a return
    /// ([`crate::Told::ReturnBegan`]); a second ask of the same day is [`Sent::Nothing`].
    OweTheReturn,
    /// Somebody comes for a torn poster. Asked in the step it is torn; [`Sent::Nothing`] while one is on his way or on a
    /// day that sends nobody.
    APursuer,
    /// A loudspeaker mast goes up on one of these tiles. Asked by the resistance in any step, and again while it is
    /// [`Sent::Nothing`].
    AMast(Vec<Cell>),
    /// The ground round here is drawn at once, for a target that needs it to stand. **Asked once at her start as well**,
    /// after the day began and before its first step, with the stream radius and twice the draws' reach: what stands round
    /// her door is there as she comes out.
    TheGroundRound(Vec2, f64),
    /// The next so many units of what [`SendAsk::TheGroundRound`] draws, in its order, for a dawn that is made in pieces.
    /// [`Sent::Nothing`] once all of them are drawn.
    AFewOfTheGroundRound(Vec2, f64, u32),
    /// One of these rows waits on her route, `just_ahead` or anywhere on it. Asked as a mark is read. A row that stands at
    /// a front is laid only where the street's judge was handed the day's poster walls; without them it is owed for ever.
    OnHerRoute {
        rows: Vec<Rc<EventDef>>,
        size: u32,
        just_ahead: bool,
    },
    /// This plan, which a unit drew for her walk and which has no place yet, is laid on her way like those the dawn left
    /// her walk ([`ConfirmsAWay::take_what_her_walk_is_owed`]). Each plan is asked for once: one asked for twice waits
    /// twice. It needs the poster walls as [`SendAsk::OnHerRoute`] does.
    OnHerWay(PlanId),
    /// This plan takes a section of a street over. Asked in the step of the task that needs it.
    InASection(LocationId, Box<EventPlan>),
    /// What she never met is lit once as she comes home. Asked once, with where she stands as a won day ends, before
    /// what the day leaves behind is written down.
    WhatSheNeverMet(Vec2),
    /// This row, every so many seconds: the flag `--force`. **Asked before [`SendsToHer::begin_day`]**; after it the day's
    /// own things still come, at this row's pace.
    Force(Rc<EventDef>, f64),
    /// Her route holds what this bag holds and nothing the day would have sent her: a staged scene's, asked once her walk
    /// has begun.
    ARouteFrom(RouteBag),
}

/// What a staged scene owes her route, in place of what the day would send her.
#[derive(Clone, Debug)]
pub struct RouteBag {
    /// The bag its things are drawn from, one marble each, and filled with again once it is empty.
    pub marbles: Vec<Rc<EventDef>>,
    /// What is drawn from before that bag.
    pub before: Vec<Rc<EventDef>>,
    /// How many things her route is owed.
    pub owed: u32,
    /// After how many seconds of walking the first is due, `None` for a wait as long as any other.
    pub first_after: Option<f64>,
}

/// What came of it.
#[derive(Clone, Debug, PartialEq)]
pub enum Sent {
    /// Nothing could be placed; asked again another step.
    Nothing,
    /// It is owed and will come.
    Owed,
    /// The next things on her route are these, each by its name in the log, as they lie in the bag they are drawn from. An answer to
    /// [`SendAsk::OnHerRoute`], for whoever asked writes that line.
    NextOnHerRoute(Vec<String>),
    Placed(Vec<PlanId>),
}

/// Sends nothing, writes down what it was asked, and lets everything go on.
#[derive(Clone, Debug, Default)]
pub struct FakeSender {
    pub asked: Vec<SendAsk>,
    pub answer: Option<Sent>,
    /// The plan it lays on the next ask for a mast or in a section, which it then answers with, in place of `answer`.
    pub lays: Option<EventPlan>,
    pub steps: u32,
    pub warnings_due: Vec<WarningId>,
    pub caught_by: Vec<EventId>,
    /// What it says the first day's route will send.
    pub will_send: Vec<EventPlan>,
    pub days_begun: u32,
    /// The parts of a step it was asked for, in the order they were asked.
    pub calls: Vec<&'static str>,
}

impl MayGoOn for FakeSender {
    fn may_take(
        &self,
        _on: WhatStands<'_>,
        _rule: crate::GoesOnBy,
        _row: &Rc<EventDef>,
        _leg: &[Vec2],
    ) -> bool {
        true
    }
}

impl OwnsWarnings for FakeSender {
    fn comes(&mut self, _warning: &Warned, id: WarningId, _around: &mut AroundHer<'_>) -> Comes {
        self.warnings_due.push(id);
        Comes::Never
    }
    fn search_again(&mut self, _owed: Owed, _around: &mut AroundHer<'_>) {}
    fn was_withdrawn(&mut self, _warning: &Warned, _id: WarningId, _around: &mut AroundHer<'_>) {}
}

impl SendsToHer for FakeSender {
    fn draw_what_comes_near(&mut self, _around: &mut AroundHer<'_>) {
        self.steps += 1;
        self.calls.push("draw");
    }
    fn site_what_is_on_her_way(&mut self, _delta: f64, _around: &mut AroundHer<'_>) {
        self.calls.push("site");
    }
    fn place_what_is_owed(&mut self, _delta: f64, _around: &mut AroundHer<'_>) {
        self.calls.push("place");
    }
    fn watch_what_sets_off(&mut self, _around: &mut AroundHer<'_>) {
        self.calls.push("sets off");
    }
    fn let_the_officers_out(&mut self, _around: &mut AroundHer<'_>) {
        self.calls.push("officers");
    }
    fn watch_the_encounters(&mut self, _delta: f64, _around: &mut AroundHer<'_>) {
        self.calls.push("encounters");
    }
    fn caught_by(&mut self, event: EventId, _around: &mut AroundHer<'_>) {
        self.caught_by.push(event);
    }
    fn begin_day(&mut self, _spec: &DaySpec, _around: &mut AroundHer<'_>) {
        self.days_begun += 1;
    }
    fn end_day(&mut self) -> Vec<Told> {
        Vec::new()
    }
    fn what_the_route_will_send(&self, _around: &AroundHer<'_>) -> Vec<EventPlan> {
        self.will_send.clone()
    }
    fn owed(&self) -> u32 {
        0
    }
    fn ask(&mut self, ask: SendAsk, around: &mut AroundHer<'_>) -> Sent {
        let is_for_a_plan = matches!(ask, SendAsk::AMast(_) | SendAsk::InASection(..));
        self.asked.push(ask);
        if is_for_a_plan && let Some(plan) = self.lays.take() {
            return Sent::Placed(vec![around.on.plans.add(plan)]);
        }
        self.answer.clone().unwrap_or(Sent::Nothing)
    }
}
