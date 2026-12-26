//! What is fixed about placing an event, whatever the day: what a row is placed for, how much room it keeps, what a
//! body shuts.
//!
//! Replaces the fixed questions of `src/events/model/event_scheduler.gd` (its statics). Drawing a day is the part
//! `dawn-phases`; these stand here because the map's siting, the crowd and the escape ask them too.

use crate::below::*;

/// The least gap in px between two placements of any rows. The old `EventScheduler.EVENT_SPACING_ANY`.
pub const EVENT_SPACING_ANY: f64 = 64.0;
/// The least gap in px between two placements of one row. The old `EventScheduler.EVENT_SPACING_SAME`.
pub const EVENT_SPACING_SAME: f64 = 256.0;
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

/// How far from the tile she is put down on a row of this kind may not be offered ground — the wider of the two
/// things she can arrive *inside* of: a body, and a lethal field. A body is her body plus its body.
pub fn clearance_around_her(row: &EventDef) -> f64 {
    todo!()
}

/// What the day is placing a row for, which is the only thing that makes *wall* and *friction* mean anything.
/// See `docs/CITY.md`, "The words for it". Three of the four answers come straight off the design: lethal and
/// expensive rows are the walls that bound the corridor, benign rows are friction on the route, and a one-shot
/// is a set piece placed so that she actually meets it. The fourth is the interesting one.
pub fn role_for(row: &EventDef, day: i64) -> BlockerRole {
    todo!()
}

/// Whether a row's own numbers leave no way past it along a sidewalk it may stand on — the passability reading
/// of a wall, beside the cost one. A sidewalk is two lanes of tile, and a row stands in one of them, so the
/// only line past it is the other lane — one tile across, which `EventPlan.denies()` reads as free while the
/// row's reach is under it.
pub fn leaves_no_line_along_a_sidewalk(row: &EventDef) -> bool {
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

/// The id of a mast that stands at `foot` since day 11's task, the same every day it is planned again from its scar and
/// never one of a `MastSite`. The old `DawnMasts.added_mast_id()`.
pub fn added_mast_id(foot: Vec2) -> String {
    todo!()
}

/// Whether a mast of the row `mast` may stand at `at`: not on the home street, not where its field reaches the doorstep, a
/// calm area's inside or one of `door_points` (`CityMap::possible_door_points()`), and not on a tile a fixture refuses.
/// The old `MastSites.is_eligible()`.
pub fn a_mast_may_stand(mast: &EventDef, at: Vec2, map: &CityMap, door_points: &[Vec2]) -> bool {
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

/// How far the widest body an alley's mouth takes reaches from its middle, in px. The old
/// `SealPlanner.alley_mouth_body_reach()`.
pub fn alley_mouth_body_reach(lattice: &StreetLattice, vertical: bool) -> f64 {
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
