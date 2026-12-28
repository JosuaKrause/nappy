//! **The cheapest way to every tile from one tile**, where a step onto a tile costs what the tile says. Replaces
//! `src/dev/weighted_field.gd`. The values are those of the map's walk field (`facts::UNREACHED`, `facts::BLOCKED`), so
//! its `distance_at()` reads it unchanged. A bucket queue: every step costs at least 1 and less than the ring.

use crate::planner::CellSet;
use base::Cell;
use facts::{BLOCKED, UNREACHED};

/// The grid a sweep goes over: `size` tiles, `walkable` true on ground, what a step onto each costs, and a `ring`
/// above the dearest step.
#[derive(Clone, Copy)]
pub struct Ground<'a> {
    pub size: Cell,
    pub walkable: &'a [bool],
    pub steps: &'a [i64],
    pub ring: usize,
}

impl Ground<'_> {
    /// The field from `from`, `extra` added to the steps it names. It ends once `until` is settled, so the walk back
    /// from there reads what a whole sweep reads.
    pub fn sweep(
        &self,
        from: Cell,
        blocked: &CellSet,
        extra: &[(Cell, i64)],
        until: Cell,
    ) -> Vec<i32> {
        let Ground {
            size,
            walkable,
            steps,
            ring,
        } = *self;
        let (width, height) = (size.x as usize, size.y as usize);
        let cells = width * height;
        let index_of = |tile: Cell| {
            let on_grid = tile.x >= 0 && tile.y >= 0 && tile.x < size.x && tile.y < size.y;
            on_grid.then(|| tile.y as usize * width + tile.x as usize)
        };
        let mut field = vec![UNREACHED; cells];
        for &tile in blocked.iter() {
            if let Some(index) = index_of(tile) {
                field[index] = BLOCKED;
            }
        }
        let Some(start) = index_of(from).filter(|&start| walkable[start]) else {
            return field;
        };
        let mut step = steps.to_vec();
        for &(tile, more) in extra {
            if let Some(index) = index_of(tile) {
                step[index] += more;
            }
        }
        let mut buckets: Vec<Vec<usize>> = vec![Vec::new(); ring];
        field[start] = 0;
        buckets[0].push(start);
        let mut pending = 1;
        let mut distance: i64 = 0;
        let target = index_of(until);
        while pending > 0 {
            let is_settled =
                |index: usize| field[index] >= 0 && i64::from(field[index]) <= distance;
            if target.is_some_and(is_settled) {
                break;
            }
            let bucket = std::mem::take(&mut buckets[distance as usize % ring]);
            pending -= bucket.len();
            for index in bucket {
                if i64::from(field[index]) != distance {
                    continue;
                }
                let x = index % width;
                let neighbors = [
                    (x > 0).then(|| index - 1),
                    (x < width - 1).then(|| index + 1),
                    (index >= width).then(|| index - width),
                    (index + width < cells).then(|| index + width),
                ];
                for to in neighbors.into_iter().flatten() {
                    if !walkable[to] || field[to] == BLOCKED {
                        continue;
                    }
                    let reach = distance + step[to];
                    if field[to] != UNREACHED && reach >= i64::from(field[to]) {
                        continue;
                    }
                    field[to] = i32::try_from(reach).expect("a city's walk fits 32 bits");
                    buckets[reach as usize % ring].push(to);
                    pending += 1;
                }
            }
            distance += 1;
        }
        field
    }
}

#[cfg(test)]
mod tests;
