//! The squares of tiles the ground is laid out in, one at a time.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/city/scenery_ground.gd`.

use crate::{Cell, Rect, TileGrid};

pub fn key_for(tile: Cell) -> Cell {
    todo!()
}

/// The ground region `key` covers on `grid`: the rectangle of its tiles.
pub fn bounds(key: Cell, grid: &TileGrid) -> Rect {
    todo!()
}

