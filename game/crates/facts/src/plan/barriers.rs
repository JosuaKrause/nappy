//! How a body that shuts a street or an alley is made and stood: what the regions' walls and the day's seals both ask.
//!
//! Replaces the functions of `src/routes/seal_planner.gd` that `region_planner.gd` calls. They keep nothing and read only
//! the map and the catalogue, so they stand here, and the part `closures-and-regions` makes the walls' and the doors'
//! bodies without naming `seals`.
//!
//! **The order of a day's walls and doors**, which the bodies depend on: first every door's bodies, street by street in
//! the order of `CityMap::boundary_segments()`; then each wall's on its street, with the lights it takes down; then the
//! walls in the alleys, one body at the start and one at the end of each, clear of the *street doors'* bodies already
//! standing.

use crate::below::*;

/// The bodies of a hard barrier of the row `row_id` one tile deep at one end of `segment`: at its first junction where
/// `at_a`, else at the other. The front doors in `house_doors` are kept free. The old `SealPlanner.place_hard_on()`.
pub fn place_hard_on(
    rows: &EventCatalogue,
    map: CityNow<'_>,
    segment: &Segment,
    row_id: &str,
    at_a: bool,
    house_doors: Option<&FrontPlaces>,
) -> Vec<EventPlan> {
    todo!()
}

/// Where the traffic lights of `segment` stand that a body of `wall` stands over: what a wall takes down for the day
/// (`RegionPlan::take_down_lights()`). The signals keep their times. The old `SealPlanner.lights_in_a_wall()`.
pub fn lights_in_a_wall(map: CityNow<'_>, segment: &Segment, wall: &[EventPlan]) -> Vec<Vec2> {
    todo!()
}

/// The body of the sealed row `row` in one mouth of the alley `alley`, clear of the bodies of `doors`. The old
/// `SealPlanner.alley_mouth_wall()`.
pub fn alley_mouth_wall(
    map: &CityMap,
    alley: CellRect,
    vertical: bool,
    at_start: bool,
    row: &Rc<EventDef>,
    doors: &[EventPlan],
) -> EventPlan {
    todo!()
}

/// The draft of `row` made fit to stand as a barrier: it leaves nothing behind, and where `at_the_curb` one that may
/// stand in any lane or is parked stands at the curb. For who changes a part of it too and builds it once. The old
/// `SealPlanner.sealed_draft()`.
pub fn sealed_draft(row: &EventDef, at_the_curb: bool) -> EventDraft {
    todo!()
}

/// The row that draft builds. The old `SealPlanner.sealed_variant()`.
pub fn sealed_variant(row: &EventDef, at_the_curb: bool) -> Rc<EventDef> {
    todo!()
}
