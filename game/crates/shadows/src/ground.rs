//! The one tile of shade every house casts to its south and west, from a light that stands to the north-east. Replaces the
//! geometry of `src/city/building_shadows.gd`.
//!
//! **All lots together are the only thing asked about, never one house.** A tile outside them is dark when the tile to its
//! north-east lies in one, and it is a triangle, its half up and to the left, when the tile to its north lies in one and the
//! one to its north-east does not. So two houses that share an edge shade as one, and an alley beside a house carries that
//! house's band down its length.

use base::{Cell, CellRect, OrderedSet, TileGrid};
use paint::{Shade, shade};

/// The tiles that lie in shade.
#[derive(Clone, Debug, Default, PartialEq)]
pub(crate) struct Tiles {
    pub(crate) full: Vec<Cell>,
    pub(crate) triangles: Vec<Cell>,
}

/// The shaded tiles round these lots, in the order the houses' own tiles give them. Every shaded tile has a house's tile
/// beside it, so going out from those finds each without a look at the ground that has none.
pub(crate) fn tiles_round(lots: &[CellRect]) -> Tiles {
    let mut built = OrderedSet::new();
    for tile in lots.iter().flat_map(|lot| lot.cells()) {
        built.insert(tile);
    }
    let mut full = OrderedSet::new();
    let mut triangles = OrderedSet::new();
    for tile in built.iter() {
        let south_west = *tile + Cell::new(-1, 1);
        if !built.has(&south_west) {
            full.insert(south_west);
        }
        let south = *tile + Cell::new(0, 1);
        if !built.has(&south) && !built.has(&(south + Cell::new(1, -1))) {
            triangles.insert(south);
        }
    }
    Tiles {
        full: full.iter().copied().collect(),
        triangles: triangles.iter().copied().collect(),
    }
}

/// The shaded tiles inside `area`. Only what lies in it or beside it is looked at.
pub(crate) fn tiles_in(lots: &[CellRect], area: CellRect) -> Tiles {
    let round = area.grow(1);
    let near: Vec<CellRect> = lots
        .iter()
        .filter(|lot| lot.intersects(round))
        .map(|lot| lot.intersection(round))
        .collect();
    let mut tiles = tiles_round(&near);
    tiles.full.retain(|tile| area.has_cell(*tile));
    tiles.triangles.retain(|tile| area.has_cell(*tile));
    tiles
}

impl Tiles {
    /// Them as outlines, the full ones first.
    pub(crate) fn shade(&self, grid: &TileGrid) -> Shade {
        let full = self.full.iter().map(|tile| shade::full_tile(*tile, grid));
        let triangles = self
            .triangles
            .iter()
            .map(|tile| shade::corner_of_tile(*tile, grid));
        Shade(full.chain(triangles).collect())
    }
}

#[cfg(test)]
mod tests;
