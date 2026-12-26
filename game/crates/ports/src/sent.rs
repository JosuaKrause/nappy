//! What is sent to her while she walks, as the manager, the resistance and the day ask for it. Implemented by
//! `events-sent-to-her`.

use crate::{
    BuildsPlans, DawnsDraw, DayReach, EventsAtHand, Fronts, GroundAndPlans, GroundForRows, HerNow,
    InView, LaysLegs, LocationId, MayGoOn, PlaceBook, PlaceJudge, Spawn, Told, WarnFirst,
    WayFinder, WhereToStart, WorkClock,
};
use base::{Cell, RunTrace, Vec2};
use facts::{EventPlan, PlanId, RouteTree, RunState, TutorialRoute, WorldMap};
use rows::{DaySpec, EventCatalogue, EventDef};
use std::rc::Rc;

/// Everything who sends things to her asks, lent for one call. The root puts it together from the parts it owns in
/// separate fields; nothing of it is kept.
///
/// **How a place is judged and taken with it.** The plans are read and the judge is asked at once, since they are
/// separate fields; the plan is laid only when nothing is read any more. This is the heart of the old
/// `WalkSiting._lay_on_the_first()`:
///
/// ```no_run
/// # use std::rc::Rc;
/// # use base::Cell;
/// # use facts::{EventPlan, PlanId};
/// # use ports::{AroundHer, LocationId};
/// fn lay_on_the_first(row: &Rc<rows::EventDef>, places: &[LocationId], around: &mut AroundHer<'_>) -> Option<PlanId> {
///     let city = around.on.ground.city()?;
///     let plans = &around.on.plans;
///     let among: Vec<&EventPlan> = plans.ids().iter().filter_map(|id| plans.plan(*id)).collect();
///     let mut laid = None;
///     for &place in places {
///         if around.book.held_by(place).is_some() {
///             continue;
///         }
///         let location = around.book.get(place)?;
///         let tiles: Vec<Cell> = location.tiles().cells().collect();
///         let suited = around.judge.suited(city, row, &tiles);
///         if let Some(plan) = around.judge.offer_on(city, row, location, &suited, &among) {
///             laid = Some((place, plan));
///             break;
///         }
///     }
///     let (place, plan) = laid?;
///     let id = around.on.plans.add(plan);
///     around.book.take_for_her_walk(place, id);
///     around.events.stream(&mut around.on, id, true);
///     Some(id)
/// }
/// ```
pub struct AroundHer<'a> {
    pub her: &'a HerNow,
    pub rows: &'a EventCatalogue,
    /// The day's routes, as questions: what lies ahead of her on them.
    pub routes: &'a RouteTree,
    /// The first day's way with its lessons; `None` on every other day.
    pub first_days_route: Option<&'a TutorialRoute>,
    pub run: &'a RunState,
    pub view: &'a dyn InView,
    pub ways: &'a dyn WayFinder,
    pub starts: &'a dyn WhereToStart,
    pub ground: &'a dyn GroundForRows,
    pub builds: &'a dyn BuildsPlans,
    pub legs: &'a dyn LaysLegs,
    pub fronts: &'a dyn Fronts,
    pub clock: &'a dyn WorkClock,
    /// The ground of now and the day's plans: what she stands among, and what is changed.
    pub on: GroundAndPlans<'a>,
    pub judge: &'a mut dyn PlaceJudge,
    pub book: &'a mut dyn PlaceBook,
    pub draw: &'a mut dyn DawnsDraw,
    pub reach: &'a mut dyn DayReach,
    pub events: &'a mut dyn EventsAtHand,
    pub told: &'a mut Vec<Told>,
    pub trace: &'a mut RunTrace,
}

/// Who sends things to her. The manager calls the first five in its own order ([`crate::EVENTS_STEP`]); the other calls
/// come from the day's beginning and from the resistance, before the events' step.
///
/// It is also what answers [`MayGoOn`], as the day's rule is made of what is owed to her.
pub trait SendsToHer: MayGoOn {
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
    /// Where a warned thing would come now, this long before it does; `None` where its place is no longer good. The
    /// manager asks each step a warning is up, points the badge there and spawns by the last answer.
    fn where_it_comes(
        &self,
        asked: &WarnFirst,
        seconds_left: f64,
        around: &AroundHer<'_>,
    ) -> Option<WarnedNow>;

    /// A day begins with her at the door.
    fn begin_day(&mut self, spec: &DaySpec, around: &mut AroundHer<'_>);
    fn end_day(&mut self);
    /// How many things her walk is still owed.
    fn owed(&self) -> u32;
    /// Something asked for by the resistance, the day or a dev flag.
    fn ask(&mut self, ask: SendAsk, around: &mut AroundHer<'_>) -> Sent;
}

/// Where a warned thing comes.
#[derive(Clone, Debug)]
pub struct WarnedNow {
    pub points_at: Vec2,
    pub spawn: Spawn,
}

/// What may be asked of who sends things to her.
#[derive(Clone, Debug)]
pub enum SendAsk {
    /// The walk home is owed its things.
    OweTheReturn,
    /// Somebody comes for a torn poster.
    APursuer,
    /// A loudspeaker mast goes up on one of these tiles.
    AMast(Vec<Cell>),
    /// The ground round here is drawn at once, for a target that needs it to stand.
    TheGroundRound(Vec2, f64),
    /// One of these rows waits on her route, `just_ahead` or anywhere on it.
    OnHerRoute {
        rows: Vec<Rc<EventDef>>,
        size: u32,
        just_ahead: bool,
    },
    /// This plan takes a section of a street over.
    InASection(LocationId, Box<EventPlan>),
    /// What she never met is lit once as she comes home.
    WhatSheNeverMet(Vec2),
    /// This row, every so many seconds: the flag `--force`.
    Force(Rc<EventDef>, f64),
}

/// What came of it.
#[derive(Clone, Debug, PartialEq)]
pub enum Sent {
    /// Nothing could be placed; asked again another step.
    Nothing,
    /// It is owed and will come.
    Owed,
    Placed(Vec<PlanId>),
}

/// Sends nothing, writes down what it was asked, and lets everything go on.
#[derive(Clone, Debug, Default)]
pub struct FakeSender {
    pub asked: Vec<SendAsk>,
    pub answer: Option<Sent>,
    pub steps: u32,
}

impl MayGoOn for FakeSender {
    fn may_take(
        &self,
        _world: &dyn WorldMap,
        _rule: crate::GoesOnBy,
        _row: &Rc<EventDef>,
        _leg: &[Vec2],
    ) -> bool {
        true
    }
}

impl SendsToHer for FakeSender {
    fn draw_what_comes_near(&mut self, _around: &mut AroundHer<'_>) {
        self.steps += 1;
    }
    fn site_what_is_on_her_way(&mut self, _delta: f64, _around: &mut AroundHer<'_>) {}
    fn place_what_is_owed(&mut self, _delta: f64, _around: &mut AroundHer<'_>) {}
    fn watch_what_sets_off(&mut self, _around: &mut AroundHer<'_>) {}
    fn let_the_officers_out(&mut self, _around: &mut AroundHer<'_>) {}
    fn watch_the_encounters(&mut self, _delta: f64, _around: &mut AroundHer<'_>) {}
    fn where_it_comes(
        &self,
        _asked: &WarnFirst,
        _left: f64,
        _around: &AroundHer<'_>,
    ) -> Option<WarnedNow> {
        None
    }
    fn begin_day(&mut self, _spec: &DaySpec, _around: &mut AroundHer<'_>) {}
    fn end_day(&mut self) {}
    fn owed(&self) -> u32 {
        0
    }
    fn ask(&mut self, ask: SendAsk, _around: &mut AroundHer<'_>) -> Sent {
        self.asked.push(ask);
        self.answer.clone().unwrap_or(Sent::Nothing)
    }
}
