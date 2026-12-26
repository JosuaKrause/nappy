//! Where calm ground may lie, asked of a footprint of blocks, so that one block, a zone and a courtyard obey one rule.

use crate::{Purposes, home::home_block};
use base::floats::ceili;
use base::{BlockPurpose, Cell, CellRect, StreetLattice, tuning};
use facts::{BlockPlan, CityMap};

/// The calm a whole block can be. A courtyard is none of them: it is cut into a residential block, and so is calm she has to
/// find.
pub const OPEN_CALM: [BlockPurpose; 3] = [
    BlockPurpose::Park,
    BlockPurpose::Forest,
    BlockPurpose::QuietSquare,
];

/// The least walk from her door to calm ground, in tiles, on streets whose period is
/// `HOME_TO_PARK_REFERENCE_PERIOD_TILES`: the calm has to be earned.
const MIN_HOME_TO_PARK_TILES: i64 = 30;

/// The mean of the two periods, a block and the street after it, that the least walk is stated on.
const HOME_TO_PARK_REFERENCE_PERIOD_TILES: i64 = 14;

/// The least walk from her door to calm ground on `lattice`, in tiles: as many periods whatever the streets and blocks are,
/// rounded up.
pub(crate) fn least_walk_to_calm(lattice: &StreetLattice) -> i64 {
    let periods = lattice.up().period() + lattice.across().period();
    let reference = 2 * HOME_TO_PARK_REFERENCE_PERIOD_TILES;
    (MIN_HOME_TO_PARK_TILES * periods + reference - 1) / reference
}

/// Whether `footprint` is so near the home that calm ground there undoes the walk out.
///
/// It is stated in blocks and follows from the least walk in tiles. It is a floor and no more, since a walk is no straight
/// line, so the finished city is asked for the walk itself.
pub(crate) fn is_too_near_the_home(footprint: CellRect, lattice: &StreetLattice) -> bool {
    let tiles = least_walk_to_calm(lattice);
    let clearance_of = |block: i64, period: i64| ceili((tiles + block) as f64 / period as f64);
    let across = clearance_of(lattice.up().block(), lattice.up().period());
    let down = clearance_of(lattice.across().block(), lattice.across().period());
    footprint.cells().any(|block| {
        let away = (block - home_block()).abs();
        i64::from(away.x) < across && i64::from(away.y) < down
    })
}

/// Whether calm ground may lie on `footprint`: never near the home; never in the outer ring of blocks, where half the ways to
/// it are a wall; and in neither column of blocks beside the main road, since a park where she hears it is not calm, and
/// so crossing it always leads somewhere worth the crossing.
pub(crate) fn calm_may_lie_here(footprint: CellRect, map: &CityMap) -> bool {
    if is_too_near_the_home(footprint, map.lattice()) {
        return false;
    }
    let inner = CellRect::at(Cell::ONE, tuning::CITY_BLOCKS - Cell::ONE * 2);
    if !inner.encloses(footprint) {
        return false;
    }
    // The main road runs between the column of its own number and the one before.
    let main_road = map.main_road_corridor();
    i64::from(footprint.position.x) > main_road || i64::from(footprint.end().x) < main_road
}

/// Whether calm ground of any kind lies in the ring of blocks round `footprint`, its corners included: two calm areas that
/// meet over a crossing are as much beside each other as two on one street.
pub(crate) fn has_a_calm_neighbor(purposes: &Purposes, footprint: CellRect) -> bool {
    footprint
        .grow(1)
        .cells()
        .filter(|block| !footprint.has_cell(*block))
        .any(|block| {
            purposes
                .get(&block)
                .is_some_and(|purpose| BlockPlan::is_calm(*purpose))
        })
}

#[cfg(test)]
mod tests;
