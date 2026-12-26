//! What is fixed about placing an event, whatever the day: what a row is placed for, how much room it keeps, what a
//! body shuts.
//!
//! Replaces the fixed questions of `src/events/model/event_scheduler.gd` (its statics) that ask of a map or
//! a plan; those that ask a row alone are `rows::event_rules`. Drawing a day is the part
//! `dawn-phases`; these stand here because the map's siting, the crowd and the escape ask them too.

use crate::below::*;

/// The cost in meter above which a row placed off the routes stands as a wall. The old
/// `EventScheduler.WALL_WORTH_OF_COST`.
pub const WALL_WORTH_OF_COST: f64 = tuning::METER_MAX * 0.36;

/// Whether `section` is on the main road, where nothing that closes a street stands outside the escape: neither
/// a roadblock the phase places nor one day 13's task swaps in.
pub fn is_on_the_main_road(map: &CityMap, section: &Location) -> bool {
    todo!()
}

/// `plan`'s row, unplaced, for her walk to site (`EventDirector.site_what_is_on_her_way()`): what a recurring
/// row handed to her walk (`EventDef.is_handed_to_her_walk()`, the poster crew) becomes as a unit draws it
/// (`MarbleDraw`), so no row drawn after it is spaced from a place it never stands at. A one-shot owed to her
/// walk is planned unplaced by `DawnOneShots`.
pub fn owed_to_her_walk(plan: EventPlan) -> EventPlan {
    todo!()
}

/// Today's closures plus the ground every blocker blocks the way with (`ground_of()`: its obstruction circle, a
/// parked vehicle's rectangle, or a body that spans the road as its own shape), each where its body stands
/// (`EventPlan.body_at()`: a roadblock's band on the kerb beside its lane), as the `blocked` set
/// `ReachabilityGrid.flood()` takes.
pub fn blocked_by(map: CityNow<'_>, blockers: &[EventPlan]) -> CellSet {
    todo!()
}

/// The ground `plan` blocks the way with, as the day's rules read a body: the plan's own answer for a parked
/// vehicle and a burnt-out car (`EventPlan.shut_ground()`), and the one disc of `radius` round `at`, where the
/// reader reads the plan, for every other body but one that takes its length from the road
/// (`BodySpec.spans_the_road()`: a door's boom, the road's barrier of a region's wall).
pub fn ground_of(map: &dyn WorldMap, plan: &EventPlan, at: Vec2, radius: f64) -> ShutGround {
    todo!()
}

/// One loudspeaker mast of the city. The part `dawn-phases` chooses the sites (the old `MastSites.compute()`), in an
/// order that stays, so that a number a plan or a save carries is the same mast tomorrow.
#[derive(Clone, Debug, PartialEq)]
pub struct MastSite {
    /// `mast_0`, `mast_1` and so on.
    pub id: String,
    /// The ground point everything about the mast is measured from.
    pub foot: Vec2,
}

/// Whether a mast of the row `mast` may stand at `at`: not on the home street, not where its field reaches the doorstep, a
/// calm area's inside or one of `door_points` (`CityMap::possible_door_points()`), and not on a tile a fixture refuses.
/// The old `MastSites.is_eligible()`.
pub fn a_mast_may_stand(mast: &EventDef, at: Vec2, map: CityNow<'_>, door_points: &[Vec2]) -> bool {
    todo!()
}

/// How much room `candidate` has among `already`: infinite where it meets every rule and may be taken at once, minus
/// infinity where it may not stand at any price, and anything between is how far it got. The old
/// `StreetInvalidation.room_around()`.
pub fn room_around(candidate: &EventPlan, already: &[EventPlan]) -> f64 {
    todo!()
}

/// The one-tile strip at one end of a through alley where a barrier stands: at the start of `alley`, or at its end. The
/// old `SealPlanner.alley_mouth_rect()`.
pub fn alley_mouth_rect(alley: CellRect, vertical: bool, at_start: bool) -> CellRect {
    todo!()
}

/// Whether a chain of `open_cells` walks the street rather than clips a corner of it: asked at its middle, where a hard
/// seal stands, or at the tile `along` where one is named. The old `SealPlanner.runs_through()`.
pub fn runs_through(
    segment: &Segment,
    cells: &RouteCells,
    open_cells: &CellSet,
    along: Option<i64>,
) -> bool {
    todo!()
}

/// Every tile the contact of `step` may stand on before any of today's refusals: the pool the resistance draws from and
/// the pool the day's planning keeps a way to. The old `NarrowTargetPool.tiles()`.
pub fn narrow_target_tiles(
    step: &Step,
    map: CityNow<'_>,
    region_plan: Option<&RegionPlan>,
) -> Vec<Cell> {
    todo!()
}

/// The day's narrow target as its planning protects it: the tiles of day 9's door, day 12's swing or the power station's
/// front door; empty on every other day. The old `ResistanceDirector.target_ground()`, which is why the day's planner names
/// no part of the resistance.
pub fn target_ground(map: CityNow<'_>, day: i64, region_plan: Option<&RegionPlan>) -> Vec<Cell> {
    todo!()
}

/// What a day has to keep a way to besides the calm: one set of tiles for each place it sends her to, of which one tile
/// has to stay reached. The old `ClosurePlanner.places_to_reach_today()`.
pub fn places_to_reach_today(
    map: CityNow<'_>,
    day: i64,
    region_plan: Option<&RegionPlan>,
) -> Vec<Vec<Cell>> {
    todo!()
}

/// The tiles within a tile and a half of the ground `plan` shuts, by row and then by column: where she may touch it from.
/// The old `RuledRoadblockGround.tiles_touching()`.
pub fn tiles_touching(map: &CityMap, plan: &EventPlan) -> Vec<Cell> {
    todo!()
}

/// Whether what fills its sidewalk with its middle at `at` ends at its house's corner at the latest, at both ends of its
/// street. The old `RowGround.ends_at_its_corners()`.
pub fn ends_at_its_corners(map: &CityMap, body: &BodySpec, at: Vec2) -> bool {
    todo!()
}

/// Turns `plan` the way a parked vehicle stands on its street. The old `PlanBuilder.park_along()`.
pub fn park_along(map: &dyn WorldMap, plan: &mut EventPlan) {
    todo!()
}

/// Which way `row` faces, stood at `at` with no plan. The old `PlanBuilder.unplanned_heading()`.
pub fn unplanned_heading(map: &dyn WorldMap, row: &EventDef, at: Vec2) -> Vec2 {
    todo!()
}

/// How far from her a task is placed, in px: the circle it lies on. The old `MarkReach.near()`.
pub fn mark_reach(lattice: &StreetLattice) -> f64 {
    todo!()
}

/// How far out day 13's roadblock is looked for, in turn. The old `MarkReach.rings()`.
pub fn mark_rings(lattice: &StreetLattice) -> Vec<f64> {
    todo!()
}

/// How far along a road of its own a row that drives to a stop is created: level with her (`level_with_her`, px along the
/// road from the stop) or further out, never nearer than a tile, in steps of a quarter tile, at the first place
/// `may_come_from` allows; none where no place up to `length` does. The old `PendingWarning.on_its_route()`.
///
/// `may_come_from` is asked with px along the road. The caller answers it with the way-finder of `ports`: out of her
/// sight there, and the road down from it open where the old call asked for that.
pub fn place_on_its_road(
    level_with_her: f64,
    length: f64,
    may_come_from: &mut dyn FnMut(f64) -> bool,
) -> Option<f64> {
    todo!()
}

/// How far a warned row's field may reach while its badge shows, with what her lead grows by to the side. The old
/// `PendingWarning.reach_with_the_growth()`, with `reach_during_the_badge()` and `growth_during_the_badge()` in it.
pub fn reach_with_the_growth(row: &EventDef) -> f64 {
    todo!()
}
