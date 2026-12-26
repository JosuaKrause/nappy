//! Replaces `src/city/city_sizes.gd`.

use crate::StreetSection;
use crate::words::whole_in;
use crate::{Cell, OrderedMap, tuning};

/// The fewest and the most tiles a block may be, each way: under ten a court has no building round it at four
/// rows, and over fourteen the walk to a park outlasts a day.
pub const BLOCK_TILES: Cell = Cell::new(10, 14);

/// The least and the most px a tile inside a block may be, each way.
pub const TILE_PX: Cell = Cell::new(28, 48);

/// The least and the most px a sidewalk may be: under the first its two tiles are too narrow to step over
/// (`StreetSection::StreetSection::refusal_of()`), and over the second she gets past a parked van, which has to shut the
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
        Self {
            block: block_tiles,
            tile: tile_px,
            up: *streets_up,
            across: *streets_across,
            house_rows,
            archways,
            roof_reach,
            unread: String::new(),
        }
    }

    /// The sizes the game is played on, as `Tuning` has them.
    pub fn of_the_game() -> Self {
        let street = |sidewalk_px, road_px, road_tiles| {
            StreetSizes::new(sidewalk_px, road_px, tuning::SIDEWALK_WIDTH, road_tiles)
        };
        Self::new(
            Cell::new(
                tuning::BLOCK_TILES_WIDE as i32,
                tuning::BLOCK_TILES_DEEP as i32,
            ),
            Cell::ONE * tuning::TILE_SIZE as i32,
            &street(
                tuning::SIDEWALK_PX_UP,
                tuning::ROAD_PX_UP,
                tuning::ROAD_TILES_UP,
            ),
            &street(
                tuning::SIDEWALK_PX_ACROSS,
                tuning::ROAD_PX_ACROSS,
                tuning::ROAD_TILES_ACROSS,
            ),
            tuning::MIN_BUILDING_ROWS,
            tuning::COURTYARD_ARCHWAYS,
            tuning::ROOF_REACH_PX,
        )
    }

    /// **The game's sizes with every setting of `asked` in place of its own**: `asked` maps a name of
    /// `SETTINGS` to the words it was given. A value that cannot be read changes nothing and refuses the sizes,
    /// naming the setting.
    pub fn read(asked: &OrderedMap<String, String>) -> Self {
        let mut sizes = Self::of_the_game();
        for (setting, form) in SETTINGS {
            let Some(said) = asked.get(&(*setting).to_owned()) else {
                continue;
            };
            let between = if setting.starts_with("streets") {
                ","
            } else {
                "x"
            };
            let numbers: Option<Vec<i64>> = said.split(between).map(whole_in).collect();
            let numbers = numbers.unwrap_or_default();
            let pair = |numbers: &[i64]| Cell::new(numbers[0] as i32, numbers[1] as i32);
            match (*setting, numbers.len()) {
                ("block", 2) => sizes.block = pair(&numbers),
                ("tile", 2) => sizes.tile = pair(&numbers),
                ("streets-up", 2) => sizes.up = sizes.up.widened(numbers[0], numbers[1]),
                ("streets-across", 2) => {
                    sizes.across = sizes.across.widened(numbers[0], numbers[1])
                }
                ("house-rows", 1) => sizes.house_rows = numbers[0],
                ("archways", 1) => sizes.archways = numbers[0],
                ("roof-reach", 1) => sizes.roof_reach = numbers[0],
                _ => {
                    sizes.unread = format!("{setting} '{said}' is not {form}");
                    break;
                }
            }
        }
        sizes
    }

    /// A block's size in tiles: `x` its width across the screen, `y` its depth up it.
    pub fn block(&self) -> Cell {
        self.block
    }

    /// A tile's size in px inside a block: `x` its width, `y` its height.
    pub fn tile(&self) -> Cell {
        self.tile
    }

    /// The streets running up the screen where `runs_up`, and across it where not.
    pub fn streets(&self, runs_up: bool) -> StreetSizes {
        if runs_up { self.up } else { self.across }
    }

    /// The fewest rows deep a building is, every one a row of wall and the rest roof.
    pub fn house_rows(&self) -> i64 {
        self.house_rows
    }

    /// How many archways a courtyard is cut with, each onto a street of its own.
    pub fn archways(&self) -> i64 {
        self.archways
    }

    /// How many px a roof is drawn over the sidewalk behind its building.
    pub fn roof_reach(&self) -> i64 {
        self.roof_reach
    }

    /// The sizes in one line, in the words the flags take (`DevFlags`), for the readout and the run log.
    pub fn words(&self) -> String {
        format!(
            "block {}x{}  tile {}x{}  streets-up {}  streets-across {}  house-rows {}  archways {}  roof-reach {}",
            self.block.x,
            self.block.y,
            self.tile.x,
            self.tile.y,
            self.up.words(),
            self.across.words(),
            self.house_rows,
            self.archways,
            self.roof_reach
        )
    }

    /// **Why no city is laid out on these sizes**, in one line, or `""` where one is.
    pub fn refusal(&self) -> String {
        if !self.unread.is_empty() {
            return self.unread.clone();
        }
        let within =
            |value: i64, ends: Cell| value >= i64::from(ends.x) && value <= i64::from(ends.y);
        let (block, tile, rows) = (self.block, self.tile, self.house_rows);
        for (block_side, tile_side) in [(block.x, tile.x), (block.y, tile.y)] {
            if !within(i64::from(block_side), BLOCK_TILES) {
                return format!(
                    "a block of {}x{} tiles: each way it is {} to {}",
                    block.x, block.y, BLOCK_TILES.x, BLOCK_TILES.y
                );
            }
            if !within(i64::from(tile_side), TILE_PX) || tile_side % 2 != 0 {
                return format!(
                    "a tile of {}x{} px: each way it is an even number, {} to {}",
                    tile.x, tile.y, TILE_PX.x, TILE_PX.y
                );
            }
        }
        for (street, which) in [
            (&self.up, "streets running up"),
            (&self.across, "streets running across"),
        ] {
            if !within(street.sidewalk_px(), SIDEWALK_PX) {
                return format!(
                    "{which}: a sidewalk is {} to {} px, not {}",
                    SIDEWALK_PX.x,
                    SIDEWALK_PX.y,
                    street.sidewalk_px()
                );
            }
            if !within(street.road_px(), ROAD_PX) {
                return format!(
                    "{which}: a road is {} to {} px, not {}",
                    ROAD_PX.x,
                    ROAD_PX.y,
                    street.road_px()
                );
            }
            let refusal = street.refusal();
            if !refusal.is_empty() {
                return format!("{which}: {refusal}");
            }
        }
        if !within(rows, HOUSE_ROWS) || rows % 2 != 0 {
            return format!(
                "buildings of {rows} rows: the least is an even number, {} to {}",
                HOUSE_ROWS.x, HOUSE_ROWS.y
            );
        }
        if !within(self.archways, ARCHWAYS) {
            return format!(
                "{} archways to a courtyard: it has {} or {}",
                self.archways, ARCHWAYS.x, ARCHWAYS.y
            );
        }
        if !within(self.roof_reach, ROOF_REACH_PX) {
            return format!(
                "a roof {} px over the sidewalk behind it: it is {} to {}",
                self.roof_reach, ROOF_REACH_PX.x, ROOF_REACH_PX.y
            );
        }
        let least = 2 * rows + tuning::ALLEY_WIDTH_TILES;
        if i64::from(block.y) < least {
            return format!(
                "a block {} tiles deep holds no two buildings of {rows} rows with an alley between them, {least} tiles do",
                block.y
            );
        }
        String::new()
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
        Self {
            sidewalk_px: sidewalk_wide,
            road_px: road_wide,
            sidewalk_tiles: sidewalk_across,
            road_tiles: road_across,
        }
    }

    /// One sidewalk's width, in px.
    pub fn sidewalk_px(&self) -> i64 {
        self.sidewalk_px
    }

    /// The road's width, in px.
    pub fn road_px(&self) -> i64 {
        self.road_px
    }

    /// One sidewalk's width, in tiles.
    pub fn sidewalk_tiles(&self) -> i64 {
        self.sidewalk_tiles
    }

    /// The road's width, in tiles.
    pub fn road_tiles(&self) -> i64 {
        self.road_tiles
    }

    /// Why a street cannot be this wide, or `""` where it can.
    pub fn refusal(&self) -> String {
        let of_the_sidewalk = StreetSection::refusal_of(self.sidewalk_px, self.sidewalk_tiles);
        if of_the_sidewalk.is_empty() {
            StreetSection::refusal_of(self.road_px, self.road_tiles)
        } else {
            of_the_sidewalk
        }
    }

    /// Its widths as `--streets-up` and `--streets-across` take them.
    pub fn words(&self) -> String {
        format!("{},{}", self.sidewalk_px, self.road_px)
    }

    /// The same street with other widths, its road in as many tiles as before where they still fit and else in the fewest
    /// that do.
    fn widened(&self, sidewalk_px: i64, road_px: i64) -> Self {
        let fits = |tiles: &i64| StreetSection::refusal_of(road_px, *tiles).is_empty();
        let mut road_tiles = i64::from(ROAD_TILES.x)..=i64::from(ROAD_TILES.y);
        let road_tiles = if fits(&self.road_tiles) {
            self.road_tiles
        } else {
            road_tiles.find(fits).unwrap_or(self.road_tiles)
        };
        Self::new(sidewalk_px, road_px, self.sidewalk_tiles, road_tiles)
    }
}

#[cfg(test)]
mod tests;
