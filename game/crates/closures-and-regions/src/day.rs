//! What a day shuts, walls and keeps open.
//!
//! Replaces `src/routes/closure_planner.gd` (`plan_day()`), `src/routes/closure_draw.gd`,
//! `src/routes/fire_streets.gd` and the day half of `src/routes/region_planner.gd`.
//!
//! **The root asks them in this order**, on the ground of the second step of a dawn (`facts::Today`): the walls and
//! doors, then the streets a house may burn on, which keep clear of both, then the closures, which keep clear of all
//! of it. They are asked only on a day that closes its streets (`DaySpec::closes_the_streets()`); a section of the
//! escape has no wall, no door, no closure and no street kept open for a fire. An authored scene's day asks only for the
//! walls and doors, on the whole city (`CityMap::whole_city()`): its closures are those its recipe lists, and no street
//! is kept open for a fire.
//!
//! What else they need stands in the contracts: the bodies of a wall in `facts::plan::barriers`, what has to stay
//! within reach in `facts::plan::placing::places_to_reach_today()`, the sweep in `facts::ReachabilityGrid`, a park's
//! fence in `facts::RoadClosure::fence()`.

mod closures;
mod counts;
mod fires;
mod pinned;
mod walls;

pub use pinned::{NotClosed, PinnedClosures};

use base::{FrontPlaces, Random, RunTrace, StreetId};
use facts::{
    CityMap, CityNow, ClosureKind, FireStreets, RegionPlan, RoadClosure, RouteTree, Segment, Today,
};
use rows::{DaySpec, EventCatalogue};

/// The day whose streets are planned, lent for one call.
#[derive(Clone, Copy)]
pub struct DayToPlan<'a> {
    /// Which kind of day it is. Its number does not tell: no wall stands on some walks, and the escape is no day 15.
    pub spec: &'a DaySpec,
    /// The routes of the day, grown once at dawn: everything shut is shut off them.
    pub tree: &'a RouteTree,
}

/// The day's wall and doors, from the regions and the day's routes; none on a day whose wall does not stand
/// (`DaySpec::region_wall_stands()`). `rows` has the barrier, the huts and the gate; a wall keeps clear of
/// `house_doors` (`ports::Fronts::house_doors()`), which a scene that is only checked has none of. The old game's
/// `RegionPlanner.plan_day()`.
pub fn plan_walls_and_doors(
    day: DayToPlan<'_>,
    rows: &EventCatalogue,
    city: CityNow<'_>,
    house_doors: Option<&FrontPlaces>,
) -> RegionPlan {
    walls::plan(day, rows, city, house_doors)
}

/// The streets a house may burn on and those kept open for its engine, clear of the walls and doors of `region`; none
/// on a day no row of `rows` burns a front and calls a car. Rolls nothing. The old game's `FireStreets.plan_day()`.
pub fn plan_fire_streets(
    day: DayToPlan<'_>,
    rows: &EventCatalogue,
    city: CityNow<'_>,
    region: &RegionPlan,
) -> FireStreets {
    fires::plan(day, rows, city, region)
}

/// The streets the day closes, and after them the fence round the park that is fenced (`Today::fenced_park_block()`),
/// which counts as none of the day's. No street of `region`'s walls and doors is closed, and none `fires` keeps open.
///
/// **It writes on `today` which pits its fallen trees leave empty** (`Today::set_closure_tree_pits()`), none on a day
/// that closes nothing; the streets themselves are closed by the root (`Today::close_streets()`). `draws` is the day's
/// own stream, and `trace` is told of a street that could not be closed after all. The old game's
/// `ClosurePlanner.plan_day()`.
pub fn plan_closures(
    day: DayToPlan<'_>,
    map: &CityMap,
    today: &mut Today,
    region: &RegionPlan,
    fires: &FireStreets,
    draws: &mut Random,
    trace: &mut RunTrace,
) -> Vec<RoadClosure> {
    closures::plan(day, map, today, region, fires, draws, trace)
}

/// The streets an authored scene closes, each with its cause and in the scene's order, on the ground `city` has painted
/// for the day: held to the day's own rules, one by one, and refused with the reason where one breaks. Draws nothing of the
/// day's. The old game's `RecipeCityBuilder._plan_closures()`.
pub fn pin_closures(
    day: DayToPlan<'_>,
    city: CityNow<'_>,
    region: &RegionPlan,
    pins: &[(Option<StreetId>, ClosureKind)],
) -> PinnedClosures {
    pinned::pin(day, city, region, pins)
}

/// Stands a door on `segment` in `plan`: its two huts and its gate. For an authored scene, which picks its own of those
/// [`plan_walls_and_doors`] offers. The old game's `RegionPlanner.stand_door()`.
pub fn stand_a_door(
    rows: &EventCatalogue,
    city: CityNow<'_>,
    segment: &Segment,
    plan: &mut RegionPlan,
) {
    walls::stand_door(rows, city, segment, plan);
}
