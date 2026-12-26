//! Replaces `src/city/city_sizes.gd`.

use crate::{Cell, OrderedMap};

/// The fewest and the most tiles a block may be, each way: under ten a court has no building round it at four
/// rows, and over fourteen the walk to a park outlasts a day.
pub const BLOCK_TILES: Cell = Cell::new(10, 14);

/// The least and the most px a tile inside a block may be, each way.
pub const TILE_PX: Cell = Cell::new(28, 48);

/// The least and the most px a sidewalk may be: under the first its two tiles are too narrow to step over
/// (`StreetSection::refusal_of()`), and over the second she gets past a parked van, which has to shut the
/// sidewalk it stands on (`EventDef::validate()`; `tests/probes/city_sizes_rows.gd` prints which rows bind).
pub const SIDEWALK_PX: Cell = Cell::new(64, 96);

/// The least and the most px a road may be: two lanes a car wide each, and as wide as four tiles are taken.
pub const ROAD_PX: Cell = Cell::new(64, 208);

/// The tiles a road may have across, fewest and most: the count is worked out from its width
/// (`_road_tiles_for()`).
pub const ROAD_TILES: Cell = Cell::new(2, 4);

/// The least rows of a building that may be asked for, fewest and most, an even number of them: a floor is two
/// rows.
pub const HOUSE_ROWS: Cell = Cell::new(2, 6);

pub const ARCHWAYS: Cell = Cell::new(1, 2);

/// The least and the most px a roof may be drawn over the sidewalk behind its building: none, and a whole cell
/// of a front (`Building::reach_over_the_sidewalk()`).
pub const ROOF_REACH_PX: Cell = Cell::new(0, 32);

/// **The names of the settings**, which are the flags' own without their dashes (`--block`) and the page's
/// query parameters (`?block=`), each with how its value is written.
pub const SETTINGS: &[(&str, &str)] = &[
    (
        "block",
        "two whole numbers of tiles, wide and deep, as 10x13",
    ),
    ("tile", "two whole numbers of px, wide and high, as 32x32"),
    (
        "streets-up",
        "two whole numbers of px, a sidewalk and the road, as 80,128",
    ),
    (
        "streets-across",
        "two whole numbers of px, a sidewalk and the road, as 72,96",
    ),
    ("house-rows", "a whole number, as 4"),
    ("archways", "a whole number, as 2"),
    ("roof-reach", "a whole number of px, as 16"),
];

/// **The sizes a city is laid out by**: a block's width and depth, a tile's width and height inside a block,
/// how wide the sidewalks and the road of a street of each direction are, what a building needs, and how far
/// its roof is drawn over the sidewalk behind it. One object, made once from the run's settings and handed to
/// the lattice (`StreetLattice`), which every reader of the city's layout is handed in turn and which hands it
/// on (`StreetLattice::sizes()`). Nobody reads a size from anywhere else, so a run played on other sizes is the
/// same code with another object.
///
/// `of_the_game()` answers the sizes the game is played on, `Tuning`'s, and this file is their one reader
/// (`tools/check_lattice_readers.py`). `read()` answers them with the run's settings in place of its own.
///
/// **It never changes, and it holds any numbers it is given**: `refusal()` says in one line why a city cannot
/// be laid out on them, and is asked before one is (`RunConfig::settings_refusal()`).
///
/// Numbers only: no map, no street's arithmetic (`StreetSection`) and nothing that stands on the ground.
#[derive(Clone, Debug)]
pub struct CitySizes {
    block: Cell,
    tile: Cell,
    up: StreetSizes,
    across: StreetSizes,
    house_rows: i64,
    archways: i64,
    roof_reach: i64,
    /// What a setting said that no size could be read from (`read()`), which refuses the sizes, or `""`. Starts
    /// as `""`.
    unread: String,
}

impl CitySizes {
    /// A block in tiles and a tile inside it in px, each its width and its depth; the streets running up the
    /// screen and the ones running across it; the fewest rows deep a building is, the archways a courtyard is
    /// cut with, and how many px a roof is drawn over the sidewalk behind its building.
    pub fn new(
        block_tiles: Cell,
        tile_px: Cell,
        streets_up: &StreetSizes,
        streets_across: &StreetSizes,
        house_rows: i64,
        archways: i64,
        roof_reach: i64,
    ) -> Self {
        todo!()
    }

    /// The sizes the game is played on, as `Tuning` has them.
    pub fn of_the_game() -> Self {
        todo!()
    }

    /// **The game's sizes with every setting of `asked` in place of its own**: `asked` maps a name of
    /// `SETTINGS` to the words it was given. A value that cannot be read changes nothing and refuses the sizes,
    /// naming the setting.
    pub fn read(asked: &OrderedMap<String, String>) -> Self {
        todo!()
    }

    /// A block's size in tiles: `x` its width across the screen, `y` its depth up it.
    pub fn block(&self) -> Cell {
        todo!()
    }

    /// A tile's size in px inside a block: `x` its width, `y` its height.
    pub fn tile(&self) -> Cell {
        todo!()
    }

    /// The streets running up the screen where `runs_up`, and across it where not.
    pub fn streets(&self, runs_up: bool) -> StreetSizes {
        todo!()
    }

    /// The fewest rows deep a building is, every one a row of wall and the rest roof.
    pub fn house_rows(&self) -> i64 {
        todo!()
    }

    /// How many archways a courtyard is cut with, each onto a street of its own.
    pub fn archways(&self) -> i64 {
        todo!()
    }

    /// How many px a roof is drawn over the sidewalk behind its building.
    pub fn roof_reach(&self) -> i64 {
        todo!()
    }

    /// The sizes in one line, in the words the flags take (`DevFlags`), for the readout and the run log.
    pub fn words(&self) -> String {
        todo!()
    }

    /// **Why no city is laid out on these sizes**, in one line, or `""` where one is.
    pub fn refusal(&self) -> String {
        todo!()
    }
}

/// **How wide the streets of one direction are**: one sidewalk and the road, each in px and in the tiles that
/// share the px out (`StreetSection`).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct StreetSizes {
    sidewalk_px: i64,
    road_px: i64,
    sidewalk_tiles: i64,
    road_tiles: i64,
}

impl StreetSizes {
    pub fn new(sidewalk_wide: i64, road_wide: i64, sidewalk_across: i64, road_across: i64) -> Self {
        todo!()
    }

    /// One sidewalk's width, in px.
    pub fn sidewalk_px(&self) -> i64 {
        todo!()
    }

    /// The road's width, in px.
    pub fn road_px(&self) -> i64 {
        todo!()
    }

    /// One sidewalk's width, in tiles.
    pub fn sidewalk_tiles(&self) -> i64 {
        todo!()
    }

    /// The road's width, in tiles.
    pub fn road_tiles(&self) -> i64 {
        todo!()
    }

    /// Why a street cannot be this wide, or `""` where it can.
    pub fn refusal(&self) -> String {
        todo!()
    }

    /// Its widths as `--streets-up` and `--streets-across` take them.
    pub fn words(&self) -> String {
        todo!()
    }
}
