//! What dawn's parts ask of each other while a day is planned: the ground for a row, the plan a row gets at a tile, and
//! whether there is room. `street-judge` implements all three; `dawn-draws`, `dawn-phases`, `seals`, `resistance` and
//! the manager are handed them.

use base::{BlockerRole, Cell, Random, StreetSide, Vec2};
use facts::EventPlan;
use rows::RowId;

/// The ground each row may stand on today. Replaces what is asked of `src/events/model/street_rules/row_ground.gd`.
pub trait GroundForRows {
    /// The tiles a row may be put on, and how likely each against the others, in the order they are drawn from.
    /// `side` keeps to one side of the street.
    fn offers_for(&self, row: RowId, side: Option<StreetSide>) -> &[(Cell, f64)];
    /// As above for a row that takes this role in the day's plan.
    fn offers_for_role(&self, row: RowId, role: BlockerRole) -> &[(Cell, f64)];
    /// The house fronts whose road is too short for the vehicle that comes to them.
    fn fronts_short_of_road(&self, row: RowId) -> &[Cell];
    /// Where such a vehicle stops for a front at `at`, nearest first; the second place is the way it drives in.
    fn stops_for(&self, at: Vec2, within: f64, burning: Vec2) -> Vec<(Vec2, Vec2)>;
    /// Whether the row costs so much that she takes it for a wall.
    fn is_a_wall_by_cost(&self, row: RowId) -> bool;
}

/// Makes a row's plan at a tile. Replaces what is asked of `src/events/model/plan_builder.gd`.
pub trait BuildsPlans {
    /// The plan: turned, given its route and its boxes. It draws from `draws`, whose place in its stream the caller
    /// answers for.
    fn build(&self, row: RowId, tile: Cell, draws: &mut Random, facing: Option<Vec2>) -> EventPlan;
    /// The way a thing nobody planned faces at `at`.
    fn unplanned_heading(&self, row: RowId, at: Vec2) -> Vec2;
    /// The plan turned along its street and moved to the curb, for a parked vehicle.
    fn park_along(&self, plan: &mut EventPlan);
    /// How many tiles are free from `tile` on this way.
    fn room_along(&self, tile: Cell, way: Cell) -> u32;
}

/// Whether a plan leaves everybody the room the street's rules owe them. Replaces
/// `src/events/model/street_rules/street_invalidation.gd` as it is asked from outside its part.
pub trait RoomOnTheStreet {
    /// Whether every rule allows `candidate` in `role` on `tile` among the plans round it.
    fn has_room(
        &mut self,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> bool;
    /// The same question a piece at a time, for work done ahead: the rules are asked one after another as
    /// [`SteppedWork`] goes on.
    fn begin_room<'a>(&'a mut self, ask: RoomAsk<'a>) -> Box<dyn SteppedWork<Done = bool> + 'a>;
    /// Whether the lines she can walk past `candidate` stay open.
    fn keeps_her_lines(&mut self, candidate: &EventPlan, among: &[&EventPlan]) -> bool;
    /// The plans round `candidate` a rule could look at.
    fn round(&self, candidate: &EventPlan, among: &[&EventPlan]) -> Vec<usize>;
}

/// What [`RoomOnTheStreet::begin_room`] is asked. It is lent for the length of the work, which ends in the same step or
/// is begun anew in the next: nothing lent lives longer than a call.
#[derive(Clone, Copy, Debug)]
pub struct RoomAsk<'a> {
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
#[derive(Debug, Default)]
pub struct FakeStreet {
    pub offers: Vec<(Cell, f64)>,
    pub stops: Vec<(Vec2, Vec2)>,
    pub walls: Vec<RowId>,
    pub plan: Option<EventPlan>,
    pub room: crate::Answers<Cell, bool>,
}

impl GroundForRows for FakeStreet {
    fn offers_for(&self, _row: RowId, _side: Option<StreetSide>) -> &[(Cell, f64)] {
        &self.offers
    }
    fn offers_for_role(&self, _row: RowId, _role: BlockerRole) -> &[(Cell, f64)] {
        &self.offers
    }
    fn fronts_short_of_road(&self, _row: RowId) -> &[Cell] {
        &[]
    }
    fn stops_for(&self, _at: Vec2, _within: f64, _burning: Vec2) -> Vec<(Vec2, Vec2)> {
        self.stops.clone()
    }
    fn is_a_wall_by_cost(&self, row: RowId) -> bool {
        self.walls.contains(&row)
    }
}

impl BuildsPlans for FakeStreet {
    fn build(
        &self,
        _row: RowId,
        _tile: Cell,
        _draws: &mut Random,
        _facing: Option<Vec2>,
    ) -> EventPlan {
        self.plan.clone().expect("a plan for this fake to build")
    }
    fn unplanned_heading(&self, _row: RowId, _at: Vec2) -> Vec2 {
        Vec2::new(0.0, 1.0)
    }
    fn park_along(&self, _plan: &mut EventPlan) {}
    fn room_along(&self, _tile: Cell, _way: Cell) -> u32 {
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
    fn has_room(
        &mut self,
        _candidate: &EventPlan,
        _role: BlockerRole,
        tile: Cell,
        _among: &[&EventPlan],
    ) -> bool {
        self.room.of(tile)
    }
    fn begin_room<'a>(&'a mut self, ask: RoomAsk<'a>) -> Box<dyn SteppedWork<Done = bool> + 'a> {
        Box::new(DoneAtOnce(self.room.of(ask.tile)))
    }
    fn keeps_her_lines(&mut self, _candidate: &EventPlan, _among: &[&EventPlan]) -> bool {
        true
    }
    fn round(&self, _candidate: &EventPlan, among: &[&EventPlan]) -> Vec<usize> {
        (0..among.len()).collect()
    }
}
