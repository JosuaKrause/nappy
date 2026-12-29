//! What the root lends the events for one step.

use super::living::Living;
use base::{RunTrace, Vec2};
use facts::{
    EventId, FireStreets, Gates, Moves, RouteTree, RunState, TrafficSignals, TutorialRoute,
};
use ports::{
    AllThatLands, AroundAnEvent, AroundHer, BabyNow, BuildsPlans, CameraWay, ChaseWays, DawnsDraw,
    DayReach, DaysPlans, EventWord, FrontOrder, Fronts, GroundAndPlans, GroundForRows, HerNow,
    HerOnTheStreet, HerOrder, HoldsGround, HutLines, InView, LampsNow, LaysLegs, LiveEvents,
    PassersBy, PastHer, PlaceBook, PlaceJudge, SendsToHer, TakesOrders, Told, Turns, WarningBoard,
    WayFinder, WhereToStart, WorkClock,
};
use rows::{EventCatalogue, PictureSizes};

/// Everything the events' step asks for, lent by the root out of the parts it owns; nothing of it is kept. It is what
/// [`AroundHer`] and [`AroundAnEvent`] hold together, but for what the manager itself owns: the live events, the board of
/// the warnings and each chaser's way.
pub struct AroundTheEvents<'a> {
    /// She as she stands now. The manager fills in whether a door holds her ([`HerNow::is_held_at_a_door`]), and makes it
    /// anew where a door lets her out.
    pub her: &'a mut HerNow,
    /// Whether she is in the city at all; behind the title she stands aside, and `her` is read by nobody.
    pub she_is_here: &'a bool,
    /// Whether her walk is sent anything: not under a scene's fixed plan.
    pub sends_on_her_way: &'a bool,
    /// Carries out what a door does to her where it lets her out, at once.
    pub lets_her_out: &'a mut dyn TakesOrders,
    pub on_the_street: &'a HerOnTheStreet,
    pub baby: &'a BabyNow,
    pub rows: &'a EventCatalogue,
    pub sizes: &'a PictureSizes,
    /// The day's routes, `None` for a walk that grows none: the escape's.
    pub routes: Option<&'a RouteTree>,
    pub first_days_route: Option<&'a TutorialRoute>,
    pub fires: &'a FireStreets,
    pub run: &'a mut RunState,
    pub view: &'a dyn InView,
    pub ways: &'a dyn WayFinder,
    pub starts: &'a dyn WhereToStart,
    pub ground_for_rows: &'a dyn GroundForRows,
    pub builds: &'a dyn BuildsPlans,
    pub legs: &'a dyn LaysLegs,
    pub turns: &'a dyn Turns,
    pub past_her: &'a dyn PastHer,
    pub fronts: &'a dyn Fronts,
    pub lamps: &'a LampsNow,
    pub placards_point_at: Option<&'a Vec2>,
    pub lands: Option<&'a AllThatLands>,
    pub lights: &'a TrafficSignals,
    pub clock: &'a dyn WorkClock,
    /// The camera of an opening shot while one runs, `None` in every other step.
    pub shot: Option<&'a dyn CameraWay>,
    pub ground: &'a mut dyn HoldsGround,
    pub plans: &'a mut dyn DaysPlans,
    pub moves: &'a mut Moves,
    pub gates: &'a Gates,
    pub told: &'a mut Vec<Told>,
    pub judge: &'a mut dyn PlaceJudge,
    pub book: &'a mut dyn PlaceBook,
    pub draw: &'a mut dyn DawnsDraw,
    pub reach: &'a mut dyn DayReach,
    pub fronts_do: &'a mut Vec<FrontOrder>,
    pub passers_by: &'a mut dyn PassersBy,
    pub huts: &'a mut dyn HutLines,
    pub orders: &'a mut Vec<HerOrder>,
    pub trace: &'a mut RunTrace,
}

impl AroundTheEvents<'_> {
    /// What an event that comes, goes or moves is written on.
    pub fn on(&mut self) -> GroundAndPlans<'_> {
        GroundAndPlans {
            ground: &mut *self.ground,
            ways: self.ways,
            plans: &mut *self.plans,
            moves: &mut *self.moves,
            gates: self.gates,
            told: &mut *self.told,
        }
    }

    /// What who sends things to her is lent, with the manager's own live events and board.
    pub fn around_her<'b>(
        &'b mut self,
        living: &'b mut Living,
        warnings: &'b mut WarningBoard,
    ) -> AroundHer<'b> {
        AroundHer {
            her: &*self.her,
            rows: self.rows,
            sizes: self.sizes,
            routes: self.routes,
            first_days_route: self.first_days_route,
            fires: self.fires,
            run: &mut *self.run,
            view: self.view,
            passers_by: &*self.passers_by,
            ways: self.ways,
            starts: self.starts,
            ground: self.ground_for_rows,
            builds: self.builds,
            legs: self.legs,
            fronts: self.fronts,
            lands: self.lands,
            lights: self.lights,
            clock: self.clock,
            on: GroundAndPlans {
                ground: &mut *self.ground,
                ways: self.ways,
                plans: &mut *self.plans,
                moves: &mut *self.moves,
                gates: self.gates,
                told: &mut *self.told,
            },
            judge: &mut *self.judge,
            book: &mut *self.book,
            draw: &mut *self.draw,
            reach: &mut *self.reach,
            events: living,
            warnings,
            fronts_do: &mut *self.fronts_do,
            trace: &mut *self.trace,
        }
    }

    /// What one event is lent for its step, among the others as they stand.
    pub(super) fn an_event<'b>(
        &'b mut self,
        sender: &'b dyn SendsToHer,
        chase: &'b mut dyn ChaseWays,
        others: &'b dyn LiveEvents,
        to_others: &'b mut Vec<(EventId, EventWord)>,
    ) -> AroundAnEvent<'b> {
        AroundAnEvent {
            her: (*self.she_is_here).then_some(&*self.her),
            on_the_street: self.on_the_street,
            baby: self.baby,
            lands: self.lands,
            rows: self.rows,
            on: GroundAndPlans {
                ground: &mut *self.ground,
                ways: self.ways,
                plans: &mut *self.plans,
                moves: &mut *self.moves,
                gates: self.gates,
                told: &mut *self.told,
            },
            others,
            to_others,
            view: self.view,
            ways: self.ways,
            chase,
            may_go_on: sender,
            legs: self.legs,
            turns: self.turns,
            past_her: self.past_her,
            fronts: self.fronts,
            lamps: self.lamps,
            placards_point_at: self.placards_point_at,
            lights: self.lights,
            passers_by: &mut *self.passers_by,
            huts: &mut *self.huts,
            orders: &mut *self.orders,
            trace: &mut *self.trace,
        }
    }
}
