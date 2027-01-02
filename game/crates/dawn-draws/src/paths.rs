//! The ground the day's plans shut and her paths over the rest: what is asked where nothing has to be flooded from
//! home. The reach ([`crate::reach`]) is this ground flooded.
//!
//! Replaces `shut_by()` and `paths_over()` of `src/events/model/day_reach.gd`.
//!
//! **What is shut**: today's closures, the ground of every plan that blocks the way and the soft seals' bands. A
//! region door's bodies shut nothing, since she walks through a door.

use base::{Cell, CellRect, OrderedSet, Vec2};
use facts::map::mover::Mover;
use facts::plan::placing::blocked_by;
use facts::{CityNow, EventPlan, WorldMap as _};
use ports::DayPaths;

/// The four steps a walk takes from a tile.
pub(crate) const STEPS: [Cell; 4] = [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN];

/// Those of `plans` that block the way.
pub(crate) fn blockers(plans: &[&EventPlan]) -> Vec<EventPlan> {
    plans
        .iter()
        .filter(|plan| plan.obstructs())
        .map(|plan| (*plan).clone())
        .collect()
}

/// The ground shut today, as a set that keeps the order it was shut in.
#[derive(Clone, Default)]
pub(crate) struct Paths {
    shut: OrderedSet<Cell>,
    /// The same by tile, for the map's own `size` tiles, since a walk looks at thousands of them.
    by_tile: Vec<bool>,
    size: Cell,
}

impl Paths {
    /// The ground `plans` shut on the city as it stands: today's closures, the ground of every plan that blocks the way
    /// and the soft seals' bands, in that order.
    pub(crate) fn of(city: CityNow<'_>, plans: &[&EventPlan]) -> Self {
        let mut shut = blocked_by(city, &blockers(plans));
        for tile in city.tiles_shut_to(Mover::SOFT_SEALS).iter() {
            shut.insert(*tile);
        }
        let size = city.map.size_in_tiles();
        let mut paths = Self {
            by_tile: vec![false; (size.x * size.y) as usize],
            shut: OrderedSet::new(),
            size,
        };
        for tile in shut.iter() {
            paths.shut_one(*tile);
        }
        paths
    }

    /// Where a tile of the map stands in the table.
    fn at(&self, tile: Cell) -> Option<usize> {
        let is_on_the_map =
            tile.x >= 0 && tile.y >= 0 && tile.x < self.size.x && tile.y < self.size.y;
        is_on_the_map.then(|| (tile.y * self.size.x + tile.x) as usize)
    }

    /// Shuts `tile` and says whether it was open.
    fn shut_one(&mut self, tile: Cell) -> bool {
        if let Some(at) = self.at(tile) {
            self.by_tile[at] = true;
        }
        self.shut.insert(tile)
    }

    pub(crate) fn shut(&self) -> &OrderedSet<Cell> {
        &self.shut
    }

    /// The same with `tiles` shut as well.
    pub(crate) fn with_shut(mut self, tiles: &[Cell]) -> Self {
        for &tile in tiles {
            self.shut_one(tile);
        }
        self
    }

    /// Shuts what `blockers` stand on as well and answers the tiles that were open before, in the order shut.
    pub(crate) fn close(&mut self, city: CityNow<'_>, blockers: &[EventPlan]) -> Vec<Cell> {
        let mut closed = Vec::new();
        for tile in blocked_by(city, blockers).iter() {
            if self.shut_one(*tile) {
                closed.push(*tile);
            }
        }
        closed
    }
}

impl DayPaths for Paths {
    fn is_shut(&self, tile: Cell) -> bool {
        self.at(tile)
            .map_or_else(|| self.shut.has(&tile), |at| self.by_tile[at])
    }

    fn with_more(&self, city: CityNow<'_>, more: &[&EventPlan]) -> Box<dyn DayPaths> {
        let mut paths = self.clone();
        paths.close(city, &blockers(more));
        Box::new(paths)
    }

    fn paths_over(
        &self,
        city: CityNow<'_>,
        from: &[Cell],
        center: Vec2,
        radius: f64,
    ) -> Vec<(Cell, f64)> {
        paths_over(city, self, from, center, radius, |_, _| true)
    }
}

/// The tiles a walk has looked at: a mark each for the part of the map its circle covers, and any beyond that in a
/// set. A walk over the widest circle looks at thousands of tiles, each from every side, and a day of roadblocks walks
/// well over a hundred times, so that a look is no search.
struct Looked {
    covered: CellRect,
    marks: Vec<bool>,
    beyond: OrderedSet<Cell>,
}

impl Looked {
    fn round(city: CityNow<'_>, center: Vec2, radius: f64) -> Self {
        let grid = city.map.grid();
        let corner = Vec2::new(radius, radius);
        let size = city.map.size_in_tiles();
        let first = grid.tile_at(center - corner).max(Cell::ZERO).min(size);
        let end = (grid.tile_at(center + corner).min(size) + Cell::new(1, 1))
            .max(first)
            .min(size);
        let covered = CellRect::at(first, end - first);
        Self {
            covered,
            marks: vec![false; (covered.size.x * covered.size.y) as usize],
            beyond: OrderedSet::new(),
        }
    }

    /// Looks at `tile` and says whether it was not looked at before.
    fn first_look(&mut self, tile: Cell) -> bool {
        if !self.covered.has_cell(tile) {
            return self.beyond.insert(tile);
        }
        let at = tile - self.covered.position;
        let mark = &mut self.marks[(at.y * self.covered.size.x + at.x) as usize];
        !std::mem::replace(mark, true)
    }
}

/// The ground her paths reach from `from` without leaving the circle, walked tile by tile over walkable ground that is
/// not shut, going on only from a tile inside the circle and only where it `joins` the next: each tile with its distance from `center`, in the order
/// reached.
pub(crate) fn paths_over(
    city: CityNow<'_>,
    ground: &Paths,
    from: &[Cell],
    center: Vec2,
    radius: f64,
    joins: impl Fn(Cell, Cell) -> bool,
) -> Vec<(Cell, f64)> {
    let mut looked = Looked::round(city, center, radius);
    let mut found = Vec::new();
    let near = |tile: Cell| {
        let distance = city.tile_to_world(tile).distance_to(center);
        (distance < radius).then_some((tile, distance))
    };
    // A seed is walked from even where the ground is shut: she may stand inside a body's disc. All of them come before
    // the walk, so that a shut one is not passed over for having been looked at.
    for tile in from {
        if looked.first_look(*tile) && city.is_walkable(*tile) {
            found.extend(near(*tile));
        }
    }
    let mut head = 0;
    while let Some((tile, _)) = found.get(head).copied() {
        head += 1;
        for step in STEPS {
            let next = tile + step;
            if joins(tile, next)
                && looked.first_look(next)
                && city.is_walkable(next)
                && !ground.is_shut(next)
            {
                found.extend(near(next));
            }
        }
    }
    found
}

#[cfg(test)]
mod tests;
