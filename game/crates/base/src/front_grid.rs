//! Replaces `src/city/front_grid.gd`.

use crate::floats::floori;
use crate::tuning;

pub const TILE: f64 = tuning::TILE_SIZE as f64;

/// How many tiles wide a bay is, and how many tiles high a floor is.
pub const BAY_TILES: i64 = 2;

pub const FLOOR_TILES: i64 = 2;

/// How many bays a shop is wide.
pub const SHOP_BAYS: i64 = 2;

/// **How a building's front is divided**: a **bay** is one window's width of it and a **floor** is one level of
/// wall, each a whole number of lot tiles. `Building` asks this how wide a bay and how high a floor is, which
/// floor a row of tiles is in and how many whole ones a front holds, so nothing on a front takes a tile for a
/// bay or a row for a floor.
///
/// **What is a tile stays one, and is not asked here**: the wall and its plinth, which fill the lot's own
/// tiles; the sidewalk before it, and so the cell a poster hangs on, which is the tile she tears it from
/// (`Building::sheet_places()`); and the roof, with whatever stands on it or over it.
///
/// **A front's places are measured from its foot**, the west end of the wall's ground line, x to the east and y
/// down the screen, so a point on the wall has a negative y. Bays are counted from the west and floors from the
/// ground, floor 0 the ground floor. A lot's tiles are counted the same way (`floor_of_tile()`).
///
/// **Only whole bays and whole floors count** (`bays_in()`, `floors_in()`): what is left of a front at its east
/// end, or of a wall under its head, is blank wall, as the plan of the city at people's scale asks
/// (docs/todo/2026-12-14-sandy-penguin/plan.md, 3.3: "Every odd width takes one half bay of blank wall"). So no
/// window, door or shop reaches past the wall it is in, and a front narrower than a bay is blank.
///
/// A value the city makes once and hands to every building it stands (`Building::_init()`); no building makes
/// one of its own, so a city has one.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FrontGrid {
    bay_tiles: i64,
    floor_tiles: i64,
}

impl FrontGrid {
    /// A grid whose bay is `bay_tiles` tiles wide and whose floor is `floor_tiles` tiles high.
    ///
    /// Where a caller has none of its own: `bay_tiles` is `BAY_TILES`, `floor_tiles` is `FLOOR_TILES`.
    pub fn new(bay_tiles: i64, floor_tiles: i64) -> Self {
        Self {
            bay_tiles: bay_tiles.max(1),
            floor_tiles: floor_tiles.max(1),
        }
    }

    /// How wide a bay is, in pixels.
    pub fn bay_width(&self) -> f64 {
        self.bay_tiles as f64 * TILE
    }

    /// How high a floor is, in pixels.
    pub fn floor_height(&self) -> f64 {
        self.floor_tiles as f64 * TILE
    }

    /// How many bays a shop is wide.
    pub fn shop_bays(&self) -> i64 {
        SHOP_BAYS
    }

    /// How wide `bays` bays are, in pixels.
    pub fn width_of(&self, bays: i64) -> f64 {
        bays as f64 * self.bay_width()
    }

    /// How many bays a lot `tiles` tiles wide has: the whole ones, none on a lot narrower than a bay.
    pub fn bays_in(&self, tiles: i64) -> i64 {
        floori(tiles as f64 / self.bay_tiles as f64)
    }

    /// How many floors a wall `rows` tiles high has: the whole ones, none under a wall lower than a floor.
    pub fn floors_in(&self, rows: i64) -> i64 {
        self.floor_of_tile(rows)
    }

    /// How many tiles `bays` bays span.
    pub fn tiles_of_bays(&self, bays: i64) -> i64 {
        bays * self.bay_tiles
    }

    /// How many tiles `floors` floors stand on each other.
    pub fn tiles_of_floors(&self, floors: i64) -> i64 {
        floors * self.floor_tiles
    }

    /// The floor that tile row `row` of the wall, from the ground, is in.
    pub fn floor_of_tile(&self, row: i64) -> i64 {
        floori(row as f64 / self.floor_tiles as f64)
    }
}

#[cfg(test)]
mod tests;
