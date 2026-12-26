//! The cars on drawn streets and beside the old game's.

pub mod a_crosswalk;
mod driving;
mod old_game;

use base::{Cell, CellRect, CitySizes, StreetLattice, TileType};
use facts::{CityDraft, CityMap};

/// Sidewalks and roads round blocks of buildings, with no home, no calm ground and no main road.
pub fn bare_streets() -> CityMap {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let at = lattice.offsets_at(tile);
        let is_road = at.x >= 0 && lattice.up().is_road(i64::from(at.x))
            || at.y >= 0 && lattice.across().is_road(i64::from(at.y));
        if is_road {
            draft.set_tile(tile, TileType::Road);
        } else if at.x >= 0 || at.y >= 0 {
            draft.set_tile(tile, TileType::Sidewalk);
        }
    }
    draft.finish()
}
