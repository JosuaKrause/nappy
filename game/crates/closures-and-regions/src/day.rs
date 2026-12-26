//! What a day shuts, walls and keeps open: the heads of step 3, which comes with `seals`.
//!
//! Replaces `src/routes/closure_planner.gd` (`plan_day()`), `src/routes/closure_draw.gd`,
//! `src/routes/fire_streets.gd`, `src/routes/narrow_target_pool.gd` and the day half of
//! `src/routes/region_planner.gd`.

use base::{Cell, Random};
use facts::{CityNow, FireStreets, RegionPlan, RoadClosure, RouteTree};

/// The streets the day closes. The old game's `ClosurePlanner.plan_day()`.
pub fn plan_closures(
    city: CityNow<'_>,
    day: u32,
    tree: &RouteTree,
    draws: &mut Random,
) -> Vec<RoadClosure> {
    let _ = (city, day, tree, draws);
    todo!("ClosurePlanner.plan_day(), step 3")
}

/// The day's wall and doors, from the regions and the day's routes. The old game's `RegionPlanner.plan_day()`.
pub fn plan_walls_and_doors(city: CityNow<'_>, day: u32, tree: &RouteTree) -> RegionPlan {
    let _ = (city, day, tree);
    todo!("RegionPlanner.plan_day(), step 3 with seals")
}

/// The street kept open for the fire engine. The old game's `FireStreets.plan_day()`.
pub fn plan_fire_streets(city: CityNow<'_>, day: u32, tree: &RouteTree) -> FireStreets {
    let _ = (city, day, tree);
    todo!("FireStreets.plan_day(), step 3")
}

/// Where the narrow task may put its contact. The old game's `NarrowTargetPool.tiles()`, asked by the resistance.
pub fn narrow_target_tiles(city: CityNow<'_>, plan: &RegionPlan) -> Vec<Cell> {
    let _ = (city, plan);
    todo!("NarrowTargetPool.tiles(), with the resistance in step 4")
}
