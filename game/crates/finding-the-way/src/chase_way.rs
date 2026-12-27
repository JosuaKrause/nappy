//! **The way a chaser follows toward somebody who may be a city away**, round the buildings between them: a sweep out
//! from her over the ground it can walk, kept fresh as she moves and read a step at a time.
//!
//! **Where there is a clear line to her it goes straight at her**, exactly as without a way; only where a building stands
//! between them does it follow the walk instead, aiming at the farthest of the next few tiles it can see.
//!
//! **One of these is one chaser's way**: when a sweep is begun hangs on how far that chaser is, and when it is taken up
//! on whether it has reached that chaser. So the root keeps one for each chaser that has one, and drops it with him.
//!
//! Replaces `src/world/chase_way.gd`.

use std::rc::Rc;

use base::floats::floori;
use base::{Cell, OrderedSet, TileGrid, Vec2};
use facts::{BLOCKED, Mover, WorldMap};
use ports::{ChaseWays, goal_of};

use crate::walk_field::WalkField;

/// How many tiles of a sweep one step of the chase runs: half the red arrow's slice, since this runs whenever she has
/// moved on.
const SWEEP_TILES_PER_STEP: u32 = 500;
/// How far, in tiles either way, she walks from where the sweep began before another is begun, at the least: a walk two
/// tiles stale is a corner cut wrong.
const REFRESH_TILES: i64 = 2;
/// And while the chaser is far, a sweep is begun only once she has walked a quarter of its walk to her from where the
/// last began: every sweep is many steps then, and a walk a quarter stale still takes it the right way round.
const REFRESH_SHARE: f64 = 4.0;
/// How many tiles down the sweep the chaser looks for the farthest it can see, so it cuts the corners the four-way walk
/// takes.
const LOOKAHEAD_TILES: usize = 6;
/// The order the walk down looks round a tile in, which decides between two tiles equally near her.
const ROUND: [Cell; 4] = [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN];

/// A sweep out from her and what it was begun with.
#[derive(Clone, Debug, Default)]
struct Swept {
    field: WalkField,
    /// The ground it is swept over, which the walk down it is asked against.
    ground: Rc<Vec<i32>>,
    /// Her tile it is swept from, and the tiles it is seeded from.
    from: Cell,
    seeds: Vec<Cell>,
    /// The two versions of what blocks her that it was begun under.
    versions: (i64, i64),
}

/// One chaser's way round to her.
#[derive(Clone, Debug, Default)]
pub struct ChaseWay {
    /// The sweep followed, where one has reached the chaser.
    followed: Swept,
    has_followed: bool,
    /// The sweep under way that will replace it.
    next: Swept,
    is_sweeping: bool,
    /// The ground laid out for the sweeps, and the state of what blocks her it was laid out for.
    ground_laid: Rc<Vec<i32>>,
    ground_versions: Option<(i64, i64)>,
    /// Where the city's tiles lie, for the one question that names no world.
    grid: Option<TileGrid>,
}

impl ChaseWay {
    pub fn new() -> Self {
        Self::default()
    }

    /// Whether the sweep followed was taken up before it had run out and never came as far as `from`.
    fn has_not_reached(&self, world: &dyn WorldMap, from: Vec2) -> bool {
        let tile = world.world_to_tile(from);
        !self.followed.field.is_done() && self.followed.field.length_at(tile).is_none()
    }

    /// Whether `tile` is ground the walk may step onto: asked before the sweep's length, which answers a blocked tile
    /// through its neighbors and would otherwise lead the chaser onto it.
    fn is_open(&self, world: &dyn WorldMap, tile: Cell) -> bool {
        if !world.in_bounds(tile) || !world.is_walkable(tile) {
            return false;
        }
        let width = world.size_in_tiles().x as usize;
        self.followed.ground[tile.y as usize * width + tile.x as usize] != BLOCKED
    }

    /// The open neighbor of `tile` nearest her that is nearer than `length`, with how near it is.
    fn step_down(&self, world: &dyn WorldMap, tile: Cell, length: u32) -> Option<(Cell, u32)> {
        let mut best = None;
        let mut best_length = length;
        for offset in ROUND {
            let next = tile + offset;
            if !self.is_open(world, next) {
                continue;
            }
            if let Some(next_length) = self.followed.field.length_at(next)
                && next_length < best_length
            {
                best = Some((next, next_length));
                best_length = next_length;
            }
        }
        best
    }
}

impl ChaseWays for ChaseWay {
    /// Begins a fresh sweep out from `her` when she has walked on from where the last began or what blocks her has
    /// changed, runs a slice of the one under way, and takes it up the moment it has reached `from`'s tile.
    fn keep_fresh(&mut self, world: &dyn WorldMap, mover: Mover, her: Vec2, from: Vec2) {
        if her == Vec2::INF || !world.has_ground() {
            return;
        }
        if self.grid.is_none() {
            self.grid = Some(world.grid().clone());
        }
        let versions = (world.day_record_version(), world.obstruction_version());
        if !self.is_sweeping {
            let her_tile = world.world_to_tile(her);
            let mut stale = REFRESH_TILES;
            if self.has_followed {
                let length = self.followed.field.length_at(world.world_to_tile(from));
                let length = length.map_or(-1.0, f64::from);
                stale = stale.max(floori(length / REFRESH_SHARE));
            }
            let at = self.followed.from;
            let moved = i64::from((her_tile.x - at.x).abs()) >= stale
                || i64::from((her_tile.y - at.y).abs()) >= stale;
            if self.has_followed
                && !moved
                && !self.has_not_reached(world, from)
                && self.followed.versions == versions
            {
                return;
            }
            if self.ground_versions != Some(versions) {
                self.ground_laid = Rc::new(world.ground_for(mover));
                self.ground_versions = Some(versions);
            }
            self.next.field.forget();
            self.next.ground = Rc::clone(&self.ground_laid);
            self.next.from = her_tile;
            self.next.versions = versions;
            self.next.seeds = goal_of(world, 0, her, 0.0, &[]).1;
            self.next.seeds.remove(0);
            self.is_sweeping = true;
            // Laying out the ground is a step's work of its own, like the sweep's own layout.
            return;
        }
        let next = &mut self.next;
        if next.field.has_begun() {
            next.field.sweep(world, SWEEP_TILES_PER_STEP);
        } else {
            let seeds = next.seeds.iter().map(|&tile| (0, tile));
            next.field.begin(world, &next.ground, seeds);
        }
        if next.field.is_done() || next.field.length_at(world.world_to_tile(from)).is_some() {
            std::mem::swap(&mut self.followed, &mut self.next);
            self.has_followed = true;
            self.is_sweeping = false;
        }
    }

    fn tiles_from(&self, world: &dyn WorldMap, _mover: Mover, from: Vec2) -> Option<u32> {
        if !self.knows_the_way(world, from) {
            return None;
        }
        self.followed.field.length_at(world.world_to_tile(from))
    }

    /// A step at a time as the sweep counts them, so the two can be set beside each other; 0 before the first sweep.
    fn tiles_straight_from(&self, from: Vec2) -> u32 {
        let Some(grid) = self.grid.as_ref().filter(|_| self.has_followed) else {
            return 0;
        };
        let off = (self.followed.from - grid.tile_at(from)).abs();
        (off.x + off.y) as u32
    }

    fn knows_the_way(&self, world: &dyn WorldMap, from: Vec2) -> bool {
        self.has_followed && !self.has_not_reached(world, from)
    }

    fn way_from(&self, world: &dyn WorldMap, mover: Mover, from: Vec2) -> Vec<Vec2> {
        let mut way = Vec::new();
        let Some(mut length) = self.tiles_from(world, mover, from) else {
            return way;
        };
        let mut tile = world.world_to_tile(from);
        let at_most = length;
        for _ in 0..at_most {
            let Some((next, nearer)) = self.step_down(world, tile, length) else {
                break;
            };
            (tile, length) = (next, nearer);
            way.push(world.tile_to_world(tile));
        }
        way
    }

    /// `straight` where the line to her is clear or no sweep has reached yet, else toward the farthest of the next
    /// [`LOOKAHEAD_TILES`] tiles down the walk that it can see along open ground, or the next one where it sees none.
    /// It sees her as it walks, less the street ground a car keeps to.
    fn toward(
        &self,
        world: &dyn WorldMap,
        mover: Mover,
        from: Vec2,
        her: Vec2,
        straight: Vec2,
    ) -> Vec2 {
        let sight = Mover::of(mover.layers_blocked() & !Mover::STREETS);
        let none = OrderedSet::new();
        if !self.has_followed || world.clear_line(from, her, Some(sight), &none) {
            return straight;
        }
        let mut tile = world.world_to_tile(from);
        let Some(mut length) = self.followed.field.length_at(tile) else {
            return straight;
        };
        let mut chain = [Vec2::ZERO; LOOKAHEAD_TILES];
        let mut links = 0;
        while links < LOOKAHEAD_TILES {
            let Some((next, nearer)) = self.step_down(world, tile, length) else {
                break;
            };
            (tile, length) = (next, nearer);
            chain[links] = world.tile_to_world(tile);
            links += 1;
        }
        if links == 0 {
            return straight;
        }
        let aim = chain[1..links]
            .iter()
            .rev()
            .find(|&&at| world.clear_line(from, at, Some(mover), &none))
            .copied()
            .unwrap_or(chain[0]);
        let to_aim = aim - from;
        if to_aim.length() >= 1.0 {
            to_aim.normalized()
        } else {
            straight
        }
    }
}

#[cfg(test)]
mod tests;
