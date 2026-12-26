//! Replaces `src/events/model/rect_buckets.gd`.

use crate::{Cell, OrderedMap, Rect};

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
        todo!()
    }

    /// **The indices, ascending, of the rects that may meet `area`**: every rect that does, a rect more where it
    /// shares a cell with the box and no more.
    pub fn near(&self, area: Rect) -> Vec<usize> {
        todo!()
    }
}
