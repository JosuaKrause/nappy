//! **Where a `--route` word is, and the walk there.** Replaces `src/dev/route_rig_planner.gd`: what each word names now,
//! the cheapest walk that keeps to the sidewalk, off a lethal event's ground, clear of every solid body and out of every
//! door's reach, its waypoints, and the ground it goes round once something caught her.
//!
//! **A preference is a price per tile, not a rule for the whole leg**: a step onto the carriageway, a body's clearance
//! or a door's reach costs more, so each is crossed only where going round it is longer still. What the day fixes is
//! worked out once ([`Planner::start_day`]).

use crate::{Seen, weighted};
use base::{Cell, CellRect, GroundShape, OrderedMap, OrderedSet, Rect, TileType, Vec2, tuning};
use facts::{BodyStance, EventId, EventPlan, PlanId, StandingPiece, Tile, WorldMap as _};
use ports::{EventNow, EventPhase};

/// Tiles of the grid, asked whether they are in it.
pub type CellSet = OrderedSet<Cell>;

/// How close a waypoint counts as reached.
pub const ARRIVE_RADIUS: f64 = 10.0;
const STEPS: [Cell; 4] = [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN];
/// How far apart a straight cut is sampled, and how far to each side of its line.
const SIGHT_STEP: f64 = 8.0;
const SIGHT_CLEARANCE: f64 = 24.0;
const HAZARD_MARGIN: f64 = tuning::PLAYER_BODY_RADIUS;
const BODY_CLEARANCE: f64 = tuning::PLAYER_BODY_RADIUS;
const CAUGHT_CLEARANCE: f64 = tuning::PLAYER_BODY_RADIUS + tuning::TILE_SIZE as f64 * 0.5;
const SEARCH_RADIUS: i32 = 6;
const DOOR_STEP_COST: i64 = 128;
const CLEARANCE_STEP_COST: i64 = 64;
const AVOID_STEP_COST: i64 = 16;
const ROAD_STEP_COST: i64 = 8;
const NUDGE_REACH: f64 = 15.0;
const NUDGE_STEP: f64 = 2.5;

/// The eight compass points in the order the maneuver tries them when nothing solid touches her.
const UNSTICK: [(f64, f64); 8] = {
    const D: f64 = std::f64::consts::FRAC_1_SQRT_2;
    [
        (0.0, -1.0),
        (0.0, 1.0),
        (-1.0, 0.0),
        (1.0, 0.0),
        (D, -D),
        (-D, -D),
        (D, D),
        (-D, D),
    ]
};

/// What is remembered of a day's plans and map.
#[derive(Clone, Debug, Default)]
pub struct Planner {
    /// The live instance an any-instance task walks to.
    task: Option<EventId>,
    /// The body clearance of a planned body, worked out at the plan's version.
    planned: OrderedMap<PlanId, (i64, Vec<Cell>)>,
    /// The doors that have just let her out.
    latched: Vec<PlanId>,
    /// The tiles of a clearance or a door's reach the last plan chose to cross.
    crossed: CellSet,
    gate_ground: Option<Vec<Cell>>,
    post_ground: Vec<Cell>,
    walkable: Vec<bool>,
    steps: Vec<i64>,
}

impl Planner {
    /// Forgets the day before and works out what the day just built fixes.
    pub fn start_day(&mut self, seen: &Seen<'_>) {
        *self = Self::default();
        let size = seen.city.size_in_tiles();
        for y in 0..size.y {
            for x in 0..size.x {
                let tile = Cell::new(x, y);
                self.walkable.push(seen.city.map.is_walkable(tile));
                let road = seen.city.tile_at(tile) == TileType::Road;
                self.steps.push(if road { 1 + ROAD_STEP_COST } else { 1 });
            }
        }
        for at in seen.city.map.post_positions() {
            let reach = BODY_CLEARANCE + seen.post_radius;
            self.post_ground.extend(tiles_near_point(seen, at, reach));
        }
        self.body_clear_tiles(seen);
        self.gate_ground(seen);
    }

    /// Where `word` names, `INF` where it names nothing now.
    pub fn resolve(&mut self, seen: &Seen<'_>, word: &str) -> Vec2 {
        match word {
            "mark" => seen.tasks.map_or(Vec2::INF, |tasks| match &tasks.offer {
                Some(offer) if offer.is_pickup => tasks.contact,
                _ => Vec2::INF,
            }),
            "task" => self.task_target(seen),
            "calm" => self.nearest_calm(seen, false),
            "calm:home" => self.nearest_calm(seen, true),
            "home" => seen.city.map.home_world_position(),
            "tunnel" => exit(seen, base::CityExit::Tunnel),
            "bridge" => exit(seen, base::CityExit::Bridge),
            _ => word.strip_prefix("spawn:").map_or(Vec2::INF, |rest| {
                seen.spawns
                    .start_of(rest.split(':').next().unwrap_or_default())
            }),
        }
    }

    fn task_target(&mut self, seen: &Seen<'_>) -> Vec2 {
        let Some(tasks) = seen.tasks else {
            return Vec2::INF;
        };
        let Some(offer) = tasks.offer.as_ref().filter(|offer| !offer.is_pickup) else {
            return Vec2::INF;
        };
        if !offer.is_one_place {
            return self.nearest_live_instance(seen, &offer.event);
        }
        let at = tasks.contact;
        if at != Vec2::INF {
            let tile = seen.city.world_to_tile(at);
            if !seen.city.map.is_walkable(tile) || seen.city.is_obstructed(tile) {
                return self.reachable_near(seen, at);
            }
        }
        at
    }

    /// The nearest live instance of `row` when first asked, and that same one after, for as long as it lasts.
    fn nearest_live_instance(&mut self, seen: &Seen<'_>, row: &str) -> Vec2 {
        let of_row = |id: EventId| {
            seen.events
                .now(id)
                .filter(|now| now.phase != EventPhase::Gone && now.row.id() == row)
        };
        if self.task.is_some_and(|id| of_row(id).is_none()) {
            self.task = None;
        }
        if self.task.is_none() {
            let mut best = f64::INFINITY;
            for &id in seen.events.ids() {
                let Some(now) = of_row(id) else { continue };
                let distance = seen.her.distance_squared_to(now.place);
                if distance < best {
                    best = distance;
                    self.task = Some(id);
                }
            }
        }
        match self.task.and_then(of_row).map(|now| now.place) {
            Some(place) => self.reachable_near(seen, place),
            None => Vec2::INF,
        }
    }

    /// The open ground nearest `center`, clear of bodies where there is such ground, or `center` itself.
    fn reachable_near(&mut self, seen: &Seen<'_>, center: Vec2) -> Vec2 {
        let center_tile = seen.city.world_to_tile(center);
        let clear = self.body_clear_tiles(seen);
        if stands_open(seen, center_tile, &clear) {
            return center;
        }
        for keep_clear in [&clear, &CellSet::default()] {
            for radius in 1..=SEARCH_RADIUS {
                for offset in ring_nearest_first(radius) {
                    let tile = center_tile + offset;
                    if stands_open(seen, tile, keep_clear) {
                        return seen.city.tile_to_world(tile);
                    }
                }
            }
        }
        center
    }

    /// The nearest calm tile by walking, preferring the ground a plan prefers; `toward_home` scores a tile by the walk
    /// there and on home.
    fn nearest_calm(&mut self, seen: &Seen<'_>, toward_home: bool) -> Vec2 {
        let city = seen.city;
        let here = city.world_to_tile(seen.her);
        let home = city.world_to_tile(city.map.home_world_position());
        let hazards = hazard_tiles(seen);
        let mut guarded = hazards.clone();
        for &tile in self.body_clear_tiles(seen).iter() {
            guarded.insert(tile);
        }
        let none = CellSet::default();
        for (sidewalk_only, off) in [
            (true, &guarded),
            (false, &guarded),
            (false, &hazards),
            (false, &none),
        ] {
            let mut blocked = self.blocked(seen, sidewalk_only, off);
            blocked.erase(&here);
            let field = city.walk_field(here, &blocked);
            let way_home = toward_home.then(|| {
                let mut blocked = blocked.clone();
                blocked.erase(&home);
                city.walk_field(home, &blocked)
            });
            let mut best: Option<(i64, Cell)> = None;
            for tile in calm_tiles_left(seen) {
                let distance = city.map.distance_at(&field, tile);
                let more = way_home
                    .as_ref()
                    .map_or(0, |field| city.map.distance_at(field, tile));
                if distance < 0 || more < 0 {
                    continue;
                }
                if best.is_none_or(|(least, _)| distance + more < least) {
                    best = Some((distance + more, tile));
                }
            }
            if let Some((_, tile)) = best {
                return city.tile_to_world(tile);
            }
        }
        Vec2::INF
    }

    /// What no plan steps on: the closed, soft-sealed and obstructed tiles, a boom's ground, a latched door's body and
    /// the posts, with `off` on top and every `ROAD` tile while `sidewalk_only`.
    fn blocked(&mut self, seen: &Seen<'_>, sidewalk_only: bool, off: &CellSet) -> CellSet {
        let city = seen.city;
        let mut blocked = CellSet::default();
        if sidewalk_only {
            let size = city.size_in_tiles();
            for (index, &cost) in self.steps.iter().enumerate() {
                if cost > 1 {
                    let index = index as i32;
                    blocked.insert(Cell::new(index % size.x, index / size.x));
                }
            }
        }
        let gate = self.gate_ground(seen).to_vec();
        let latched = self.latched_door_bodies(seen);
        let tiles = city
            .today
            .closed_tile_set()
            .iter()
            .chain(city.today.soft_sealed_tiles().iter())
            .copied()
            .chain(city.obstructed_tiles().iter().map(|(tile, _)| *tile))
            .chain(gate)
            .chain(latched)
            .chain(self.post_ground.iter().copied())
            .chain(off.iter().copied());
        for tile in tiles {
            blocked.insert(tile);
        }
        blocked
    }

    /// Every tile whose center lies within her body's reach of a standing body's surface: the planned bodies of the day,
    /// wherever they are, and the live ones where they stand.
    pub fn body_clear_tiles(&mut self, seen: &Seen<'_>) -> CellSet {
        let mut clear = CellSet::default();
        for &id in seen.plans.ids() {
            let (plan, today) = (seen.plans.plan(id), seen.plans.today(id));
            if !plan.stands_as_a_fixed_body()
                || today.is_in_the_world()
                || !plan.is_placed()
                || today.is_spent()
            {
                continue;
            }
            let version = plan.version();
            if self.planned.get(&id).is_none_or(|known| known.0 != version) {
                let pieces = BodyStance::of_plan(&seen.city, plan).pieces();
                let tiles = tiles_near_pieces(seen, &pieces, BODY_CLEARANCE);
                self.planned.insert(id, (version, tiles));
            }
            for &tile in self.planned.get(&id).map_or(&[][..], |known| &known.1) {
                clear.insert(tile);
            }
        }
        for &id in seen.events.ids() {
            if let Some(now) = seen.events.now(id).filter(|now| is_standing_body(now)) {
                for tile in tiles_near_pieces(seen, &standing_pieces(seen, now), BODY_CLEARANCE) {
                    clear.insert(tile);
                }
            }
        }
        clear
    }

    /// Every tile within a door's reach, but for the tiles of any door body's own crossing line.
    pub fn door_tiles(&mut self, seen: &Seen<'_>) -> CellSet {
        let mut near = CellSet::default();
        let mut lines = CellSet::default();
        for &id in seen.plans.ids() {
            let (plan, today) = (seen.plans.plan(id), seen.plans.today(id));
            if !plan.is_placed() || today.is_spent() || !plan.detains_again() {
                continue;
            }
            let mut door = BodyStance::of_plan(&seen.city, plan).center();
            let mut facing = plan.faces();
            if today.is_in_the_world() {
                if today.its_event_is_gone() {
                    continue;
                }
                door = today.where_it_stands_now(plan);
                facing = today.faces_now(plan);
            }
            let trigger = plan.detain_distance();
            let distance = seen.her.distance_to(door);
            if self.latched.contains(&id) {
                if distance <= trigger {
                    continue;
                }
                self.latched.retain(|other| *other != id);
            }
            let reach = if distance <= trigger + ARRIVE_RADIUS {
                trigger
            } else {
                trigger + ARRIVE_RADIUS
            };
            add_door_reach(seen, door, facing, reach, &mut near, &mut lines);
        }
        for tile in lines.iter() {
            near.erase(tile);
        }
        near
    }

    /// Notes which doors are latched round where she stands, as one lets her go.
    pub fn latch_the_doors_round_her(&mut self, seen: &Seen<'_>) {
        self.latched = doors(seen)
            .filter(|(_, plan)| plan.detains_again())
            .filter(|(id, plan)| {
                seen.her.distance_to(door_now(seen, *id, plan)) <= plan.detain_distance()
            })
            .map(|(id, _)| id)
            .collect();
    }

    fn latched_door_bodies(&self, seen: &Seen<'_>) -> Vec<Cell> {
        self.latched
            .iter()
            .flat_map(|&id| {
                let plan = seen.plans.plan(id);
                let reach = plan.solid_reach() + tuning::PLAYER_BODY_RADIUS;
                tiles_near_point(seen, door_now(seen, id, plan), reach)
            })
            .collect()
    }

    /// The ground under a street door's boom, nearer it than any other door body. No walk goes through a boom.
    fn gate_ground(&mut self, seen: &Seen<'_>) -> &[Cell] {
        self.gate_ground.get_or_insert_with(|| {
            let doors: Vec<(PlanId, &EventPlan)> =
                doors(seen).filter(|(_, plan)| plan.is_door()).collect();
            let center = |plan: &EventPlan| BodyStance::of_plan(&seen.city, plan).center();
            let mut ground = Vec::new();
            for &(gate_id, gate) in &doors {
                if gate.gate().is_none() {
                    continue;
                }
                let at = center(gate);
                let reach = gate.solid_reach() + tuning::PLAYER_BODY_RADIUS + ARRIVE_RADIUS;
                let middle = seen.city.world_to_tile(at);
                for tile in square(seen, middle, reach) {
                    let point = seen.city.tile_to_world(tile);
                    let distance = point.distance_to(at);
                    let nearer_another = doors.iter().any(|&(id, other)| {
                        id != gate_id && point.distance_to(center(other)) < distance
                    });
                    if distance <= reach && !nearer_another {
                        ground.push(tile);
                    }
                }
            }
            ground
        })
    }

    /// The ground a leg keeps off once an event's body has caught her.
    pub fn ground_round_body(&self, seen: &Seen<'_>, id: EventId) -> Vec<Cell> {
        seen.events.now(id).map_or_else(Vec::new, |now| {
            tiles_near_pieces(seen, &standing_pieces(seen, now), CAUGHT_CLEARANCE)
        })
    }

    /// The same for a spot on a wall or a barrier.
    pub fn ground_round_point(&self, seen: &Seen<'_>, point: Vec2) -> Vec<Cell> {
        tiles_near_point(seen, point, CAUGHT_CLEARANCE)
    }

    /// The tiles the last plan chose to cross of a body's clearance and a door's reach.
    pub fn crossed(&self) -> &CellSet {
        &self.crossed
    }

    /// The cheapest walk from one tile to another, its straight runs cut; empty where nothing reaches. `avoid` is kept
    /// off outright, then priced, and only then are the hazards walked through.
    pub fn plan(&mut self, seen: &Seen<'_>, from: Cell, to: Cell, avoid: &CellSet) -> Vec<Cell> {
        let to = self.standable_near(seen, to);
        let clear = self.body_clear_tiles(seen);
        let doors = self.door_tiles(seen);
        let mut costs: OrderedMap<Cell, i64> = OrderedMap::new();
        for &tile in clear.iter() {
            costs.insert(tile, CLEARANCE_STEP_COST);
        }
        for &tile in doors.iter() {
            costs.insert(tile, DOOR_STEP_COST);
        }
        let mut soft = costs.clone();
        for &tile in avoid.iter() {
            let known = soft.get(&tile).copied().unwrap_or(0);
            soft.insert(tile, known.max(AVOID_STEP_COST));
        }
        self.crossed = CellSet::default();
        let none = CellSet::default();
        let mut tiers = Vec::new();
        if !avoid.is_empty() {
            tiers.push((avoid, &costs, true));
        }
        tiers.push((&none, &soft, true));
        tiers.push((&none, &soft, false));
        for (keep_off, costs, avoid_hazards) in tiers {
            let path = self.cheapest(seen, (from, to), keep_off, costs, avoid_hazards);
            if path.is_empty() {
                continue;
            }
            for tile in &path {
                if clear.has(tile) || doors.has(tile) {
                    self.crossed.insert(*tile);
                }
            }
            return self.simplify(seen, &path);
        }
        Vec::new()
    }

    /// `tile`, or where every plan blocks it the nearest walkable tile beside it that none does, out to two tiles.
    fn standable_near(&mut self, seen: &Seen<'_>, tile: Cell) -> Cell {
        let blocked = self.blocked(seen, false, &CellSet::default());
        let stands = |at: Cell| seen.city.map.is_walkable(at) && !blocked.has(&at);
        if stands(tile) {
            return tile;
        }
        for radius in 1..3_i32 {
            let mut best: Option<(f64, Cell)> = None;
            for dy in -radius..=radius {
                for dx in -radius..=radius {
                    let near = tile + Cell::new(dx, dy);
                    let distance = Vec2::new(f64::from(dx), f64::from(dy)).length();
                    if dx.abs().max(dy.abs()) == radius
                        && stands(near)
                        && best.is_none_or(|(least, _)| distance < least)
                    {
                        best = Some((distance, near));
                    }
                }
            }
            if let Some((_, near)) = best {
                return near;
            }
        }
        tile
    }

    fn cheapest(
        &mut self,
        seen: &Seen<'_>,
        (from, to): (Cell, Cell),
        keep_off: &CellSet,
        costs: &OrderedMap<Cell, i64>,
        avoid_hazards: bool,
    ) -> Vec<Cell> {
        let mut hazards = if avoid_hazards {
            hazard_tiles(seen)
        } else {
            CellSet::default()
        };
        for &tile in keep_off.iter() {
            hazards.insert(tile);
        }
        // The end is exempt from what guards it, and the start from everything, or nothing could be swept from it.
        hazards.erase(&to);
        let mut blocked = self.blocked(seen, false, &hazards);
        blocked.erase(&from);
        let extra: Vec<(Cell, i64)> = costs
            .iter()
            .filter(|(tile, _)| **tile != to)
            .map(|(tile, cost)| (*tile, *cost))
            .collect();
        let ring = (DOOR_STEP_COST + ROAD_STEP_COST + 2) as usize;
        let ground = weighted::Ground {
            size: seen.city.size_in_tiles(),
            walkable: &self.walkable,
            steps: &self.steps,
            ring,
        };
        let field = ground.sweep(from, &blocked, &extra, to);
        let distance = |tile: Cell| seen.city.map.distance_at(&field, tile);
        if distance(to) < 0 {
            return Vec::new();
        }
        let mut reversed = vec![to];
        let mut current = to;
        while current != from {
            let mut next = current;
            let mut least = distance(current);
            for step in STEPS {
                let beside = current + step;
                let here = distance(beside);
                if here >= 0 && here < least {
                    next = beside;
                    least = here;
                }
            }
            if next == current {
                return Vec::new();
            }
            reversed.push(next);
            current = next;
        }
        reversed.reverse();
        reversed
    }

    fn simplify(&self, seen: &Seen<'_>, path: &[Cell]) -> Vec<Cell> {
        if path.len() <= 2 {
            return path.to_vec();
        }
        let hazards = hazard_circles(seen);
        let mut simplified = vec![path[0]];
        let mut anchor = 0;
        for probe in 2..path.len() {
            // A tile of a clearance the plan chose to cross stays a waypoint, so it can be moved to its roomiest point.
            if self.crossed.has(&path[probe - 1])
                || !line_of_sight(seen, path[anchor], path[probe], &hazards)
            {
                simplified.push(path[probe - 1]);
                anchor = probe - 1;
            }
        }
        simplified.push(path[path.len() - 1]);
        simplified
    }

    /// The tile a plan starts from: hers, or where that is no open ground the nearest open one, outside a door's reach.
    pub fn standing_tile(&mut self, seen: &Seen<'_>) -> Cell {
        let tile = seen.city.world_to_tile(seen.her);
        if seen.city.is_open(tile) {
            return tile;
        }
        let doors = self.door_tiles(seen);
        for keep_off in [&doors, &CellSet::default()] {
            let mut best: Option<(f64, Cell)> = None;
            for dy in -2..3 {
                for dx in -2..3 {
                    let near = tile + Cell::new(dx, dy);
                    let distance = seen.city.tile_to_world(near).distance_to(seen.her);
                    if seen.city.is_open(near)
                        && !keep_off.has(&near)
                        && best.is_none_or(|(least, _)| distance < least)
                    {
                        best = Some((distance, near));
                    }
                }
            }
            if let Some((_, near)) = best {
                return near;
            }
        }
        tile
    }

    /// The waypoints of `path`: each tile's middle, but the roomiest point of a tile of a clearance it crosses.
    pub fn to_world(&self, seen: &Seen<'_>, path: &[Cell]) -> Vec<Vec2> {
        let waypoint = |(k, &tile): (usize, &Cell)| {
            let is_crossed = self.crossed.has(&tile);
            if k == 0 && is_crossed && seen.city.world_to_tile(seen.her) == tile {
                seen.her
            } else if k > 0 && is_crossed {
                roomiest_point(seen, tile)
            } else {
                seen.city.tile_to_world(tile)
            }
        };
        path.iter().enumerate().map(waypoint).collect()
    }

    /// The eight compass points as the maneuver tries them: most away from what caught her first, and any that would
    /// carry her `reach` into a door's circle last.
    pub fn unstick_order(&self, seen: &Seen<'_>, away: Vec2, reach: f64) -> Vec<Vec2> {
        let mut order: Vec<Vec2> = UNSTICK.iter().map(|&(x, y)| Vec2::new(x, y)).collect();
        if away != Vec2::ZERO {
            base::sort::sort_custom(&mut order, |a: &Vec2, b: &Vec2| a.dot(away) > b.dot(away));
        }
        let into_a_door = |direction: &Vec2| {
            let point = seen.her + *direction * reach;
            doors(seen).any(|(id, plan)| {
                plan.detains_again()
                    && point.distance_to(door_now(seen, id, plan)) <= plan.detain_distance()
            })
        };
        let (into, mut clear): (Vec<Vec2>, Vec<Vec2>) = order.into_iter().partition(into_a_door);
        clear.extend(into);
        clear
    }
}

fn exit(seen: &Seen<'_>, kind: base::CityExit) -> Vec2 {
    seen.exits.get(&kind).copied().unwrap_or(Vec2::INF)
}

/// The day's placed, unspent plans, in the list's order.
fn doors<'a>(seen: &Seen<'a>) -> impl Iterator<Item = (PlanId, &'a EventPlan)> {
    let plans = seen.plans;
    plans.ids().iter().filter_map(move |&id| {
        let plan = plans.plan(id);
        (plan.is_placed() && !plans.today(id).is_spent()).then_some((id, plan))
    })
}

/// Where a door body stands now.
fn door_now(seen: &Seen<'_>, id: PlanId, plan: &EventPlan) -> Vec2 {
    let today = seen.plans.today(id);
    if today.is_in_the_world() {
        today.where_it_stands_now(plan)
    } else {
        BodyStance::of_plan(&seen.city, plan).center()
    }
}

/// A live body the walk keeps clear of: solid now, and of a row whose body stands still.
fn is_standing_body(now: &EventNow) -> bool {
    now.phase != EventPhase::Gone && now.solid.is_some() && now.row.stands_as_a_fixed_body()
}

fn standing_pieces(seen: &Seen<'_>, now: &EventNow) -> Vec<StandingPiece> {
    seen.events
        .stance(now.id)
        .map_or_else(Vec::new, |stance| stance.pieces_at(now.place, now.facing))
}

/// How far a lethal event that stands shuts the ground round it, 0 for none.
fn catch_of(now: &EventNow) -> f64 {
    if now.phase == EventPhase::Gone {
        0.0
    } else {
        now.row.catch_shuts_within()
    }
}

/// The ground each live standing lethal event shuts, as a middle and a reach.
pub fn hazard_circles(seen: &Seen<'_>) -> Vec<(Vec2, f64)> {
    seen.events
        .ids()
        .iter()
        .filter_map(|&id| seen.events.now(id))
        .filter(|now| catch_of(now) > 0.0)
        .map(|now| (now.place, catch_of(now) + HAZARD_MARGIN))
        .collect()
}

/// Whether `point` is on ground one of `circles` shuts.
pub fn is_within_any(point: Vec2, circles: &[(Vec2, f64)]) -> bool {
    circles
        .iter()
        .any(|&(middle, reach)| point.distance_to(middle) <= reach)
}

/// Every tile any of whose ground lies within a lethal reach, by its nearest point.
fn hazard_tiles(seen: &Seen<'_>) -> CellSet {
    let mut tiles = CellSet::default();
    for (middle, reach) in hazard_circles(seen) {
        for tile in square(seen, seen.city.world_to_tile(middle), reach) {
            if nearest_distance(seen, tile, middle) <= reach {
                tiles.insert(tile);
            }
        }
    }
    tiles
}

fn nearest_distance(seen: &Seen<'_>, tile: Cell, point: Vec2) -> f64 {
    let ground: Rect = seen
        .city
        .tile_rect_to_world(CellRect::new(tile.x, tile.y, 1, 1));
    point.distance_to(point.clamp(ground.position, ground.end()))
}

/// The tiles of the square round `middle` that may lie within `reach`.
fn square(seen: &Seen<'_>, middle: Cell, reach: f64) -> impl Iterator<Item = Cell> {
    let span = seen.city.grid().most_tiles_in(reach) as i32 + 1;
    (-span..=span).flat_map(move |dy| (-span..=span).map(move |dx| middle + Cell::new(dx, dy)))
}

fn tiles_near_point(seen: &Seen<'_>, point: Vec2, margin: f64) -> Vec<Cell> {
    square(seen, seen.city.world_to_tile(point), margin)
        .filter(|&tile| seen.city.tile_to_world(tile).distance_to(point) < margin)
        .collect()
}

/// The angle a piece lies at: its axis for a shape with a spine and for a rectangle, none for a disc.
fn angle_of(piece: &StandingPiece) -> f64 {
    let shape: &GroundShape = piece.ground_shape();
    if shape.is_rect() || shape.spine_half_length() > 0.0 {
        piece.axis().angle()
    } else {
        0.0
    }
}

/// How far `point` is from a piece's surface.
fn distance_to_piece(piece: &StandingPiece, point: Vec2) -> f64 {
    let shape = piece.ground_shape();
    let local = (point - piece.center()).rotated(-angle_of(piece));
    shape.distance_to_spine(local) - shape.rounding_radius()
}

fn tiles_near_pieces(seen: &Seen<'_>, pieces: &[StandingPiece], margin: f64) -> Vec<Cell> {
    let mut near = Vec::new();
    for piece in pieces {
        let reach = piece.ground_shape().reach() + margin;
        let middle = seen.city.world_to_tile(piece.center());
        near.extend(
            square(seen, middle, reach)
                .filter(|&tile| distance_to_piece(piece, seen.city.tile_to_world(tile)) < margin),
        );
    }
    near
}

/// Adds a door's reach to `near` and its crossing line to `lines`.
fn add_door_reach(
    seen: &Seen<'_>,
    door: Vec2,
    facing: Vec2,
    reach: f64,
    near: &mut CellSet,
    lines: &mut CellSet,
) {
    let axis = facing.normalized();
    for tile in square(seen, seen.city.world_to_tile(door), reach) {
        let offset = seen.city.tile_to_world(tile) - door;
        if offset.length() > reach {
            continue;
        }
        let size = seen.city.grid().size_of(tile);
        let half = (size.x() * axis.y().abs() + size.y() * axis.x().abs()) * 0.5;
        // At most half the tile across: a door stands on the line between two lanes, so both are the crossing.
        if axis != Vec2::ZERO && offset.cross(axis).abs() <= half + 0.01 {
            lines.insert(tile);
        } else {
            near.insert(tile);
        }
    }
}

fn stands_open(seen: &Seen<'_>, tile: Cell, keep_clear: &CellSet) -> bool {
    seen.city.is_open(tile) && !seen.city.is_obstructed(tile) && !keep_clear.has(&tile)
}

/// The tiles of the square ring `radius` out, nearest first, ties in row order.
fn ring_nearest_first(radius: i32) -> Vec<Cell> {
    let mut ring = Vec::new();
    for dy in -radius..=radius {
        for dx in -radius..=radius {
            if dx.abs().max(dy.abs()) == radius {
                ring.push(Cell::new(dx, dy));
            }
        }
    }
    // A stable sort keeps the row order among equals, as the old insertion did.
    ring.sort_by_key(|offset| offset.length_squared());
    ring
}

/// The calm tiles, less those of a lot the day no longer counts as calm, which is being taken while she watches.
fn calm_tiles_left(seen: &Seen<'_>) -> Vec<Cell> {
    let city = seen.city;
    let calm = city.today.calm_blocks_now();
    let mut going = CellSet::default();
    for block in city.map.blocks_with_plans() {
        if calm.contains(&block) {
            continue;
        }
        for tile in city.map.rect_tiles(city.map.lot_rect(block)) {
            if Tile::is_calm(city.tile_at(tile)) {
                going.insert(tile);
            }
        }
    }
    let mut left = city.calm_tiles();
    left.retain(|tile| !going.has(tile));
    left
}

/// Whether a straight run between two tiles stays on open, unobstructed, safe ground off the carriageway, with room to
/// each side. A diagonal cut is refused outright: it can cross a corner no walk crossed.
fn line_of_sight(seen: &Seen<'_>, a: Cell, b: Cell, hazards: &[(Vec2, f64)]) -> bool {
    if a.x != b.x && a.y != b.y {
        return false;
    }
    let (start, stop) = (seen.city.tile_to_world(a), seen.city.tile_to_world(b));
    let offset = stop - start;
    if offset.length() < 0.001 {
        return true;
    }
    let side = Vec2::new(-offset.y(), offset.x()).normalized() * SIGHT_CLEARANCE;
    let steps = base::floats::ceili(offset.length() / SIGHT_STEP).max(1);
    (0..=steps).all(|i| {
        let middle = start.lerp(stop, i as f64 / steps as f64);
        [middle, middle + side, middle - side]
            .into_iter()
            .all(|point| {
                let tile = seen.city.world_to_tile(point);
                seen.city.is_open(tile)
                    && !seen.city.is_obstructed(tile)
                    && seen.city.tile_at(tile) != TileType::Road
                    && !is_within_any(point, hazards)
            })
    })
}

/// The point of `tile` farthest from every standing body and wall beside it, or its middle where nothing is near.
fn roomiest_point(seen: &Seen<'_>, tile: Cell) -> Vec2 {
    let middle = seen.city.tile_to_world(tile);
    let pieces = pieces_near(seen, middle, tuning::TILE_SIZE as f64 * 3.0);
    if pieces.is_empty() {
        return middle;
    }
    let mut walls = Vec::new();
    for dy in -1..2 {
        for dx in -1..2 {
            let near = tile + Cell::new(dx, dy);
            if near != tile && !seen.city.is_open(near) {
                walls.push(near);
            }
        }
    }
    let room_at = |point: Vec2| {
        let mut room = f64::INFINITY;
        for piece in &pieces {
            room = base::floats::minf(room, distance_to_piece(piece, point));
        }
        for &wall in &walls {
            room = base::floats::minf(room, nearest_distance(seen, wall, point));
        }
        room
    };
    let (mut best, mut best_room) = (middle, room_at(middle));
    let steps = base::floats::roundi(NUDGE_REACH / NUDGE_STEP);
    for sy in -steps..=steps {
        for sx in -steps..=steps {
            let point = middle + Vec2::new(sx as f64, sy as f64) * NUDGE_STEP;
            let room = room_at(point);
            if room > best_room + 0.01 {
                (best, best_room) = (point, room);
            }
        }
    }
    best
}

/// Every solid piece of a standing body within `radius` of `point`: the live ones, then the planned not yet built.
fn pieces_near(seen: &Seen<'_>, point: Vec2, radius: f64) -> Vec<StandingPiece> {
    let mut pieces = Vec::new();
    let near = |piece: &StandingPiece| {
        piece.center().distance_to(point) - piece.ground_shape().reach() <= radius
    };
    for &id in seen.events.ids() {
        if let Some(now) = seen.events.now(id).filter(|now| is_standing_body(now)) {
            pieces.extend(standing_pieces(seen, now).into_iter().filter(near));
        }
    }
    for (id, plan) in doors(seen) {
        if seen.plans.today(id).is_in_the_world() || !plan.stands_as_a_fixed_body() {
            continue;
        }
        let Some(shape) = plan.ground_shape() else {
            continue;
        };
        let stance = BodyStance::of_plan(&seen.city, plan);
        if stance.center().distance_to(point) <= radius + shape.reach() * 2.0 {
            pieces.extend(stance.pieces().into_iter().filter(near));
        }
    }
    pieces
}

#[cfg(test)]
mod tests;
