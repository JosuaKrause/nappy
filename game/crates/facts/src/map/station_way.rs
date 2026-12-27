//! The way to the power station's front door as a figure on foot walks it: the flood toward it, the first way there,
//! the way given again from where it stands when ground shuts on the one it has, which ground is the door and the step
//! into the doorway.
//!
//! Replaces `src/resistance/station_way.gd` and the door of `src/events/simulation/way_in.gd`. It stands here since two
//! parts ask it and a part names no other: whoever sends the figure asks the first way, and the figure's own event the
//! rest.
//!
//! **The carriageway costs [`ROAD_COST`] a tile and every other walkable tile one**, so a way keeps to sidewalks,
//! crossings and open ground, and a figure does not hold the traffic for a few tiles saved.

use crate::below::*;
use crate::{CityNow, Mover, WorldMap};
use std::collections::BTreeMap;

/// What a carriageway tile costs to walk, against one for any other walkable tile.
const ROAD_COST: i32 = 27;
/// How many lists hold the tiles a flood has still to take up: one for each cost ahead, and that of the one taken.
const RING: usize = ROAD_COST as usize + 1;
/// The most tiles one asking may take off its queue, so that ground with no way out never costs a step more than this.
/// A longer way round is missed.
const REPLAN_EXPANSIONS: u32 = 600;
const UNREACHED: i32 = -1;
const STEPS: [Cell; 4] = [Cell::RIGHT, Cell::DOWN, Cell::LEFT, Cell::UP];

/// The first way of a figure sent to the door, as whoever sends it walks it.
#[derive(Clone, Debug, PartialEq)]
pub struct FirstWay {
    /// Where it starts and the corners from there; empty where the city has no station or it starts at the door.
    pub places: Vec<Vec2>,
    /// Whether it ends on the door's ground: where no way does, it goes as far toward the door as the ground goes.
    pub reaches_the_door: bool,
}

/// A figure's way to the door, laid as it is sent.
pub struct StationWay {
    mover: Mover,
    door: CellRect,
    width: i32,
    /// The cost of walking from each tile to the door's ground over the ground as it was when the figure was sent,
    /// entering every tile on the way at its cost. It is what every later asking is guided by: a lower bound while
    /// ground is only ever shut. Empty where the city has no station.
    to_go: Vec<i32>,
}

/// What a tile costs to walk onto.
fn cost_of(city: CityNow<'_>, tile: Cell) -> i32 {
    if city.tile_at(tile) == TileType::Road {
        ROAD_COST
    } else {
        1
    }
}

impl StationWay {
    /// The door of the city's power station, and how far it is from everywhere a figure that walks as `mover` may
    /// stand. A city with no station has a door nowhere.
    pub fn lay(city: CityNow<'_>, mover: Mover) -> Self {
        let has_one = city.map.has_power_station();
        let mut way = Self {
            mover,
            door: city.map.power_station_door_tiles(),
            width: city.size_in_tiles().x,
            to_go: Vec::new(),
        };
        if has_one {
            way.to_go = way.flood(city, way.door.cells());
        }
        way
    }

    /// The cost of walking from each tile to a source, entering every tile on the way at its cost.
    fn flood(&self, city: CityNow<'_>, sources: impl IntoIterator<Item = Cell>) -> Vec<i32> {
        let size = city.size_in_tiles();
        let mut field = vec![UNREACHED; (size.x * size.y).max(0) as usize];
        // The tiles still to be taken up, by how far they are: no step costs more than a tile of the carriageway, so all of
        // them lie within that of the one that is taken. How far a tile is does not hang on the order within one list.
        let mut ring: Vec<Vec<usize>> = vec![Vec::new(); RING];
        let mut waiting = 0;
        for tile in sources {
            if city.in_bounds(tile) && city.passable(tile, self.mover) {
                let at = self.index(tile);
                field[at] = 0;
                ring[0].push(at);
                waiting += 1;
            }
        }
        let mut far = 0;
        while waiting > 0 {
            let list = far as usize % RING;
            let Some(at) = ring[list].pop() else {
                far += 1;
                continue;
            };
            waiting -= 1;
            if far != field[at] {
                continue;
            }
            for step in STEPS {
                let next = self.tile_of(at) + step;
                if !city.in_bounds(next) {
                    continue;
                }
                let index = self.index(next);
                let known = field[index];
                // Nothing is nearer by a way taken up later.
                if known != UNREACHED && known <= far {
                    continue;
                }
                let through = far + cost_of(city, next);
                if (known == UNREACHED || through < known) && city.passable(next, self.mover) {
                    field[index] = through;
                    ring[through as usize % RING].push(index);
                    waiting += 1;
                }
            }
        }
        field
    }

    /// The way from `from` over the ground as it is, asked as the figure is sent, before the first
    /// [`StationWay::way_from`].
    pub fn first_way(&self, city: CityNow<'_>, from: Vec2) -> FirstWay {
        let start = city.world_to_tile(from);
        if self.to_go.is_empty() || self.door.has_cell(start) {
            return FirstWay {
                places: Vec::new(),
                reaches_the_door: !self.to_go.is_empty(),
            };
        }
        let reaches_the_door = self.had_a_way_from(city, start);
        let tiles = if reaches_the_door {
            self.down(city, &self.to_go, start)
        } else {
            self.toward_the_door(city, start)
        };
        FirstWay {
            places: corners(city, from, &tiles),
            reaches_the_door,
        }
    }

    /// The tiles from `from` (not included) down `field` to its source, each step to the neighbor it was reached from,
    /// keeping its heading where that is one, so that a way is long straight runs and no staircase.
    fn down(&self, city: CityNow<'_>, field: &[i32], from: Cell) -> Vec<Cell> {
        let is_at = |tile: Cell, cost: i32| city.in_bounds(tile) && field[self.index(tile)] == cost;
        let mut tiles = Vec::new();
        let mut at = from;
        let mut heading = Cell::ZERO;
        while city.in_bounds(at) && field[self.index(at)] > 0 {
            let wanted = field[self.index(at)] - cost_of(city, at);
            let next = if heading != Cell::ZERO && is_at(at + heading, wanted) {
                heading
            } else {
                match STEPS.into_iter().find(|&step| is_at(at + step, wanted)) {
                    Some(step) => step,
                    None => break,
                }
            };
            heading = next;
            at += next;
            tiles.push(at);
        }
        tiles
    }

    /// The way as far toward the door as the ground goes, for a figure no way leads there from: to the tile it can
    /// reach that is nearest the door's middle, the cheapest of those.
    fn toward_the_door(&self, city: CityNow<'_>, start: Cell) -> Vec<Cell> {
        let forward = self.flood(city, [start]);
        let middle = self.door.center();
        let apart = |tile: Cell| (tile.x - middle.x).abs() + (tile.y - middle.y).abs();
        let mut best = start;
        let mut nearest = apart(start);
        for (index, &far) in forward.iter().enumerate() {
            if far == UNREACHED {
                continue;
            }
            let tile = self.tile_of(index);
            let off = apart(tile);
            if off < nearest || (off == nearest && far < forward[self.index(best)]) {
                nearest = off;
                best = tile;
            }
        }
        if best == start {
            return Vec::new();
        }
        let mut tiles = vec![best];
        tiles.extend(self.down(city, &forward, best));
        tiles.reverse();
        if tiles.first() == Some(&start) {
            tiles.remove(0);
        }
        tiles
    }

    fn index(&self, tile: Cell) -> usize {
        (tile.y * self.width + tile.x).max(0) as usize
    }
    fn tile_of(&self, index: usize) -> Cell {
        let index = i32::try_from(index).expect("a tile of the map");
        Cell::new(index % self.width, index / self.width)
    }
    /// Whether a way led from `tile` to the door when the figure was sent.
    fn had_a_way_from(&self, city: CityNow<'_>, tile: Cell) -> bool {
        city.in_bounds(tile)
            && (self.to_go.get(self.index(tile))).is_some_and(|&far| far != UNREACHED)
    }

    /// Whether `at` is on the ground in front of the door, where a figure whose route ends goes in.
    pub fn is_at_the_door(&self, city: CityNow<'_>, at: Vec2) -> bool {
        !self.to_go.is_empty() && self.door.has_cell(city.world_to_tile(at))
    }

    /// The point in the doorway that a figure at the door `at` steps to before it is gone: the edge of the building's
    /// tile beside it. `None` where no building is beside it, and it is gone without a step.
    pub fn doorway_at(&self, city: CityNow<'_>, at: Vec2) -> Option<Vec2> {
        let tile = city.world_to_tile(at);
        let step = STEPS.into_iter().find(|&step| {
            city.in_bounds(tile + step) && city.tile_at(tile + step) == TileType::Building
        })?;
        let toward = Vec2::new(f64::from(step.x), f64::from(step.y));
        Some(city.tile_to_world(tile) + toward * city.grid().size_of(tile) * 0.5)
    }

    /// A way from `from` to the door over the ground as it is now, as `from` and the corners of it; empty where none
    /// is found within [`REPLAN_EXPANSIONS`] tiles, or `from` is at the door already.
    pub fn way_from(&self, city: CityNow<'_>, from: Vec2) -> Vec<Vec2> {
        let start = city.world_to_tile(from);
        if self.door.has_cell(start) || !self.had_a_way_from(city, start) {
            return Vec::new();
        }
        let first = self.index(start);
        let mut cost = BTreeMap::from([(first, 0)]);
        let mut came = BTreeMap::new();
        let mut heap = Heap::default();
        heap.push(self.cost_to_go(city, start), first);
        let mut expanded = 0;
        while expanded < REPLAN_EXPANSIONS {
            let Some(at) = heap.pop() else {
                break;
            };
            let tile = self.tile_of(at);
            if self.door.has_cell(tile) {
                let mut tiles = Vec::new();
                let mut back = at;
                while back != first {
                    tiles.push(self.tile_of(back));
                    back = came[&back];
                }
                tiles.reverse();
                return corners(city, from, &tiles);
            }
            expanded += 1;
            for step in STEPS {
                let next = tile + step;
                if !self.had_a_way_from(city, next) || !city.passable(next, self.mover) {
                    continue;
                }
                let index = self.index(next);
                let through = cost[&at] + cost_of(city, next);
                if cost.get(&index).is_some_and(|&known| known <= through) {
                    continue;
                }
                cost.insert(index, through);
                came.insert(index, at);
                heap.push(through + self.cost_to_go(city, next), index);
            }
        }
        Vec::new()
    }

    /// A lower bound on what it costs to walk from `tile` to the door now.
    fn cost_to_go(&self, city: CityNow<'_>, tile: Cell) -> i32 {
        (self.to_go[self.index(tile)] - cost_of(city, tile)).max(0)
    }
}

/// `from` and the places of the way through `tiles` (those after the one `from` stands on) where it turns or ends.
fn corners(city: CityNow<'_>, from: Vec2, tiles: &[Cell]) -> Vec<Vec2> {
    let mut corners = vec![from];
    let mut before = city.world_to_tile(from);
    for (k, &tile) in tiles.iter().enumerate() {
        let heading = tile - before;
        if tiles.get(k + 1).is_none_or(|&next| next - tile != heading) {
            corners.push(city.tile_to_world(tile));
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
