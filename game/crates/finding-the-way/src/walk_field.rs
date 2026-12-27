//! **How far a figure on foot walks to the places a sweep is begun from, from every tile at once**: the red arrow's
//! measure of "closest" for a task several places answer, and the walk a chaser follows to her round the buildings.
//!
//! **Built out from the goals, not out from her**, since they stand still and she does not: one sweep answers every tile
//! she can stand on. A sweep from several goals at once labels every tile with the goal its wave reached first. The walk
//! is 4-connected, a step costs one tile, over walkable tiles, with what blocks her today refused. **It is built a slice
//! at a time**, since one whole sweep of a city is a long frame.
//!
//! Replaces `src/world/walk_field.gd`.

use base::Cell;
use facts::{Mover, UNREACHED, WorldMap};
use ports::SweptWalks;

/// One sweep. Its buffers are kept from one sweep to the next, so a sweep begun again makes nothing.
#[derive(Clone, Debug, Default)]
pub(crate) struct WalkField {
    width: i64,
    distance: Vec<i32>,
    label: Vec<u32>,
    queue: Vec<u32>,
    head: usize,
    tail: usize,
    begun: bool,
    done: bool,
}

impl WalkField {
    /// Forgets the sweep, for the next to be laid out in its place.
    pub(crate) fn forget(&mut self) {
        self.width = 0;
        self.distance.clear();
        self.head = 0;
        self.tail = 0;
        self.begun = false;
        self.done = false;
    }

    pub(crate) fn has_begun(&self) -> bool {
        self.begun
    }

    pub(crate) fn is_done(&self) -> bool {
        self.done
    }

    /// Lays the sweep out on `ground` (every tile unreached, or blocked where she cannot walk) and seeds it: each tile
    /// of `seeds`, with the number of its goal in the order given, where it is open walkable ground on the map that no
    /// earlier seed took.
    pub(crate) fn begin(
        &mut self,
        world: &dyn WorldMap,
        ground: &[i32],
        seeds: impl Iterator<Item = (usize, Cell)>,
    ) {
        self.forget();
        self.begun = true;
        let size = world.size_in_tiles();
        self.width = i64::from(size.x);
        let cells = size.x as usize * size.y as usize;
        self.distance.extend_from_slice(ground);
        self.label.resize(cells, 0);
        self.queue.resize(cells, 0);
        let (tiles, walkable) = (world.walk_tiles(), world.walkable_lut());
        for (label, tile) in seeds {
            if !world.in_bounds(tile) {
                continue;
            }
            let index = tile.y as usize * size.x as usize + tile.x as usize;
            if self.distance[index] != UNREACHED || walkable[usize::from(tiles[index])] == 0 {
                continue;
            }
            self.distance[index] = 0;
            self.label[index] = label as u32;
            self.queue[self.tail] = index as u32;
            self.tail += 1;
        }
    }

    /// Sweeps up to `budget` more tiles and answers how many it took; done once nothing is left.
    pub(crate) fn sweep(&mut self, world: &dyn WorldMap, budget: u32) -> u32 {
        let (tiles, walkable) = (world.walk_tiles(), world.walkable_lut());
        let width = self.width as usize;
        let cells = self.distance.len();
        let mut swept = 0;
        while self.head < self.tail && swept < budget {
            let index = self.queue[self.head] as usize;
            self.head += 1;
            swept += 1;
            let distance = self.distance[index] + 1;
            let label = self.label[index];
            let x = index % width;
            // Left, right, up, down; a step off the left edge would land on the right end of the row above.
            for next in [
                (x > 0).then(|| index - 1),
                (x + 1 < width).then(|| index + 1),
                (index >= width).then(|| index - width),
                (index + width < cells).then_some(index + width),
            ]
            .into_iter()
            .flatten()
            {
                if self.distance[next] == UNREACHED && walkable[usize::from(tiles[next])] == 1 {
                    self.distance[next] = distance;
                    self.label[next] = label;
                    self.queue[self.tail] = next as u32;
                    self.tail += 1;
                }
            }
        }
        if self.head >= self.tail {
            self.done = true;
        }
        swept
    }

    fn index_of(&self, tile: Cell) -> Option<usize> {
        if tile.x < 0 || tile.y < 0 || i64::from(tile.x) >= self.width {
            return None;
        }
        let index = tile.y as usize * self.width as usize + tile.x as usize;
        (index < self.distance.len()).then_some(index)
    }

    /// `tile`'s own place when the sweep reached it, else its reached neighbor nearest a goal.
    fn best_index(&self, tile: Cell) -> Option<usize> {
        let reached = |index: &usize| self.distance[*index] >= 0;
        if let Some(own) = self.index_of(tile).filter(reached) {
            return Some(own);
        }
        let mut best: Option<usize> = None;
        for step in [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN] {
            if let Some(index) = self.index_of(tile + step).filter(reached)
                && best.is_none_or(|best| self.distance[index] < self.distance[best])
            {
                best = Some(index);
            }
        }
        best
    }

    /// How many tiles she walks from `tile` to the nearest goal, `None` where none can be walked to. A tile a body or a
    /// closure covers answers through the best of its four neighbors, one step on.
    pub(crate) fn length_at(&self, tile: Cell) -> Option<u32> {
        let index = self.best_index(tile)?;
        let step_on = u32::from(Some(index) != self.index_of(tile));
        Some(self.distance[index] as u32 + step_on)
    }

    /// The number, in the order the seeds were given, of the goal nearest `tile` on foot.
    pub(crate) fn label_at(&self, tile: Cell) -> Option<usize> {
        self.best_index(tile)
            .map(|index| self.label[index] as usize)
    }
}

/// **A sweep from several goals**, worked a little each step: whoever wants to keep reading one while the next is under
/// way holds two. A goal is as [`ports::goal_of`] makes it.
#[derive(Clone, Debug, Default)]
pub struct SweptWalk {
    goals: Vec<(u32, Vec<Cell>)>,
    /// The two versions of what blocks her that the sweep was asked for under, `None` before the first.
    versions: Option<(i64, i64)>,
    field: WalkField,
}

impl SweptWalk {
    /// Whether these are the goals the sweep was begun from, each standing where it stood then, whatever their order.
    fn is_of(&self, goals: &[(u32, Vec<Cell>)]) -> bool {
        self.goals.len() == goals.len()
            && goals.iter().all(|(number, tiles)| {
                self.goals
                    .iter()
                    .any(|(old, stood)| old == number && stood.first() == tiles.first())
            })
    }
}

impl SweptWalks for SweptWalk {
    fn sweep(&mut self, world: &dyn WorldMap, goals: &[(u32, Vec<Cell>)]) {
        let versions = Some((world.day_record_version(), world.obstruction_version()));
        if self.versions == versions && self.is_of(goals) {
            return;
        }
        self.versions = versions;
        self.goals.clear();
        self.goals.extend_from_slice(goals);
        self.field.forget();
    }

    /// The first call only lays the sweep out and seeds it, and answers all of `cells` as used, so that it never
    /// shares a step with a slice of the sweep.
    fn advance(&mut self, world: &dyn WorldMap, cells: u32) -> u32 {
        if !self.field.has_begun() {
            let ground = world.ground_for(Mover::on_foot(0.0));
            let seeds = self
                .goals
                .iter()
                .enumerate()
                .flat_map(|(label, (_, tiles))| {
                    tiles.iter().skip(1).map(move |&tile| (label, tile))
                });
            self.field.begin(world, &ground, seeds);
            return cells;
        }
        self.field.sweep(world, cells)
    }

    fn is_done(&self) -> bool {
        self.field.is_done()
    }

    fn length_at(&self, tile: Cell) -> Option<u32> {
        self.field.length_at(tile)
    }

    fn nearest_at(&self, tile: Cell) -> Option<u32> {
        self.field.label_at(tile).map(|label| self.goals[label].0)
    }
}

#[cfg(test)]
mod tests;
