//! The rects of building a block's holes leave, and how shallow one may be.

use base::{BlockPurpose, Cell, CellRect};
use facts::CityMap;

/// How many tiles a side a court inside one block has.
pub(crate) const COURTYARD_SIZE_TILES: i64 = 4;

/// Every piece with `hole` cut out of it.
pub(crate) fn subtract(pieces: &[CellRect], hole: CellRect) -> Vec<CellRect> {
    pieces
        .iter()
        .flat_map(|piece| what_is_left(*piece, hole))
        .collect()
}

/// `outer` without `hole`, in up to four pieces and in this order: what lies above the hole, what lies below, and then the
/// ends of its own rows to the west and the east.
fn what_is_left(outer: CellRect, hole: CellRect) -> Vec<CellRect> {
    if !outer.intersects(hole) {
        return vec![outer];
    }
    let cut = outer.intersection(hole);
    let (from, end) = (outer.position, outer.end());
    let (cut_from, cut_end) = (cut.position, cut.end());
    [
        CellRect::new(from.x, from.y, outer.size.x, cut_from.y - from.y),
        CellRect::new(from.x, cut_end.y, outer.size.x, end.y - cut_end.y),
        CellRect::new(from.x, cut_from.y, cut_from.x - from.x, cut.size.y),
        CellRect::new(cut_end.x, cut_from.y, end.x - cut_end.x, cut.size.y),
    ]
    .into_iter()
    .filter(|piece| piece.has_area())
    .collect()
}

/// `pieces` with every one shallower than `least` rows joined to the one beside it: the same tiles, cut otherwise. A
/// building of fewer rows is a wall with no roof or a roof with no wall.
///
/// None is dropped, which would leave solid tiles with no building over them. One that cannot be joined stays, and the city
/// is given up for it.
pub(crate) fn without_shallow_pieces(pieces: &[CellRect], least: i64) -> Vec<CellRect> {
    let mut pieces = pieces.to_vec();
    // After each join the pieces are looked through from the first again.
    while (0..pieces.len())
        .filter(|index| i64::from(pieces[*index].size.y) < least)
        .collect::<Vec<_>>()
        .into_iter()
        .any(|index| join(&mut pieces, index, least))
    {}
    pieces
}

/// Joins the piece at `index` to one above or below it, and says whether it did.
///
/// A piece of the same columns is joined whole. Where there is none, a deep enough piece that shares one of its sides and is
/// wider gives it the strip over its columns.
fn join(pieces: &mut Vec<CellRect>, index: usize, least: i64) -> bool {
    let shallow = pieces[index];
    let (west, east) = (shallow.position.x, shallow.end().x);
    let touches = |other: CellRect| {
        other.end().y == shallow.position.y || other.position.y == shallow.end().y
    };
    let has_the_same_columns = |other: CellRect| other.position.x == west && other.end().x == east;
    let first = |fits: &dyn Fn(CellRect) -> bool| {
        (0..pieces.len()).find(|at| *at != index && touches(pieces[*at]) && fits(pieces[*at]))
    };

    if let Some(at) = first(&has_the_same_columns) {
        pieces[at] = pieces[at].merge(shallow);
        pieces.remove(index);
        return true;
    }
    let is_wider_on_one_side = |other: CellRect| {
        (other.position.x == west && other.end().x > east)
            || (other.end().x == east && other.position.x < west)
    };
    let gives_a_strip =
        |other: CellRect| is_wider_on_one_side(other) && i64::from(other.size.y) >= least;
    let Some(at) = first(&gives_a_strip) else {
        return false;
    };
    let other = pieces[at];
    let strip = CellRect::new(west, other.position.y, shallow.size.x, other.size.y);
    let rest = if other.position.x == west {
        east
    } else {
        other.position.x
    };
    let wide = other.size.x - shallow.size.x;
    pieces[at] = CellRect::new(rest, other.position.y, wide, other.size.y);
    pieces[index] = shallow.merge(strip);
    true
}

/// The rows of building a court of `size` rows leaves on each side of itself in a lot `rows` deep: what the lot leaves, and
/// never more than `least`.
pub(crate) fn rows_beside_a_court(least: i64, rows: i64, size: i64) -> i64 {
    least.min((rows - size) / 2)
}

/// The fewest rows a building of `block`'s lot may have: the city's number, but for a lot of one block with a court in it,
/// where it is what the block leaves beside the court.
pub(crate) fn least_rows_in(map: &CityMap, block: Cell) -> i64 {
    let least = map.least_building_rows();
    let holds_a_court = map.starting_purpose(block) == BlockPurpose::Courtyard
        && map.lot_blocks(block).size == Cell::ONE;
    if holds_a_court {
        let rows = map.lot_rect(block).size.y;
        rows_beside_a_court(least, rows.into(), COURTYARD_SIZE_TILES)
    } else {
        least
    }
}

/// The same for the building on the tiles `lot` of a finished city: the block's where it stands inside one, and the city's
/// number where it spans streets or blocks.
pub(crate) fn least_rows_of(map: &CityMap, lot: CellRect) -> i64 {
    let block = map.lattice().block_of(lot.position);
    if map.lattice().block_rect(block).encloses(lot) {
        least_rows_in(map, block)
    } else {
        map.least_building_rows()
    }
}

#[cfg(test)]
mod tests;
