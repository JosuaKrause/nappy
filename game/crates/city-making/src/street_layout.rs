//! The streets painted onto the city's tiles.
//!
//! Replaces `src/city/street_layout.gd`.

use base::{Cell, CellRect, StreetKind, StreetLattice, TileType};
use facts::CityDraft;

/// Paints the streets of `city`, whose main road and precincts are laid: every tile of a corridor by where it lies across it,
/// every tile between them as a building, and then the border's stubs sealed.
pub(crate) fn lay(city: &mut CityDraft) {
    lay_the_streets(city);
    seal_the_border(city);
}

/// Where a tile lies across a corridor, and what the corridor is there: none for a tile that is between two of them.
#[derive(Clone, Copy)]
struct Across {
    offset: i64,
    kind: StreetKind,
}

fn lay_the_streets(city: &mut CityDraft) {
    let lattice = city.laid().lattice().clone();
    let size = city.laid().size_in_tiles();
    let offsets_up: Vec<i64> = (0..size.x)
        .map(|x| lattice.up().offset_at(x.into()))
        .collect();
    for y in 0..size.y {
        let offset_across = lattice.across().offset_at(y.into());
        for x in 0..size.x {
            let tile = Cell::new(x, y);
            // Asked at each tile, since a precinct is only a stretch of its street.
            let in_street = |vertical: bool, offset: i64| {
                (offset >= 0).then(|| Across {
                    offset,
                    kind: city.laid().street_kind_at(vertical, tile),
                })
            };
            let up = in_street(true, offsets_up[x as usize]);
            let across = in_street(false, offset_across);
            city.set_tile(tile, tile_of(&lattice, up, across));
        }
    }
}

/// Sidewalk, road, sidewalk across a corridor, and a crossing where a road meets the other corridor's sidewalk.
///
/// - **A precinct has no carriageway, its crossings included**: a street that meets one ends at its paving and goes on
///   behind it. Which of the two corridors is the precinct makes no difference.
/// - **A main road's crossing is a crossing here as any other.** That it has a light and no bars is how it is drawn.
fn tile_of(lattice: &StreetLattice, up: Option<Across>, across: Option<Across>) -> TileType {
    let is_paved =
        |street: Option<Across>| street.is_some_and(|street| street.kind == StreetKind::Pedestrian);
    let has_a_road = !is_paved(up) && !is_paved(across);
    let up_is_road = has_a_road && up.is_some_and(|street| lattice.up().is_road(street.offset));
    let across_is_road =
        has_a_road && across.is_some_and(|street| lattice.across().is_road(street.offset));
    match (up, across) {
        (None, None) => TileType::Building,
        (Some(_), Some(_)) if up_is_road && across_is_road => TileType::Road,
        (Some(_), Some(_)) if up_is_road || across_is_road => TileType::Crossing,
        (Some(_), None) | (None, Some(_)) if up_is_road || across_is_road => TileType::Road,
        (Some(_), None) | (None, Some(_)) | (Some(_), Some(_)) => TileType::Sidewalk,
    }
}

/// Makes sidewalk of every crossing on the city's border, where the street it would cross to does not go on, but for those
/// of the main road at its two ends: a car does go on there, through the tunnel and over the bridge.
fn seal_the_border(city: &mut CityDraft) {
    let map = city.laid();
    let (up, main_road) = (map.lattice().up(), map.main_road_corridor());
    let spine = up.start_of(main_road)..up.end_of(main_road);
    let band = map.lattice().sidewalk() as i32;
    let size = map.size_in_tiles();
    let north_and_south = [
        CellRect::new(0, 0, size.x, band),
        CellRect::new(0, size.y - band, size.x, band),
    ];
    let west_and_east = [
        CellRect::new(0, 0, band, size.y),
        CellRect::new(size.x - band, 0, band, size.y),
    ];
    let ends = north_and_south
        .into_iter()
        .flat_map(CellRect::cells)
        .filter(|tile| !spine.contains(&tile.x.into()));
    let sides = west_and_east.into_iter().flat_map(CellRect::cells);
    let sealed: Vec<Cell> = ends
        .chain(sides)
        .filter(|tile| map.laid_tile(*tile) == TileType::Crossing)
        .collect();
    for tile in sealed {
        city.set_tile(tile, TileType::Sidewalk);
    }
}

#[cfg(test)]
mod tests;
