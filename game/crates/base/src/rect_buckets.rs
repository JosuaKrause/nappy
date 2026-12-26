//! Replaces `src/events/model/rect_buckets.gd`.

use crate::floats::floori;
use crate::{Cell, CellRect, OrderedMap, Rect, Vec2};
use std::collections::BTreeSet;

/// The side of a cell, in pixels: a few tiles' worth of street, so a rect overlaps a handful of cells and a
/// plan's box a handful too.
pub const CELL: f64 = 512.0;

/// **Which of a fixed list of rects a box can meet**, without asking each: the rects are kept by the square
/// cells of a grid they overlap, and a box is answered with the rects of the cells it overlaps (`near()`), a
/// few where the list is a city's route junctions or walked sidewalks and a box is the ground round one plan.
/// What it answers holds every rect that meets the box and some that do not, so a caller asks the exact
/// question of those alone and gets the answer it would get asking every rect. Model: no node.
#[derive(Clone, Debug)]
pub struct RectBuckets {
    /// Cell -> the indices of the rects overlapping it, in the order the list had them.
    cells: OrderedMap<Cell, Vec<usize>>,
}

impl RectBuckets {
    /// Made over `rects`, which it does not keep: `near()` answers by their place in the list.
    pub fn new(rects: &[Rect]) -> Self {
        let mut cells = OrderedMap::new();
        for (index, rect) in rects.iter().enumerate() {
            for cell in cells_under(*rect) {
                cells.get_or_insert_with(cell, Vec::new).push(index);
            }
        }
        Self { cells }
    }

    /// **The indices, ascending, of the rects that may meet `area`**: every rect that does, a rect more where it
    /// shares a cell with the box and no more.
    pub fn near(&self, area: Rect) -> Vec<usize> {
        let held = cells_under(area).filter_map(|cell| self.cells.get(&cell));
        let found: BTreeSet<usize> = held.flatten().copied().collect();
        found.into_iter().collect()
    }
}

fn cells_under(rect: Rect) -> impl Iterator<Item = Cell> {
    let cell_of = |at: Vec2| {
        let (x, y) = (floori(at.x() / CELL), floori(at.y() / CELL));
        Cell::new(x as i32, y as i32)
    };
    let from = cell_of(rect.position);
    CellRect::at(from, cell_of(rect.end()) + Cell::ONE - from).cells()
}

#[cfg(test)]
mod tests;
