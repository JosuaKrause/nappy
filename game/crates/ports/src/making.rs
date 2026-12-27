//! What is made in the middle of a dawn, out of what only that dawn knows, and who makes it.
//!
//! The root makes everything it can before anybody asks. These it cannot: a phase of dawn has the day's places laid out,
//! a judge set over them, the bags filled, only once it knows the day's routes, its doors and what stands already. So the
//! root hands the makers in, and the part that asks never names the part that makes.
//!
//! | Maker | Implemented by | Lent to |
//! |---|---|---|
//! | [`MakesTheRules`] | `street-judge` | `dawn-phases`; the root itself for the judge of her walk |
//! | [`MakesTheDraw`] | `dawn-draws` | `dawn-phases`; the root itself for the judge of her walk |
//! | [`MakesBags`] | `dawn-phases` | `dawn-draws` |
//!
//! **Who holds what was made.** `dawn-phases` until its dawn is over; then it hands the root the day's plans, the book of
//! places, the ground for rows and the draw, and the root lends them in [`crate::AroundHer`] for the rest of the day. The
//! judge in it is another one, made by the root as the day begins, from the stream of the day named `siting`, over no
//! standing plans, taking the first tile that no rule refuses and keeping routes on their run. The phases themselves are
//! `dawn-phases`' own list and no other part's business.

use crate::{
    BuildsPlans, DawnsDraw, DayPaths, DayReach, FakeBag, FakeDawn, FakePaths, FakePlaces,
    FakeReach, FakeRule, FakeStreet, GroundForRows, PlaceBook, PlaceJudge, RoomOnTheStreet,
    StreetRule, ViewBag,
};
use base::{Cell, CellRect, Rect, Vec2};
use facts::{CityNow, Corridor, DayWalk, EventPlan, FireStreets, PlanId};
use rows::{DaySpec, EventDef};
use std::rc::Rc;

/// Makes what judges by the rules of the street, for one day's routes.
pub trait MakesTheRules {
    /// The ground each row may stand on today; `None` for a walk with no route tree. `from_her_door` keeps the streets
    /// round the home clear. It is shared and only read: the phases, the judges and the bags ask the same one. It keeps
    /// the city as it is lent here, so it is made after the day's streets are closed and held.
    fn ground(
        &self,
        city: CityNow<'_>,
        corridor: Option<&Corridor>,
        from_her_door: bool,
    ) -> Rc<dyn GroundForRows>;
    /// All rules together, for these settings. Two made for the same settings answer alike, so whoever needs one makes
    /// its own. What one is told afterwards it alone knows ([`RoomOnTheStreet::keep_quiet`]), so a second one of a day
    /// with quiet ground, such as the draw's, is told that ground too.
    fn room(&self, city: CityNow<'_>, asked: &RulesAsk<'_>) -> Box<dyn RoomOnTheStreet>;
    /// The rule of a park's own ground by itself.
    fn park_ground(&self, city: CityNow<'_>) -> Box<dyn StreetRule>;
    /// The rule that nothing solid stands on a route's own ground by itself, the streets' route tiles and those of
    /// `home_street` counted.
    fn off_the_routes(
        &self,
        city: CityNow<'_>,
        corridor: Option<&Corridor>,
        home_street: CellRect,
    ) -> Box<dyn StreetRule>;
}

/// Which rules a day has.
#[derive(Clone, Copy, Debug, Default)]
pub struct RulesAsk<'a> {
    pub corridor: Option<&'a Corridor>,
    /// Calm ground nothing may stand on or reach into.
    pub leave_alone: &'a [Rect],
    pub doors: &'a [Vec2],
    /// Two that notice her may not do so at once.
    pub notices_one_at_a_time: bool,
    /// Her walk stays open past everything that stands: those plans, and the walk.
    pub keeps_her_walk_open: Option<(&'a [EventPlan], &'a DayWalk)>,
    pub keeps_the_main_road_open: bool,
    pub fires: Option<&'a FireStreets>,
    /// Two whose drawings would lie on each other are kept apart.
    pub judges_what_is_drawn: bool,
}

/// Makes what a dawn is drawn with.
pub trait MakesTheDraw {
    /// The places of the day, laid out along its walk, none held.
    fn book(&self, city: CityNow<'_>, walk: &DayWalk) -> Box<dyn PlaceBook>;
    /// A judge over these rules. It is made once the day's ground is shut: it keeps for the day what it read of the
    /// ground, so one asked before the closures and the seals are laid goes on answering for the open street.
    fn judge(
        &self,
        asked: &JudgeAsk<'_>,
        builds: Rc<dyn BuildsPlans>,
        ground: Rc<dyn GroundForRows>,
        room: Box<dyn RoomOnTheStreet>,
    ) -> Box<dyn PlaceJudge>;
    /// The draw of the day's units over every place in `book`. The day's own row says how many marbles a unit draws, which
    /// rows go to the director instead, and whether the whole walk draws from one bag.
    fn draw(
        &self,
        city: CityNow<'_>,
        asked: &DrawAsk<'_>,
        book: &dyn PlaceBook,
        judge: Box<dyn PlaceJudge>,
        bags: &dyn MakesBags,
    ) -> Box<dyn DawnsDraw>;
    /// What can be walked to with the bodies of `placed` in the way.
    fn reach(&self, city: CityNow<'_>, placed: &[&EventPlan]) -> Box<dyn DayReach>;
    /// The ground the bodies of `placed` shut and her paths over the rest, with nothing flooded ([`DayPaths`] says who
    /// asks for which).
    fn paths(&self, city: CityNow<'_>, placed: &[&EventPlan]) -> Box<dyn DayPaths>;
}

/// What a day is drawn from.
#[derive(Clone, Copy, Debug)]
pub struct DrawAsk<'a> {
    pub spec: &'a DaySpec,
    /// Each unit has its own stream of draws and its own bag, told apart by this.
    pub seed: i64,
    /// The rows that are drawn, each as it is on this day.
    pub rows: &'a [Rc<EventDef>],
    /// The plans of dawn a unit is judged among: all of them, and a unit is drawn or worked on before her walk lays
    /// anything. Which of them have a place is read then, and one with none that her walk placed before would count as
    /// dawn's.
    pub placed: &'a [PlanId],
    /// The day's routes, `None` for a walk with no route tree.
    pub corridor: Option<&'a Corridor>,
}

/// What a judge judges by, beside the rules.
#[derive(Clone, Copy, Debug, Default)]
pub struct JudgeAsk<'a> {
    pub day: i64,
    /// The day's routes, for whether a place lies in a gap between two; `None` for a walk with no route tree.
    pub corridor: Option<&'a Corridor>,
    /// The alley tiles where a pile of sacks lies today, which some rows are drawn to ([`PlaceJudge::scale`]). Who makes
    /// the judge has them of `city-dressing`, whose sites they are, as a finished list.
    pub sack_piles: &'a [Cell],
    /// Each pair of a row and a place has its own stream of draws, told apart by this.
    pub seed: i64,
    /// Bodies that stand whatever is drawn, beside those it is asked among.
    pub standing: &'a [EventPlan],
    /// Nothing that could hurt her stands as near as that to where she steps out; `None` where she is somewhere else.
    pub she_starts_at: Option<Vec2>,
    /// Where no tile has room all round, the roomiest one is taken and not the first.
    pub takes_the_roomiest: bool,
    /// A route is built inside its place's own run of street.
    pub keeps_routes_on_the_run: bool,
    /// As in [`crate::BuildAsk::passes_todays_bodies`].
    pub passes_todays_bodies: bool,
}

/// Makes a bag of marbles.
pub trait MakesBags {
    /// So many marbles of each row, `None` for the marble that says nothing stands here, drawn with this seed. The order
    /// of `fill` is the order a draw walks over them, and so decides what comes up.
    fn bag(&self, fill: &[(Option<&'static str>, u32)], seed: i64) -> Box<dyn ViewBag>;
    /// A maker of the same bags that can be kept for the day: a unit drawn while she walks takes a fresh bag, and takes
    /// another where the draw worked out ahead no longer holds.
    fn kept(&self) -> Rc<dyn MakesBags>;
}

/// Hands out copies of the fakes it is given, whatever it is asked for.
#[derive(Clone, Debug, Default)]
pub struct FakeMakers {
    pub street: FakeStreet,
    pub rule: FakeRule,
    pub places: FakePlaces,
    pub dawn: FakeDawn,
    pub reach: FakeReach,
    pub paths: FakePaths,
}

impl MakesTheRules for FakeMakers {
    fn ground(
        &self,
        _city: CityNow<'_>,
        _corridor: Option<&Corridor>,
        _from_her_door: bool,
    ) -> Rc<dyn GroundForRows> {
        Rc::new(self.street.clone())
    }
    fn room(&self, _city: CityNow<'_>, _asked: &RulesAsk<'_>) -> Box<dyn RoomOnTheStreet> {
        Box::new(self.street.clone())
    }
    fn park_ground(&self, _city: CityNow<'_>) -> Box<dyn StreetRule> {
        Box::new(self.rule.clone())
    }
    fn off_the_routes(
        &self,
        _city: CityNow<'_>,
        _corridor: Option<&Corridor>,
        _home_street: CellRect,
    ) -> Box<dyn StreetRule> {
        Box::new(self.rule.clone())
    }
}

impl MakesTheDraw for FakeMakers {
    fn book(&self, _city: CityNow<'_>, _walk: &DayWalk) -> Box<dyn PlaceBook> {
        Box::new(self.places.clone())
    }
    fn judge(
        &self,
        _asked: &JudgeAsk<'_>,
        _builds: Rc<dyn BuildsPlans>,
        _ground: Rc<dyn GroundForRows>,
        _room: Box<dyn RoomOnTheStreet>,
    ) -> Box<dyn PlaceJudge> {
        Box::new(self.places.clone())
    }
    fn draw(
        &self,
        _city: CityNow<'_>,
        _asked: &DrawAsk<'_>,
        _book: &dyn PlaceBook,
        _judge: Box<dyn PlaceJudge>,
        _bags: &dyn MakesBags,
    ) -> Box<dyn DawnsDraw> {
        Box::new(self.dawn.clone())
    }
    fn reach(&self, _city: CityNow<'_>, _placed: &[&EventPlan]) -> Box<dyn DayReach> {
        Box::new(self.reach.clone())
    }
    fn paths(&self, _city: CityNow<'_>, _placed: &[&EventPlan]) -> Box<dyn DayPaths> {
        Box::new(self.paths.clone())
    }
}

impl MakesBags for FakeMakers {
    fn kept(&self) -> Rc<dyn MakesBags> {
        Rc::new(self.clone())
    }
    /// One marble of each kind, in the order of `fill`.
    fn bag(&self, fill: &[(Option<&'static str>, u32)], _seed: i64) -> Box<dyn ViewBag> {
        Box::new(FakeBag {
            marbles: fill.iter().map(|(row, _)| *row).collect(),
            taken: 0,
        })
    }
}
