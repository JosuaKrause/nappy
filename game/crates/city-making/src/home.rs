//! Her home, in the middle of the city.

use crate::Pieces;
use crate::pieces::{least_rows_in, subtract};
use base::{Cell, CellRect, StreetLattice, TileType, tuning};
use facts::CityDraft;

/// The notch of her front door, in tiles.
const HOME_SIZE_TILES: Cell = Cell::new(2, 2);

/// The block she lives in, the middle one of an odd number each way. At the edge of the city half the ways out would be a
/// wall.
pub(crate) fn home_block() -> Cell {
    (tuning::CITY_BLOCKS - Cell::ONE) / 2
}

/// Cuts her front door into the middle of her block's south edge. How far it is from calm ground was decided by where calm
/// may lie, so nothing is looked for here.
///
/// The two pieces beside the doorstep are as deep as it is. Where a building needs more rows than that they are front yards:
/// solid ground with no building on it.
pub(crate) fn place(city: &mut CityDraft, pieces: &mut Pieces) {
    let block = home_block();
    let home = home_rect(block, city.laid().lattice());
    city.fill_rect(home, TileType::Home);
    city.lay_home(home);
    city.record_home_block(block);
    let least = least_rows_in(city.laid(), block);
    let mut kept = Vec::new();
    for piece in subtract(&pieces[&block], home) {
        let is_in_its_rows = piece.position.y >= home.position.y && piece.end().y <= home.end().y;
        let is_against_it = piece.end().x == home.position.x || piece.position.x == home.end().x;
        if is_in_its_rows && is_against_it && i64::from(piece.size.y) < least {
            city.add_front_yard(piece);
        } else {
            kept.push(piece);
        }
    }
    pieces.insert(block, kept);
}

fn home_rect(block: Cell, lattice: &StreetLattice) -> CellRect {
    let lot = lattice.block_rect(block);
    let size = HOME_SIZE_TILES;
    let west = lot.position.x + (lot.size.x - size.x) / 2;
    CellRect::at(Cell::new(west, lot.end().y - size.y), size)
}

#[cfg(test)]
mod tests;
