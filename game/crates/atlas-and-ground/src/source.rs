//! Which ground a tile is painted with: the day's ground inside the city, what the city stops at outside it, and the
//! route's yellow on a curb the day's walk runs along.
//!
//! Which floor a cell has, whether it is cracked and which curb runs on it is `city-dressing`'s
//! ([`ports::Dressing::ground_of`]); this is what the city adds to it.
//!
//! Replaces `City.scenery_ground_source()`, `City._paint_outside_the_map()`, `City._border_source()` and
//! `City._leaves_by_the_spine()` of `src/city/city.gd`, and `GroundLayers.atlas_coords_for()`.

use crate::GroundAsk;
use base::hash::hash_text;
use base::{Cell, whole};
use rows::city_edge_sizes::{DARK_FROM_PX, MOUNTAIN_HIGH_PX};
use rows::ground_tiles as tiles;

/// The variants of a grass tile.
const GRASS_VARIANTS: i64 = 8;

/// The ground `tile` is painted with, `-1` where nothing is.
pub(crate) fn source_of(asked: &GroundAsk<'_>, tile: Cell) -> i64 {
    let map = asked.city.map;
    if map.has_stretch() && !map.in_stretch(tile) {
        return -1;
    }
    // A recipe that shows a window of its city has an alley's floor all round it.
    let window = map
        .scene()
        .filter(|scene| scene.has_exterior && map.shows_a_part())
        .map(|scene| scene.window);
    if window.is_some_and(|window| !window.has_cell(tile)) {
        return tiles::ALLEY;
    }
    let size = map.size_in_tiles();
    if tile.x < 0 || tile.y < 0 || tile.x >= size.x || tile.y >= size.y {
        return outside_the_map(asked, tile);
    }
    let source = ground_of(asked, tile);
    if tiles::ROUTE_KERB_SOURCES.contains(&source)
        && asked
            .route
            .is_some_and(|route| route.marks_the_curb_at(tile))
    {
        return tiles::route_twin_of(source);
    }
    source
}

/// The day's ground of a tile of the map.
fn ground_of(asked: &GroundAsk<'_>, tile: Cell) -> i64 {
    let day = u32::try_from(asked.city.today.day()).unwrap_or(0);
    asked.dressing.ground_of(asked.city, tile, day)
}

/// Which border ground belongs at a cell past the map. The north and south bands own the corners outright, the east
/// and west bands are what is left in between; the main road alone goes on, over the bridge and into the tunnel.
fn outside_the_map(asked: &GroundAsk<'_>, tile: Cell) -> i64 {
    let map = asked.city.map;
    let size = map.size_in_tiles();
    let north = -i64::from(tile.y);
    let south = i64::from(tile.y) - (i64::from(size.y) - 1);
    let west = -i64::from(tile.x);
    let east = i64::from(tile.x) - (i64::from(size.x) - 1);
    let rows = map.grid().rows();
    if leaves_by_the_spine(asked, tile.x) {
        let on_to_the_bridge = south > 0;
        // The rows that lie under the portal's opening, whose depth is the picture's and not a count of the city's
        // rows.
        let into_the_tunnel = north > 0 && rows.start_of(i64::from(tile.y) + 1) > -DARK_FROM_PX;
        if on_to_the_bridge || into_the_tunnel {
            let inside = Cell::new(tile.x, tile.y.min(size.y - 1).max(0));
            return ground_of(asked, inside);
        }
    }
    if north > 0 {
        return if rows.start_of(i64::from(tile.y)) >= -MOUNTAIN_HIGH_PX {
            tiles::MOUNTAIN_FOOT
        } else {
            tiles::MOUNTAIN
        };
    }
    if south > 0 {
        return if south == 1 {
            tiles::BULKHEAD
        } else {
            tiles::WATER
        };
    }
    let out = west.max(east);
    if out == 1 {
        return if west > east {
            tiles::FENCE
        } else {
            tiles::FENCE_EAST
        };
    }
    if out <= 3 {
        tiles::GRASS
    } else {
        tiles::FOREST
    }
}

/// Whether this column is the carriageway of the spine, which is the one thing that crosses the border rather than
/// stopping at it.
fn leaves_by_the_spine(asked: &GroundAsk<'_>, x: i32) -> bool {
    let up = asked.city.map.lattice().up();
    up.is_road(i64::from(x) - up.start_of(asked.city.map.main_road_corridor()))
}

/// Which variant of its picture a tile of `source` shows: one of eight for grass and forest, by the city's seed and
/// the tile, and the only one for every other.
pub(crate) fn variant_of(source: i64, city_seed: i64, tile: Cell) -> u32 {
    if source != tiles::GRASS && source != tiles::FOREST {
        return 0;
    }
    let text = format!("grass:{city_seed}:{}:{}", tile.x, tile.y);
    whole::posmod(hash_text(&text), GRASS_VARIANTS) as u32
}

#[cfg(test)]
mod tests;
