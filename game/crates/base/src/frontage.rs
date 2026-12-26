//! How far a door and an alley's mouth reach over the sidewalk before them, from the lattice alone.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/city/building.gd`, `src/routes/seal_planner.gd`.

use crate::front_grid::TILE;
use crate::{StreetLattice, Vec2, tuning};

/// **How far a touch at a door reaches from the door's point** (`CityFronts::way_in_behind()`): the whole tile
/// of sidewalk in front of the door, its bottom corners included, for day 8's burnt building and the last
/// night's station. *(sandy-egret: "or better to the door but the acceptance radius centered at the door should
/// have a large enough radius for half the sidewalk to be covered".)* The sidewalk is two tiles
/// (`StreetLattice::sidewalk()`), so its near half is the one frontage-lane tile below the door. **Every front
/// faces down the screen**, so that is a tile of a street running across, as deep as that street's sidewalk
/// makes it: the door's point is `door_over_frontage()` above its middle, so its far corners are half a tile
/// across and half its depth more down, √(16² + 48²) ≈ 50.6px where it is 32px deep. Straight in front of the
/// door that reaches 2.6px past the line between the frontage lane and the kerb lane and no further, so the
/// kerb lane's far side and the street never count. A way in on a column line rather than a column's middle (a
/// storefront pair, a portico on an even-width front) covers the frontage lane a tile either side of the line,
/// less those two tiles' outer far corners.
pub fn door_reach(lattice: &StreetLattice) -> f64 {
    let down = door_over_frontage(lattice) + lattice.across().frontage_tile_px() * 0.5;
    Vec2::new(TILE * 0.5, down).length()
}

/// How far a door's point stands over the middle of the frontage-lane tile below it: that tile's upper half,
/// and how far up the door its point is (`WAY_IN_HEIGHT`). Worked out from the building's own number and the
/// street's, so a door's point cannot move out of `door_reach()`, and the same on every front, since neither is
/// a size of its bays or floors.
pub fn door_over_frontage(lattice: &StreetLattice) -> f64 {
    lattice.across().frontage_tile_px() * 0.5 + WAY_IN_HEIGHT
}

/// The widest body the mouth of an alley running up the screen where `vertical`, and across it where not,
/// takes: half the alley's width, `tuning::ALLEY_WIDTH_TILES` tiles of a block (32px on the game's). A seal's
/// mouth row is never wider (`_widest_that_fits_a_mouth()`) and the region wall's mouth body is cut to exactly
/// this (`RegionPlanner::_alley_mouth_wall_body`).
pub fn alley_mouth_body_reach(lattice: &StreetLattice, vertical: bool) -> f64 {
    let tile = lattice.sizes().tile();
    let side = if vertical { tile.x } else { tile.y };
    (tuning::ALLEY_WIDTH_TILES * i64::from(side)) as f64 / 2.0
}

/// How far up a door its point is.
pub(crate) const WAY_IN_HEIGHT: f64 = TILE * 0.5;
