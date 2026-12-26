//! The bands of the lattice as cells: the grid a day's routes are drawn on.
//!
//! Replaces `src/routes/route_cells.gd`.

use crate::below::*;

/// The cells the route search walks on: the bands of the streets' lattice. Across a street a cell is a sidewalk,
/// the road or the other sidewalk, whole; across a block the cells are two tiles wide.
#[derive(Clone, Debug)]
pub struct RouteCells {
    columns: CellAxis,
    rows: CellAxis,
    count: Cell,
    grid: TileGrid,
}

impl RouteCells {
    /// The cells of a map of `map_size` tiles laid out on `lattice`: the whole lattice's size unless a map drawn
    /// smaller says its own.
    /// The old default of `map_size`: `lattice.map_tiles()`.
    pub fn new(lattice: &StreetLattice, map_size: Cell) -> Self {
        todo!()
    }

    /// How many cells the map has each way. The last column and row reach past the edge of a map that ends inside a
    /// band.
    pub fn count(&self) -> Cell {
        todo!()
    }

    /// The cell `tile` is in.
    pub fn cell_of(&self, tile: Cell) -> Cell {
        todo!()
    }

    /// The tiles of `cell`.
    pub fn rect_of(&self, cell: Cell) -> CellRect {
        todo!()
    }

    /// The middle of `cell` on the ground, in px.
    pub fn middle_of(&self, cell: Cell) -> Vec2 {
        todo!()
    }
}

/// The cells along one axis of the map: the bands of one direction's streets and of the blocks between them, the
/// same in every period.
#[derive(Clone, Debug, PartialEq)]
pub struct CellAxis {
    period: i64,
    cells: i64,
    starts: Vec<i32>,
    cell_at_offset: Vec<i32>,
}

impl CellAxis {
    pub fn new(street: &StreetSection) -> Self {
        todo!()
    }

    /// The first coordinate of cell `index`, which is the end of the cell before it.
    pub fn start_of(&self, index: i64) -> i64 {
        todo!()
    }
}
