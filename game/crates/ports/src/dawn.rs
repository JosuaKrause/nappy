//! What dawn's parts ask of each other while a day is planned: the ground for a row, the plan a row gets at a tile, and
//! whether there is room. `street-judge` implements all three; `dawn-draws`, `dawn-phases`, `seals`, `resistance` and
//! the manager are handed them.

use base::{BlockerRole, Cell, Random, StreetSide, Vec2};
use facts::{CityNow, EventPlan};
use rows::EventDef;
use std::rc::Rc;

/// The ground each row may stand on today. Replaces what is asked of `src/events/model/street_rules/row_ground.gd`.
pub trait GroundForRows {
    /// The tiles a row may be put on, and how likely each against the others, in the order they are drawn from.
    /// `side` keeps to one side of the street.
    fn offers_for(&self, row: &Rc<EventDef>, side: Option<StreetSide>) -> &[(Cell, f64)];
    /// As above for a row that takes this role in the day's plan.
    fn offers_for_role(&self, row: &Rc<EventDef>, role: BlockerRole) -> &[(Cell, f64)];
    /// The house fronts whose road is too short for the vehicle that comes to them.
    fn fronts_short_of_road(&self, row: &Rc<EventDef>) -> &[Cell];
    /// Where such a vehicle stops for a front at `at`, nearest first; the second place is the way it drives in.
    fn stops_for(
        &self,
        city: CityNow<'_>,
        at: Vec2,
        within: f64,
        burning: Vec2,
    ) -> Vec<(Vec2, Vec2)>;
    /// Where a loudspeaker mast stands today: its name and its foot.
    fn mast_sites(&self) -> &[(String, Vec2)];
    /// Whether one could stand here: on a sidewalk, clear of every door.
    fn may_hold_a_mast(&self, city: CityNow<'_>, at: Vec2) -> bool;
    /// Whether the row costs so much that she takes it for a wall.
    fn is_a_wall_by_cost(&self, row: &Rc<EventDef>) -> bool;
}

/// Makes a row's plan at a tile. Replaces what is asked of `src/events/model/plan_builder.gd`.
pub trait BuildsPlans {
    /// The plan: turned, given its route and its boxes. It draws from `draws`, whose place in its stream the caller
    /// answers for.
    fn build(
        &self,
        city: CityNow<'_>,
        row: &Rc<EventDef>,
        tile: Cell,
        draws: &mut Random,
        facing: Option<Vec2>,
    ) -> EventPlan;
    /// The way a thing nobody planned faces at `at`.
    fn unplanned_heading(&self, city: CityNow<'_>, row: &Rc<EventDef>, at: Vec2) -> Vec2;
    /// The plan turned along its street and moved to the curb, for a parked vehicle.
    fn park_along(&self, city: CityNow<'_>, plan: &mut EventPlan);
    /// How many tiles are free from `tile` on this way.
    fn room_along(&self, city: CityNow<'_>, tile: Cell, way: Cell) -> u32;
}

/// Whether a plan leaves everybody the room the street's rules owe them. Replaces
/// `src/events/model/street_rules/street_invalidation.gd` as it is asked from outside its part.
pub trait RoomOnTheStreet {
    /// How much room `candidate` in `role` on `tile` has left among the plans round it.
    fn room(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> RoomLeft;
    /// The same question a piece at a time, for work done ahead: the rules are asked one after another as
    /// [`SteppedWork`] goes on.
    fn begin_room<'a>(&'a mut self, ask: RoomAsk<'a>)
    -> Box<dyn SteppedWork<Done = RoomLeft> + 'a>;
    /// Whether the lines she can walk past `candidate` stay open.
    fn keeps_her_lines(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        among: &[&EventPlan],
    ) -> bool;
    /// The plans round `candidate` a rule could look at.
    fn round(&self, candidate: &EventPlan, among: &[&EventPlan]) -> Vec<usize>;
}

/// The verdict of the street's rules.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RoomLeft {
    /// px it keeps to the nearest thing beyond what the rules ask; below 0 it may not stand.
    pub room: f64,
    /// It was refused by the ground alone, so no other plan has to go for it.
    pub is_the_grounds: bool,
}

/// One rule of the street, asked by itself where a caller judges by that one alone (a fixture in the way, a route's
/// line, a park's ground). The scheduler is handed its rules as a list of these. Replaces `StreetRule` as named from
/// outside its part.
pub trait StreetRule {
    fn allows(
        &self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        tile: Cell,
        among: &[&EventPlan],
    ) -> bool;
    /// The tiles in the order the rule would have them, best first, for a rule that has a wish.
    fn best_first(&self, tiles: &[Cell]) -> Vec<Cell> {
        tiles.to_vec()
    }
}

/// A rule that refuses the tiles it is given.
#[derive(Clone, Debug, Default)]
pub struct FakeRule(pub Vec<Cell>);

impl StreetRule for FakeRule {
    fn allows(
        &self,
        _city: CityNow<'_>,
        _candidate: &EventPlan,
        tile: Cell,
        _among: &[&EventPlan],
    ) -> bool {
        !self.0.contains(&tile)
    }
}

/// The bag a stretch of streets she sees at once draws its rows from: a marble comes up, and is taken or refused.
/// `dawn-phases` implements it, `dawn-draws` draws. Replaces `src/events/model/view_bag.gd`.
pub trait ViewBag {
    /// The row that comes up, by its id, its share scaled by `scale`; `None` for the marble that says nothing stands here.
    fn come_up(&mut self, scale: &dyn Fn(&str) -> f64) -> Option<&'static str>;
    fn take(&mut self);
    /// The marble goes back where it was, and the next one comes up in its place.
    fn refuse(&mut self);
}

/// A bag whose marbles come up in the order given.
#[derive(Clone, Debug, Default)]
pub struct FakeBag {
    pub marbles: Vec<Option<&'static str>>,
    pub taken: u32,
}

impl ViewBag for FakeBag {
    fn come_up(&mut self, _scale: &dyn Fn(&str) -> f64) -> Option<&'static str> {
        self.marbles.first().copied().flatten()
    }
    fn take(&mut self) {
        self.taken += 1;
        self.refuse();
    }
    fn refuse(&mut self) {
        if !self.marbles.is_empty() {
            self.marbles.remove(0);
        }
    }
}

/// What [`RoomOnTheStreet::begin_room`] is asked. It is lent for the length of the work, which ends in the same step or
/// is begun anew in the next: nothing lent lives longer than a call.
#[derive(Clone, Debug)]
pub struct RoomAsk<'a> {
    pub city: CityNow<'a>,
    pub candidate: &'a EventPlan,
    pub role: BlockerRole,
    pub tile: Cell,
    pub among: &'a [&'a EventPlan],
}

/// Work that can stop after each piece. Replaces `src/events/model/stepped_work.gd`.
pub trait SteppedWork {
    type Done;
    /// Does the next piece; the outcome once it was the last.
    fn step(&mut self) -> Option<Self::Done>;
}

/// Ground, plans and room as a test gives them.
#[derive(Clone, Debug, Default)]
pub struct FakeStreet {
    pub offers: Vec<(Cell, f64)>,
    pub stops: Vec<(Vec2, Vec2)>,
    pub walls: Vec<&'static str>,
    pub plan: Option<EventPlan>,
    pub room: crate::Answers<Cell, RoomLeft>,
}

impl GroundForRows for FakeStreet {
    fn offers_for(&self, _row: &Rc<EventDef>, _side: Option<StreetSide>) -> &[(Cell, f64)] {
        &self.offers
    }
    fn offers_for_role(&self, _row: &Rc<EventDef>, _role: BlockerRole) -> &[(Cell, f64)] {
        &self.offers
    }
    fn fronts_short_of_road(&self, _row: &Rc<EventDef>) -> &[Cell] {
        &[]
    }
    fn stops_for(
        &self,
        _city: CityNow<'_>,
        _at: Vec2,
        _within: f64,
        _burning: Vec2,
    ) -> Vec<(Vec2, Vec2)> {
        self.stops.clone()
    }
    fn mast_sites(&self) -> &[(String, Vec2)] {
        &[]
    }
    fn may_hold_a_mast(&self, _city: CityNow<'_>, _at: Vec2) -> bool {
        false
    }
    fn is_a_wall_by_cost(&self, row: &Rc<EventDef>) -> bool {
        self.walls.contains(&row.id())
    }
}

impl BuildsPlans for FakeStreet {
    fn build(
        &self,
        _city: CityNow<'_>,
        _row: &Rc<EventDef>,
        _tile: Cell,
        _draws: &mut Random,
        _facing: Option<Vec2>,
    ) -> EventPlan {
        self.plan.clone().expect("a plan for this fake to build")
    }
    fn unplanned_heading(&self, _city: CityNow<'_>, _row: &Rc<EventDef>, _at: Vec2) -> Vec2 {
        Vec2::new(0.0, 1.0)
    }
    fn park_along(&self, _city: CityNow<'_>, _plan: &mut EventPlan) {}
    fn room_along(&self, _city: CityNow<'_>, _tile: Cell, _way: Cell) -> u32 {
        u32::MAX
    }
}

/// An answer that is there at the first step.
#[derive(Clone, Copy, Debug)]
pub struct DoneAtOnce<T>(pub T);

impl<T: Clone> SteppedWork for DoneAtOnce<T> {
    type Done = T;
    fn step(&mut self) -> Option<T> {
        Some(self.0.clone())
    }
}

impl RoomOnTheStreet for FakeStreet {
    fn room(
        &mut self,
        _city: CityNow<'_>,
        _candidate: &EventPlan,
        _role: BlockerRole,
        tile: Cell,
        _among: &[&EventPlan],
    ) -> RoomLeft {
        self.room.of(tile)
    }
    fn begin_room<'a>(
        &'a mut self,
        ask: RoomAsk<'a>,
    ) -> Box<dyn SteppedWork<Done = RoomLeft> + 'a> {
        Box::new(DoneAtOnce(self.room.of(ask.tile)))
    }
    fn keeps_her_lines(
        &mut self,
        _city: CityNow<'_>,
        _candidate: &EventPlan,
        _among: &[&EventPlan],
    ) -> bool {
        true
    }
    fn round(&self, _candidate: &EventPlan, among: &[&EventPlan]) -> Vec<usize> {
        (0..among.len()).collect()
    }
}
