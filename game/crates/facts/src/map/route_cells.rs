//! The bands of the lattice as cells: the grid a day's routes are drawn on.
//!
//! Replaces `src/routes/route_cells.gd`.

use base::floats::floori;
use base::whole::posmod;

use crate::below::*;

/// How wide a cell is across a block, in tiles: an alley's width, so an alley that starts on a cell's edge is one
/// cell wide. A block with an odd side has one of three at its far end.
const ACROSS_A_BLOCK: i64 = tuning::ALLEY_WIDTH_TILES;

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
        let mut cells = Self {
            columns: CellAxis::new(lattice.up()),
            rows: CellAxis::new(lattice.across()),
            count: Cell::ZERO,
            grid: lattice.grid().clone(),
        };
        cells.count = cells.cell_of(map_size - Cell::ONE) + Cell::ONE;
        cells
    }

    /// How many cells the map has each way. The last column and row reach past the edge of a map that ends inside a
    /// band.
    pub fn count(&self) -> Cell {
        self.count
    }

    /// The cell `tile` is in.
    pub fn cell_of(&self, tile: Cell) -> Cell {
        Cell::new(self.columns.cell_at(tile.x), self.rows.cell_at(tile.y))
    }

    /// The tiles of `cell`.
    pub fn rect_of(&self, cell: Cell) -> CellRect {
        let from = Cell::new(
            self.columns.start_of(i64::from(cell.x)) as i32,
            self.rows.start_of(i64::from(cell.y)) as i32,
        );
        let past = Cell::new(
            self.columns.start_of(i64::from(cell.x) + 1) as i32,
            self.rows.start_of(i64::from(cell.y) + 1) as i32,
        );
        CellRect::at(from, past - from)
    }

    /// The middle of `cell` on the ground, in px.
    pub fn middle_of(&self, cell: Cell) -> Vec2 {
        self.grid.rect_of(self.rect_of(cell)).center()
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
        let block = street.block();
        let mut axis = Self {
            period: street.period(),
            cells: 0,
            starts: vec![0],
            cell_at_offset: Vec::new(),
        };
        axis.add_a_cell(street.road_start());
        axis.add_a_cell(street.road());
        axis.add_a_cell(street.width() - street.road_end());
        let cells_of_a_block = (block / ACROSS_A_BLOCK).max(1);
        for index in 0..cells_of_a_block {
            axis.add_a_cell(if index < cells_of_a_block - 1 {
                ACROSS_A_BLOCK
            } else {
                block - ACROSS_A_BLOCK * index
            });
        }
        axis.cells = axis.starts.len() as i64 - 1;
        axis
    }

    /// The next cell along the period, `tiles` wide.
    fn add_a_cell(&mut self, tiles: i64) {
        let index = self.starts.len() - 1;
        for _ in 0..tiles {
            self.cell_at_offset.push(index as i32);
        }
        let end = self.starts[index] + tiles as i32;
        self.starts.push(end);
    }

    /// The cell `coordinate` is in, floored like the periods it counts.
    fn cell_at(&self, coordinate: i32) -> i32 {
        let coordinate = i64::from(coordinate);
        let periods = floori(coordinate as f64 / self.period as f64);
        let in_period = self.cell_at_offset[posmod(coordinate, self.period) as usize];
        (periods * self.cells + i64::from(in_period)) as i32
    }

    /// The first coordinate of cell `index`, which is the end of the cell before it.
    pub fn start_of(&self, index: i64) -> i64 {
        let periods = floori(index as f64 / self.cells as f64);
        periods * self.period + i64::from(self.starts[posmod(index, self.cells) as usize])
    }
}

#[cfg(test)]
mod tests;
