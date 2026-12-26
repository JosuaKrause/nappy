//! What is fixed about placing an event, whatever the day: what a row is placed for, how much room it keeps, what a
//! body shuts.
//!
//! Replaces the fixed questions of `src/events/model/event_scheduler.gd` (its statics) that ask of a map or
//! a plan; those that ask a row alone are `rows::event_rules`. Drawing a day is the part
//! `dawn-phases`; these stand here because the map's siting, the crowd and the escape ask them too.

use base::floats::{clampf, maxf, minf};
use base::her_numbers::{furthest_for, lead_for};
use rows::SidewalkFilling;
use rows::event_rules::{EVENT_SPACING_ANY, EVENT_SPACING_SAME};
use rows::resistance_steps::{TargetKind, narrow_target_on, stands_on_held_ground};

use crate::below::*;

/// The cost in meter above which a row placed off the routes stands as a wall. The old
/// `EventScheduler.WALL_WORTH_OF_COST`.
pub const WALL_WORTH_OF_COST: f64 = tuning::METER_MAX * 0.36;

/// Whether `section` is on the main road, where nothing that closes a street stands outside the escape: neither
/// a roadblock the phase places nor one day 13's task swaps in.
pub fn is_on_the_main_road(map: &CityMap, section: &Location) -> bool {
    let street = section.segment().expect("a section is a piece of a street");
    map.is_main_road(!street.is_horizontal(), i64::from(street.a().x))
}

/// `plan`'s row, unplaced, for her walk to site (`EventDirector.site_what_is_on_her_way()`): what a recurring
/// row handed to her walk (`EventDef.is_handed_to_her_walk()`, the poster crew) becomes as a unit draws it
/// (`MarbleDraw`), so no row drawn after it is spaced from a place it never stands at. A one-shot owed to her
/// walk is planned unplaced by `DawnOneShots`.
pub fn owed_to_her_walk(plan: &EventPlan) -> EventPlan {
    let mut owed = EventPlan::new(plan.row(), Vec2::INF, &[]);
    owed.give_role(plan.role());
    owed
}

/// Today's closures plus the ground every blocker blocks the way with (`ground_of()`: its obstruction circle, a
/// parked vehicle's rectangle, or a body that spans the road as its own shape), each where its body stands
/// (`EventPlan.body_at()`: a roadblock's band on the kerb beside its lane), as the `blocked` set
/// `ReachabilityGrid.flood()` takes.
pub fn blocked_by(map: CityNow<'_>, blockers: &[EventPlan]) -> CellSet {
    let mut blocked = map.today.closed_tile_set().clone();
    for plan in blockers {
        let ground = ground_of(&map, plan, plan.body_at(), plan.blocking_radius());
        for tile in ground.tiles_within(map.grid(), 0.0) {
            blocked.insert(tile);
        }
    }
    blocked
}

/// The ground `plan` blocks the way with, as the day's rules read a body: the plan's own answer for a parked
/// vehicle and a burnt-out car (`EventPlan.shut_ground()`), and the one disc of `radius` round `at`, where the
/// reader reads the plan, for every other body but one that takes its length from the road
/// (`BodySpec.spans_the_road()`: a door's boom, the road's barrier of a region's wall).
pub fn ground_of(map: &dyn WorldMap, plan: &EventPlan, at: Vec2, radius: f64) -> ShutGround {
    if plan.shuts_a_rectangle() {
        return plan.shut_ground().moved(at - plan.body_at());
    }
    if !plan.row().body().spans_the_road() {
        return ShutGround::disc(at, radius);
    }
    let mut found = Vec::new();
    if radius > plan.obstructs_within() {
        found.push(Disc::new(at, radius));
    }
    let stance = BodyStance::of_plan(map, plan);
    for piece in stance.pieces() {
        let center = piece.center() - stance.center() + at;
        found.extend(discs_under(center, piece.ground_shape(), piece.axis()));
    }
    ShutGround::discs(&found)
}

/// Whether a contact of the resistance, or what else is put down for her, may stand on `tile`: ground she may walk that is
/// not shut, not a post's, not on the home's block, not in one of `walled_alleys` and, unless `allow_held`, on no street
/// held for the day. The old `SpawnSiting.is_legal_ground()`.
pub fn is_legal_ground(
    map: CityNow<'_>,
    tile: Cell,
    walled_alleys: &[CellRect],
    allow_held: bool,
) -> bool {
    map.in_bounds(tile)
        && map.passable(
            tile,
            Mover::of(Mover::GROUND | Mover::POSTS | Mover::CLOSED),
        )
        && (allow_held || !map.is_held_at(tile))
        && !map.map.is_on_home_block(tile)
        && !map.is_in_walled_alley(tile, walled_alleys)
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

/// How far a mast's field stays out of a calm area's inside, in px. The old `MastSites.MAST_CALM_INTERIOR_MARGIN`.
const MAST_CALM_INTERIOR_MARGIN: f64 = 32.0;

/// How many of the longest way from one street to the next a mast keeps from home. The old
/// `MastSites.MAST_HOME_STREET_MARGIN`.
const MAST_HOME_STREET_MARGIN: f64 = 1.0;

/// The steps in which a place up its road is looked for, in px. The old `PendingWarning.ROUTE_STEP`.
const STEP_UP_THE_ROAD: f64 = tuning::TILE_SIZE as f64 * 0.25;

/// Whether a mast of the row `mast` may stand at `at`: not on the home street, not where its field reaches the doorstep, a
/// calm area's inside or one of `door_points` (`CityMap::possible_door_points()`), and not on a tile a fixture refuses.
/// The old `MastSites.is_eligible()`.
pub fn a_mast_may_stand(mast: &EventDef, at: Vec2, map: CityNow<'_>, door_points: &[Vec2]) -> bool {
    if is_too_close_to_home(at, map.map)
        || reaches_a_calm_interior(mast, at, map)
        || map
            .map
            .fixtures()
            .refused_tiles()
            .has(&map.world_to_tile(at))
    {
        return false;
    }
    if door_points.is_empty() {
        !reaches_a_possible_door(mast, at, &map.map.possible_door_points())
    } else {
        !reaches_a_possible_door(mast, at, door_points)
    }
}

/// How much room `candidate` has among `already`: infinite where it meets every rule and may be taken at once, minus
/// infinity where it may not stand at any price, and anything between is how far it got. The old
/// `StreetInvalidation.room_around()`.
pub fn room_around(candidate: &EventPlan, already: &[EventPlan]) -> f64 {
    let mut room_same = f64::INFINITY;
    for plan in already.iter().filter(|plan| plan.is_placed()) {
        let gap = candidate.gap_to(plan);
        if gap < EVENT_SPACING_ANY
            || candidate.shares_ground_with(plan)
            || plan.keeps_its_field_clear() && gap < plan.field_reach()
        {
            return f64::NEG_INFINITY;
        }
        if plan.is_the_same_row_as(candidate) {
            room_same = minf(room_same, gap);
        }
        if candidate.keeps_its_field_clear() && gap < candidate.field_reach() {
            return f64::NEG_INFINITY;
        }
    }
    if room_same >= EVENT_SPACING_SAME {
        f64::INFINITY
    } else {
        room_same
    }
}

/// The one-tile strip at one end of a through alley where a barrier stands: at the start of `alley`, or at its end. The
/// old `SealPlanner.alley_mouth_rect()`.
pub fn alley_mouth_rect(alley: CellRect, vertical: bool, at_start: bool) -> CellRect {
    let end = alley.end();
    if vertical {
        let y = if at_start {
            alley.position.y
        } else {
            end.y - 1
        };
        return CellRect::new(alley.position.x, y, alley.size.x, 1);
    }
    let x = if at_start {
        alley.position.x
    } else {
        end.x - 1
    };
    CellRect::new(x, alley.position.y, 1, alley.size.y)
}

/// Whether a chain of `open_cells` walks the street rather than clips a corner of it: asked at its middle, where a hard
/// seal stands, or at the tile `along` where one is named. The old `SealPlanner.runs_through()`.
pub fn runs_through(
    segment: &Segment,
    cells: &RouteCells,
    open_cells: &CellSet,
    along: Option<i64>,
) -> bool {
    let rect = segment.tile_rect();
    let along = along.map(|along| along as i32);
    if segment.is_horizontal() {
        let x = along.unwrap_or(rect.position.x + rect.size.x / 2);
        (rect.position.y..rect.end().y).any(|y| open_cells.has(&cells.cell_of(Cell::new(x, y))))
    } else {
        let y = along.unwrap_or(rect.position.y + rect.size.y / 2);
        (rect.position.x..rect.end().x).any(|x| open_cells.has(&cells.cell_of(Cell::new(x, y))))
    }
}

/// Every tile the contact of `step` may stand on before any of today's refusals: the pool the resistance draws from and
/// the pool the day's planning keeps a way to. The old `NarrowTargetPool.tiles()`.
pub fn narrow_target_tiles(
    step: &Step,
    map: CityNow<'_>,
    region_plan: Option<&RegionPlan>,
) -> Vec<Cell> {
    let city = map.map;
    match step.target_kind() {
        TargetKind::StationDoor if city.has_power_station() => {
            city.rect_tiles(city.power_station_door_tiles())
        }
        TargetKind::Door => {
            let Some(region_plan) = region_plan else {
                return Vec::new();
            };
            let home = CellRect::at(city.home_block_coordinate(), Cell::new(1, 1));
            let home_border: StreetSet = city
                .street_network()
                .around_blocks(home)
                .iter()
                .map(Segment::key)
                .collect();
            region_plan
                .door_segments()
                .iter()
                .filter(|street| !home_border.has(&street.key()))
                .map(|street| {
                    let rect = street.tile_rect();
                    rect.position + rect.size / 2
                })
                .collect()
        }
        TargetKind::ParkSwing => city
            .swing_park()
            .filter(|&park| {
                city.layout_of(park).is_some_and(|layout| {
                    map.today
                        .playground_rects()
                        .contains(&layout.playground_rect())
                })
            })
            .map(|park| map.world_to_tile(city.swing_position(park)))
            .into_iter()
            .collect(),
        TargetKind::StationDoor
        | TargetKind::Event
        | TargetKind::Scar
        | TargetKind::Mast
        | TargetKind::Neighbor => Vec::new(),
    }
}

/// The day's narrow target as its planning protects it: the tiles of day 9's door, day 12's swing or the power station's
/// front door; empty on every other day. The old `ResistanceDirector.target_ground()`, which is why the day's planner names
/// no part of the resistance.
///
/// With no region plan there is no ground on any day, though a swing and the station's door need none: the old line
/// that reads the walled alleys of no plan ends in an error, and nothing after it runs. The day's planning always
/// has a plan.
pub fn target_ground(map: CityNow<'_>, day: i64, region_plan: Option<&RegionPlan>) -> Vec<Cell> {
    let Some(step) = narrow_target_on(day) else {
        return Vec::new();
    };
    let Some(region_plan) = region_plan else {
        return Vec::new();
    };
    let walled = region_plan.walled_alleys();
    let allow_held = stands_on_held_ground(step.clone());
    narrow_target_tiles(&step, map, Some(region_plan))
        .into_iter()
        .filter(|&tile| is_legal_ground(map, tile, walled, allow_held))
        .collect()
}

/// What a day has to keep a way to besides the calm: one set of tiles for each place it sends her to, of which one tile
/// has to stay reached. The old `ClosurePlanner.places_to_reach_today()`.
pub fn places_to_reach_today(
    map: CityNow<'_>,
    day: i64,
    region_plan: Option<&RegionPlan>,
) -> Vec<Vec<Cell>> {
    let target = narrow_target_on(day).map_or_else(Vec::new, |step| {
        narrow_target_tiles(&step, map, region_plan)
    });
    if target.is_empty() {
        Vec::new()
    } else {
        vec![target]
    }
}

/// The tiles within a tile and a half of the ground `plan` shuts, by row and then by column: where she may touch it from.
/// The old `RuledRoadblockGround.tiles_touching()`.
pub fn tiles_touching(map: &CityMap, plan: &EventPlan) -> Vec<Cell> {
    let city = CellRect::at(Cell::ZERO, map.size_in_tiles());
    plan.shut_ground()
        .tiles_within(map.grid(), tuning::TILE_SIZE as f64 * 1.5)
        .into_iter()
        .filter(|&tile| city.has_cell(tile))
        .collect()
}

/// Whether what fills its sidewalk with its middle at `at` ends at its house's corner at the latest, at both ends of its
/// street. The old `RowGround.ends_at_its_corners()`.
pub fn ends_at_its_corners(map: &CityMap, body: &BodySpec, at: Vec2) -> bool {
    if body.fills_as().is_empty() {
        return true;
    }
    let offsets = map.corridor_offsets(map.grid().tile_at(at));
    if (offsets.x >= 0) == (offsets.y >= 0) {
        return true;
    }
    let vertical = offsets.x >= 0;
    let crossing = map.lattice().cross_streets(vertical);
    let into = crossing.into_px(if vertical { at.y() } else { at.x() });
    let reach = body.reach_from_a_corner(vertical);
    reach.x() <= into - crossing.width_px() && reach.y() <= crossing.period_px() - into
}

/// Turns `plan` the way a parked vehicle stands on its street. The old `PlanBuilder.park_along()`.
pub fn park_along(map: &dyn WorldMap, plan: &mut EventPlan) {
    plan.face(parked_heading(
        map,
        plan.row(),
        plan.placed_at(),
        plan.faces(),
    ));
}

/// Which way `row` faces, stood at `at` with no plan. The old `PlanBuilder.unplanned_heading()`.
pub fn unplanned_heading(map: &dyn WorldMap, row: &EventDef, at: Vec2) -> Vec2 {
    parked_heading(map, row, at, Vec2::RIGHT)
}

/// How far from her a task is placed, in px: the circle it lies on. The old `MarkReach.near()`.
pub fn mark_reach(lattice: &StreetLattice) -> f64 {
    lattice.longest_period_px() + half_a_block(lattice)
}

/// How far out day 13's roadblock is looked for, in turn. The old `MarkReach.rings()`.
pub fn mark_rings(lattice: &StreetLattice) -> Vec<f64> {
    let near = mark_reach(lattice);
    vec![
        near,
        near + half_a_block(lattice) + lattice.widest_street_px(),
        near + lattice.longest_period_px(),
    ]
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
    let mut up = maxf(tuning::TILE_SIZE as f64, level_with_her);
    while up <= length {
        if may_come_from(up) {
            return Some(up);
        }
        up += STEP_UP_THE_ROAD;
    }
    None
}

/// How far a warned row's field may reach while its badge shows, with what her lead grows by to the side. The old
/// `PendingWarning.reach_with_the_growth()`, with `reach_during_the_badge()` and `growth_during_the_badge()` in it.
pub fn reach_with_the_growth(row: &EventDef) -> f64 {
    let lead = |way: Vec2| lead_for(way, tuning::CAMERA_LOOK_AHEAD_UP);
    let across = lead(Vec2::RIGHT).x() * 2.0;
    let up_and_down = lead(Vec2::DOWN).y() - lead(Vec2::UP).y();
    let growth = |way: Vec2| furthest_for(way).dot(Vec2::RIGHT).abs();
    let during_the_badge = tuning::RUN_SPEED * row.warned_for() + maxf(across, up_and_down);
    during_the_badge + maxf(growth(Vec2::RIGHT), growth(-Vec2::RIGHT))
}

fn is_too_close_to_home(at: Vec2, map: &CityMap) -> bool {
    let margin = MAST_HOME_STREET_MARGIN * map.lattice().longest_period_px();
    at.distance_to(map.doorstep_world_position()) < margin
        || at.distance_to(map.home_world_position()) < margin
}

/// Whether the field of `mast` reaches the inside of a calm area. A zone of several blocks is asked once for each block that
/// is calm, where the old game asks once: its lot is the same for all of them.
fn reaches_a_calm_interior(mast: &EventDef, at: Vec2, map: CityNow<'_>) -> bool {
    let reach = mast.heard_within();
    map.today.calm_blocks_now().iter().any(|&block| {
        let interior = map
            .tile_rect_to_world(map.map.lot_rect(block))
            .grow(-MAST_CALM_INTERIOR_MARGIN);
        interior.has_area() && circle_touches(at, reach, interior)
    })
}

fn circle_touches(at: Vec2, radius: f64, rect: Rect) -> bool {
    let end = rect.end();
    let closest = Vec2::new(
        clampf(at.x(), rect.position.x(), end.x()),
        clampf(at.y(), rect.position.y(), end.y()),
    );
    at.distance_to(closest) <= radius
}

fn reaches_a_possible_door(mast: &EventDef, at: Vec2, door_points: &[Vec2]) -> bool {
    let limit = tuning::CHECKPOINT_EVENT_GAP + mast.field_reach();
    door_points.iter().any(|&door| at.distance_to(door) < limit)
}

/// The way `row` is turned as it stands at `at`: what fills a sidewalk and turns looks to the nearer junction, a crew faces
/// along its street, a parked vehicle the way of the lane beside it, and all else stays turned `otherwise`. The old
/// `PlanBuilder.parked_heading()`.
fn parked_heading(map: &dyn WorldMap, row: &EventDef, at: Vec2, otherwise: Vec2) -> Vec2 {
    let thing = row.body().fills_as();
    if !thing.is_empty() && SidewalkFilling::of(thing).turns() {
        return toward_the_nearer_junction(map, at, otherwise);
    }
    if row.look().faces_along_its_street() {
        return along_its_street(map, at);
    }
    if !row.is_parked_along_its_street() {
        return otherwise;
    }
    let way = CrowdLanes::way_beside(map, map.world_to_tile(at));
    if way == Vec2::ZERO { otherwise } else { way }
}

fn toward_the_nearer_junction(map: &dyn WorldMap, at: Vec2, otherwise: Vec2) -> Vec2 {
    let offsets = map.corridor_offsets(map.world_to_tile(at));
    let Some(lattice) = map.lattice() else {
        return otherwise;
    };
    if offsets.x >= 0 && offsets.y >= 0 {
        return otherwise;
    }
    let vertical = offsets.x >= 0;
    let crossing = lattice.cross_streets(vertical);
    let along = if vertical { at.y() } else { at.x() };
    let before = crossing.index_at_px(along);
    let is_nearer_the_one_before =
        along - crossing.end_px(before) < crossing.start_px(before + 1) - along;
    match (vertical, is_nearer_the_one_before) {
        (true, true) => Vec2::UP,
        (true, false) => Vec2::DOWN,
        (false, true) => Vec2::LEFT,
        (false, false) => Vec2::RIGHT,
    }
}

fn along_its_street(map: &dyn WorldMap, at: Vec2) -> Vec2 {
    let tile = map.world_to_tile(at);
    let beside = CrowdLanes::way_beside(map, tile);
    if beside != Vec2::ZERO {
        return beside;
    }
    let into = map.corridor_offsets(tile);
    let is_on_a_western_corner = into.x >= 0
        && into.y >= 0
        && map
            .lattice()
            .is_some_and(|lattice| i64::from(into.x) * 2 < lattice.streets(true).width());
    if is_on_a_western_corner {
        Vec2::LEFT
    } else {
        Vec2::RIGHT
    }
}

/// Half the shorter side of a block, in px.
fn half_a_block(lattice: &StreetLattice) -> f64 {
    minf(
        lattice.up().period_px() - lattice.up().width_px(),
        lattice.across().period_px() - lattice.across().width_px(),
    ) * 0.5
}

#[cfg(test)]
mod tests;
