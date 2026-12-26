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
