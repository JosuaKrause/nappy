//! The way to the power station's front door as a figure on foot walks it: which ground is the door, the step into the
//! doorway, and the way it is given again from where it stands when ground shuts on the one it has.
//!
//! Replaces `src/resistance/station_way.gd`, but for the first way, which whoever sends the figure lays, and the door of
//! `src/events/simulation/way_in.gd`.
//!
//! **The carriageway costs [`ROAD_COST`] a tile and every other walkable tile one**, so a way keeps to sidewalks,
//! crossings and open ground, and a figure does not hold the traffic for a few tiles saved.

use super::departure::holds_tile;
use base::{Cell, CellRect, TileType, Vec2};
use facts::{Mover, WorldMap};
use ports::GroundAndPlans;
use std::cmp::Reverse;
use std::collections::{BTreeMap, BinaryHeap};

/// What a carriageway tile costs to walk, against one for any other walkable tile.
const ROAD_COST: i32 = 27;
/// The most tiles one asking may take off its queue, so that ground with no way out never costs a step more than this.
/// A longer way round is missed.
const REPLAN_EXPANSIONS: u32 = 600;
const UNREACHED: i32 = -1;
const STEPS: [Cell; 4] = [Cell::RIGHT, Cell::DOWN, Cell::LEFT, Cell::UP];

pub(super) struct StationWay {
    door: CellRect,
    width: i32,
    /// The cost of walking from each tile to the door's ground over the ground as it was when the figure was sent,
    /// entering every tile on the way at its cost. It is what every later asking is guided by: a lower bound while
    /// ground is only ever shut. Empty where the city has no station.
    to_go: Vec<i32>,
}

/// What a tile costs to walk onto.
fn cost_of(on: &GroundAndPlans<'_>, tile: Cell) -> i32 {
    let is_road = on
        .ground
        .city()
        .is_some_and(|city| city.tile_at(tile) == TileType::Road);
    if is_road { ROAD_COST } else { 1 }
}

impl StationWay {
    /// The door of the city's power station, and how far it is from everywhere a figure that walks as `mover` may
    /// stand. A city with no station has a door nowhere.
    pub fn lay(on: &GroundAndPlans<'_>, mover: Mover) -> Self {
        let door = on
            .ground
            .city()
            .filter(|city| city.map.has_power_station())
            .map(|city| city.map.power_station_door_tiles());
        let mut way = Self {
            door: door.unwrap_or_default(),
            width: on.ground.size_in_tiles().x,
            to_go: Vec::new(),
        };
        if door.is_some() {
            way.flood(on, mover);
        }
        way
    }

    fn flood(&mut self, on: &GroundAndPlans<'_>, mover: Mover) {
        let world: &dyn WorldMap = &*on.ground;
        let size = world.size_in_tiles();
        self.to_go = vec![UNREACHED; (size.x * size.y).max(0) as usize];
        let mut open = BinaryHeap::new();
        let end = self.door.end();
        for y in self.door.position.y..end.y {
            for x in self.door.position.x..end.x {
                let tile = Cell::new(x, y);
                if world.in_bounds(tile) && world.passable(tile, mover) {
                    let at = self.index(tile);
                    self.to_go[at] = 0;
                    open.push(Reverse((0, at)));
                }
            }
        }
        while let Some(Reverse((far, at))) = open.pop() {
            if far != self.to_go[at] {
                continue;
            }
            for step in STEPS {
                let next = self.tile_of(at) + step;
                if !world.in_bounds(next) {
                    continue;
                }
                let index = self.index(next);
                let through = far + cost_of(on, next);
                let known = self.to_go[index];
                if (known == UNREACHED || through < known) && world.passable(next, mover) {
                    self.to_go[index] = through;
                    open.push(Reverse((through, index)));
                }
            }
        }
    }

    fn index(&self, tile: Cell) -> usize {
        (tile.y * self.width + tile.x).max(0) as usize
    }
    fn tile_of(&self, index: usize) -> Cell {
        let index = i32::try_from(index).expect("a tile of the map");
        Cell::new(index % self.width, index / self.width)
    }
    /// Whether a way led from `tile` to the door when the figure was sent.
    fn had_a_way_from(&self, world: &dyn WorldMap, tile: Cell) -> bool {
        world.in_bounds(tile)
            && (self.to_go.get(self.index(tile))).is_some_and(|&far| far != UNREACHED)
    }

    /// Whether `at` is on the ground in front of the door, where a figure whose route ends goes in.
    pub fn is_at_the_door(&self, world: &dyn WorldMap, at: Vec2) -> bool {
        !self.to_go.is_empty() && holds_tile(self.door, world.world_to_tile(at))
    }

    /// The point in the doorway that a figure at the door `at` steps to before it is gone: the edge of the building's
    /// tile beside it. `None` where no building is beside it, and it is gone without a step.
    pub fn doorway_at(&self, on: &GroundAndPlans<'_>, at: Vec2) -> Option<Vec2> {
        let world: &dyn WorldMap = &*on.ground;
        let city = on.ground.city()?;
        let tile = world.world_to_tile(at);
        let step = STEPS.into_iter().find(|&step| {
            world.in_bounds(tile + step) && city.tile_at(tile + step) == TileType::Building
        })?;
        let toward = Vec2::new(f64::from(step.x), f64::from(step.y));
        Some(world.tile_to_world(tile) + toward * world.grid().size_of(tile) * 0.5)
    }

    /// A way from `from` to the door over the ground as it is now, as `from` and the corners of it; empty where none
    /// is found within [`REPLAN_EXPANSIONS`] tiles, or `from` is at the door already.
    pub fn way_from(&self, on: &GroundAndPlans<'_>, from: Vec2, mover: Mover) -> Vec<Vec2> {
        let world: &dyn WorldMap = &*on.ground;
        let start = world.world_to_tile(from);
        if holds_tile(self.door, start) || !self.had_a_way_from(world, start) {
            return Vec::new();
        }
        let first = self.index(start);
        let mut cost = BTreeMap::from([(first, 0)]);
        let mut came = BTreeMap::new();
        let mut heap = Heap::default();
        heap.push(self.cost_to_go(on, start), first);
        let mut expanded = 0;
        while expanded < REPLAN_EXPANSIONS {
            let Some(at) = heap.pop() else {
                break;
            };
            let tile = self.tile_of(at);
            if holds_tile(self.door, tile) {
                let mut tiles = Vec::new();
                let mut back = at;
                while back != first {
                    tiles.push(self.tile_of(back));
                    back = came[&back];
                }
                tiles.reverse();
                return corners(world, from, &tiles);
            }
            expanded += 1;
            for step in STEPS {
                let next = tile + step;
                if !self.had_a_way_from(world, next) || !world.passable(next, mover) {
                    continue;
                }
                let index = self.index(next);
                let through = cost[&at] + cost_of(on, next);
                if cost.get(&index).is_some_and(|&known| known <= through) {
                    continue;
                }
                cost.insert(index, through);
                came.insert(index, at);
                heap.push(through + self.cost_to_go(on, next), index);
            }
        }
        Vec::new()
    }

    /// A lower bound on what it costs to walk from `tile` to the door now.
    fn cost_to_go(&self, on: &GroundAndPlans<'_>, tile: Cell) -> i32 {
        (self.to_go[self.index(tile)] - cost_of(on, tile)).max(0)
    }
}

/// `from` and the places of the way through `tiles` (those after the one `from` stands on) where it turns or ends.
fn corners(world: &dyn WorldMap, from: Vec2, tiles: &[Cell]) -> Vec<Vec2> {
    let mut corners = vec![from];
    let mut before = world.world_to_tile(from);
    for (k, &tile) in tiles.iter().enumerate() {
        let heading = tile - before;
        if tiles.get(k + 1).is_none_or(|&next| next - tile != heading) {
            corners.push(world.tile_to_world(tile));
        }
        before = tile;
    }
    corners
}

/// The old game's binary heap of tiles by priority. Its ties fall in its own way, and which of two ways of one length
/// is taken hangs on them, so no other heap may stand for it.
#[derive(Default)]
struct Heap {
    items: Vec<(i32, usize)>,
}

impl Heap {
    fn push(&mut self, priority: i32, item: usize) {
        self.items.push((priority, item));
        let mut at = self.items.len() - 1;
        while at > 0 {
            let parent = (at - 1) / 2;
            if self.items[parent].0 <= self.items[at].0 {
                break;
            }
            self.items.swap(at, parent);
            at = parent;
        }
    }

    fn pop(&mut self) -> Option<usize> {
        if self.items.is_empty() {
            return None;
        }
        let (_, top) = self.items.swap_remove(0);
        let mut at = 0;
        loop {
            let left = at * 2 + 1;
            let mut smallest = at;
            if left < self.items.len() && self.items[left].0 < self.items[smallest].0 {
                smallest = left;
            }
            if left + 1 < self.items.len() && self.items[left + 1].0 < self.items[smallest].0 {
                smallest = left + 1;
            }
            if smallest == at {
                break;
            }
            self.items.swap(at, smallest);
            at = smallest;
        }
        Some(top)
    }
}

#[cfg(test)]
mod tests;
