//! The squares of tiles the ground is laid out in, one at a time.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/city/scenery_ground.gd`.

use crate::floats::floori;
use crate::{Cell, CellRect, Rect, TileGrid};

/// How many tiles a square of the ground has each way.
pub(crate) const CHUNK_TILES: i32 = 8;

pub fn key_for(tile: Cell) -> Cell {
    let along = |tile: i32| floori(f64::from(tile) / f64::from(CHUNK_TILES)) as i32;
    Cell::new(along(tile.x), along(tile.y))
}

/// The ground region `key` covers on `grid`: the rectangle of its tiles.
pub fn bounds(key: Cell, grid: &TileGrid) -> Rect {
    grid.rect_of(CellRect {
        position: key * CHUNK_TILES,
        size: Cell::new(CHUNK_TILES, CHUNK_TILES),
    })
}

#[cfg(test)]
mod tests;
