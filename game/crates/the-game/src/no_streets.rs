//! The ground of a walk with no streets, the escape's building: nothing is placed, drawn or judged there while she walks,
//! since everything in it was there before she set out. What the events are lent for that answers nothing.

use base::{BlockerRole, Cell, CellRect, StreetSide, TileType, Vec2};
use facts::{CityNow, EventPlan, Location, PlanId};
use ports::{
    DawnsDraw, DayReach, DrawnStreet, FrontStop, GroundAndPlans, GroundForRows,
    GroundWeights, LocationId, PlaceBook, PlaceJudge, Readiness, UnitId,
};
use rows::{EventDef, PlacementView};
use std::rc::Rc;

/// Every place, judge, draw and reach of a walk that has none.
#[derive(Clone, Copy, Debug, Default)]
pub(crate) struct NoStreets;

impl GroundForRows for NoStreets {
    fn offers_for(&self, _: &Rc<EventDef>, _: Option<StreetSide>) -> &[(Cell, f64)] {
        &[]
    }
    fn offers_for_role(&self, _: &Rc<EventDef>, _: BlockerRole) -> &[(Cell, f64)] {
        &[]
    }
    fn fronts_short_of_road(&self, _: &Rc<EventDef>) -> &[Cell] {
        &[]
    }
    fn stops_for(&self, _: CityNow<'_>, _: Vec2, _: f64, _: Vec2) -> Vec<FrontStop> {
        Vec::new()
    }
    fn mast_sites(&self) -> &[(String, Vec2)] {
        &[]
    }
    fn may_hold_a_mast(&self, _: CityNow<'_>, _: Vec2) -> bool {
        false
    }
    fn posters_go_up_at(&self) -> &[Cell] {
        &[]
    }
    fn is_a_wall_by_cost(&self, _: &Rc<EventDef>) -> bool {
        false
    }
    fn weights(&self) -> GroundWeights {
        GroundWeights::default()
    }
}

impl PlaceJudge for NoStreets {
    fn prepare(&mut self) {}
    fn read_ahead(&mut self, _: &[&EventPlan]) {}
    fn offer_on(
        &mut self,
        _: CityNow<'_>,
        _: &Rc<EventDef>,
        _: &Location,
        _: &[Cell],
        _: &[&EventPlan],
    ) -> Option<EventPlan> {
        None
    }
    fn offer(
        &mut self,
        _: CityNow<'_>,
        _: &Rc<EventDef>,
        _: &Location,
        _: &[&EventPlan],
    ) -> Option<EventPlan> {
        None
    }
    fn go_on_with_offer(
        &mut self,
        _: CityNow<'_>,
        _: &Rc<EventDef>,
        _: &Location,
        _: &[&EventPlan],
    ) -> Option<Option<EventPlan>> {
        Some(None)
    }
    fn scale(&mut self, _: CityNow<'_>, _: &Rc<EventDef>, _: &Location) -> f64 {
        0.0
    }
    fn ground(&self) -> Rc<dyn GroundForRows> {
        Rc::new(Self)
    }
}

impl PlaceBook for NoStreets {
    fn holding(&self, _: Cell, _: TileType) -> Option<LocationId> {
        None
    }
    fn all(&self) -> Vec<LocationId> {
        Vec::new()
    }
    fn open(&self) -> Vec<LocationId> {
        Vec::new()
    }
    fn sections_in(&self, _: PlacementView) -> Vec<LocationId> {
        Vec::new()
    }
    fn get(&self, _: LocationId) -> Option<&Location> {
        None
    }
    fn held_by(&self, _: LocationId) -> Option<PlanId> {
        None
    }
    fn record(&mut self, _: LocationId, _: Option<PlanId>) {}
    fn assign(&mut self, _: LocationId, _: PlanId) {}
    fn hold_for_the_wall(&mut self, _: LocationId) {}
    fn take_for_her_walk(&mut self, _: LocationId, _: PlanId) {}
    fn give_back(&mut self, _: LocationId, _: PlanId) {}
    fn standing_writes(&self) -> u64 {
        0
    }
}

/// There is no unit, so what is asked of one is asked by nobody.
impl DawnsDraw for NoStreets {
    fn undrawn_within(&self, _: Vec2, _: f64) -> Vec<UnitId> {
        Vec::new()
    }
    fn ground_of(&self, _: UnitId) -> CellRect {
        CellRect::default()
    }
    fn name_of(&self, _: UnitId) -> String {
        String::new()
    }
    fn distance_from(&self, _: UnitId, _: Vec2) -> f64 {
        f64::INFINITY
    }
    fn draw_ahead(&self) -> f64 {
        0.0
    }
    fn next_towards(&self, unit: UnitId) -> UnitId {
        unit
    }
    fn readiness(&self, _: UnitId, _: DrawnStreet<'_>) -> Readiness {
        Readiness::Ready
    }
    fn work_towards(
        &mut self,
        _: UnitId,
        _: DrawnStreet<'_>,
        _: &mut dyn FnMut() -> bool,
    ) -> bool {
        true
    }
    fn rows_worked_out(&self, _: UnitId) -> Vec<&EventPlan> {
        Vec::new()
    }
    fn read_one_again(&mut self, _: DrawnStreet<'_>) -> bool {
        false
    }
    fn draw(
        &mut self,
        _: UnitId,
        _: &mut GroundAndPlans<'_>,
        _: &mut dyn PlaceBook,
    ) -> Vec<PlanId> {
        Vec::new()
    }
    fn draw_them_all(
        &mut self,
        _: CityNow<'_>,
        _: &[&EventPlan],
        _: PlanId,
        _: &mut dyn PlaceBook,
    ) -> Vec<EventPlan> {
        Vec::new()
    }
}

/// Nothing is shut and nothing is asked for a way: she cannot be cut off from where she is going.
impl DayReach for NoStreets {
    fn reaches(&self, _: Cell) -> bool {
        true
    }
    fn is_shut(&self, _: Cell) -> bool {
        false
    }
    fn shut(&self) -> &[Cell] {
        &[]
    }
    fn way_from_home(&self, _: Cell) -> Vec<Cell> {
        Vec::new()
    }
    fn shut_more(&mut self, _: CityNow<'_>, _: &[&EventPlan]) {}
    fn keep_a_way_to(&mut self, _: Option<Cell>) {}
    fn way_kept(&self) -> Option<&[Cell]> {
        None
    }
    fn work_ahead(&mut self, _: CityNow<'_>, _: &mut dyn FnMut() -> bool) -> bool {
        false
    }
    fn times_shut_more(&self) -> u32 {
        0
    }
    fn paths_within(
        &mut self,
        _: CityNow<'_>,
        _: &[Cell],
        _: Vec2,
        _: f64,
    ) -> Vec<(Cell, f64)> {
        Vec::new()
    }
    fn path_reaches_within(
        &mut self,
        _: CityNow<'_>,
        _: &[Cell],
        _: Vec2,
        _: f64,
        _: Cell,
    ) -> bool {
        false
    }
    fn would_reach(&self, _: CityNow<'_>, _: Cell, _: &[&EventPlan]) -> bool {
        true
    }
}
