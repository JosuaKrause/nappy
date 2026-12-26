//! Maps drawn for the tests of the day's ground, the closed streets and the calm edges.

use crate::below::*;

/// The streets and blocks of the game's own sizes.
pub(crate) fn game_lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// A city of `lattice`'s size with every tile a building.
pub(crate) fn houses(lattice: &StreetLattice) -> CityDraft {
    CityDraft::new(lattice, lattice.ground_rule())
}

/// The whole lattice of sidewalks and roads round blocks of buildings, with no home and no calm ground.
pub(crate) fn streets(lattice: &StreetLattice) -> CityDraft {
    let mut draft = houses(lattice);
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let offsets = lattice.offsets_at(tile);
        if offsets.x < 0 && offsets.y < 0 {
            continue;
        }
        let road = (offsets.x >= 0 && lattice.up().is_road(i64::from(offsets.x)))
            || (offsets.y >= 0 && lattice.across().is_road(i64::from(offsets.y)));
        draft.set_tile(
            tile,
            if road {
                TileType::Road
            } else {
                TileType::Sidewalk
            },
        );
    }
    draft
}
