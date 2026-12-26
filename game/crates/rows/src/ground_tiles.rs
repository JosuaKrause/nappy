//! The ground's pictures by what lies there.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/city/ground_tiles.gd`.
//!
//! Which picture a tile of a day's map gets is not here, since it asks the map, and is `city-dressing`'s:
//! `source_for()`, `crack_at()`, the three tables of cracks, and the three factors a day's damage is multiplied by
//! (1.0 for a sidewalk and an alley, 0.6 for a road).

use base::hash::hash_text;
use base::{Cell, Random};

pub const ROAD: i64 = 0;

pub const SIDEWALK: i64 = 7;

pub const SIDEWALK_KERB_N: i64 = 8;

pub const SIDEWALK_KERB_S: i64 = 9;

pub const SIDEWALK_KERB_E: i64 = 10;

pub const SIDEWALK_KERB_W: i64 = 11;

pub const GRASS: i64 = 12;

/// The two soft floors a playground may have: rubber poured in one piece, and rubber tiles.
pub const PLAY_POURED: i64 = 13;

pub const PLAY_TILES: i64 = 36;

pub const ALLEY: i64 = 14;

pub const PLAZA: i64 = 15;

pub const STOOP: i64 = 16;

pub const FOREST: i64 = 17;

pub const QUIET_SQUARE: i64 = 18;

pub const COURTYARD: i64 = 19;

pub const SPOILED: i64 = 20;

pub const SIDEWALK_KERB_MAIN_N: i64 = 26;

pub const SIDEWALK_KERB_MAIN_S: i64 = 27;

pub const SIDEWALK_KERB_MAIN_E: i64 = 28;

pub const SIDEWALK_KERB_MAIN_W: i64 = 29;

pub const PRECINCT: i64 = 30;

/// The land the city stops at. These are the **only** sources no `game_enums::TileType` maps to, and that is
/// deliberate: they are painted outside `map.size_in_tiles()` by `City::_paint_outside_the_map` and nothing in
/// the game can stand on them, so giving them tile types would put entries nobody can reach into every `match`
/// that walks the enum — and into `Tile::is_walkable`, which is the one place a mistake would be silent and
/// expensive.
///
/// See `City::_paint_outside_the_map` for which side gets which.
///
/// No tile set source carries `WATER`: the ground draws a water cell on the south water's surfaces
/// (`SceneryWater`), never in its regions.
pub const WATER: i64 = 31;

/// The sea wall: its coping at the promenade's level and its face dropping a tile to the water, which begins on
/// the row south of it. Its picture comes round every 320 px.
pub const BULKHEAD: i64 = 32;

/// The fence round the city at the west, leaning out at its head, and the same turned over at the east.
pub const FENCE: i64 = 33;

pub const FENCE_EAST: i64 = 37;

/// The mountainside: its foot, with the low wall along the sidewalk, is one picture 384 px high; further up,
/// where only a view of the whole city reaches, what is above the wall on it repeats.
pub const MOUNTAIN: i64 = 34;

pub const MOUNTAIN_FOOT: i64 = 35;

/// Two patterns at each of three damage levels, for the three tile types a day can crack, in the place of the
/// *plain* road, sidewalk or alley alone: a curb, a crossing, the main road and the tiles at a road's line
/// never crack. Which of its six pictures a level shows is `GroundPaving`'s lot; the pattern is what a scene
/// recipe's list of cracks names.
pub const ROAD_CRACKED_HAIRLINE_A: i64 = 40;

pub const ROAD_CRACKED_HAIRLINE_B: i64 = 41;

pub const ROAD_CRACKED_CRACKED_A: i64 = 42;

pub const ROAD_CRACKED_CRACKED_B: i64 = 43;

pub const ROAD_CRACKED_BROKEN_A: i64 = 44;

pub const ROAD_CRACKED_BROKEN_B: i64 = 45;

pub const SIDEWALK_CRACKED_HAIRLINE_A: i64 = 46;

pub const SIDEWALK_CRACKED_HAIRLINE_B: i64 = 47;

pub const SIDEWALK_CRACKED_CRACKED_A: i64 = 48;

pub const SIDEWALK_CRACKED_CRACKED_B: i64 = 49;

pub const SIDEWALK_CRACKED_BROKEN_A: i64 = 50;

pub const SIDEWALK_CRACKED_BROKEN_B: i64 = 51;

pub const ALLEY_CRACKED_HAIRLINE_A: i64 = 52;

pub const ALLEY_CRACKED_HAIRLINE_B: i64 = 53;

pub const ALLEY_CRACKED_CRACKED_A: i64 = 54;

pub const ALLEY_CRACKED_CRACKED_B: i64 = 55;

pub const ALLEY_CRACKED_BROKEN_A: i64 = 56;

pub const ALLEY_CRACKED_BROKEN_B: i64 = 57;

/// The eight kerb sources a route may run along — ordinary and main-road, all four directions.
/// `City::tint_the_route()` walks this list rather than a range, and `GroundLayers. build_tile_set()` registers
/// this list's twins (`ROUTE_KERB_TWIN`), so the painter and the builder cannot come to disagree about which
/// sources the route tint applies to. A route never runs alongside the main road (`RouteTree`, "the main
/// road"), so in practice only the ordinary four ever qualify at corridor depth zero; the set is stated in full
/// anyway, because the rule is "a kerb source on an inside street" and not a list of which kerbs a route
/// happens to use today.
pub const ROUTE_KERB_SOURCES: &[i64] = &[
    SIDEWALK_KERB_N,
    SIDEWALK_KERB_S,
    SIDEWALK_KERB_E,
    SIDEWALK_KERB_W,
    SIDEWALK_KERB_MAIN_N,
    SIDEWALK_KERB_MAIN_S,
    SIDEWALK_KERB_MAIN_E,
    SIDEWALK_KERB_MAIN_W,
];

/// Each kerb source's tinted twin (M145's route cast — see `GroundLayers::build_tile_set()`, which composites
/// the twin's texture, and `City::tint_the_route()`, which paints it). The ids are the first free of everything
/// else `build_tile_set` assigns a source id: 58 is one past the last damage source, `ALLEY_CRACKED_BROKEN_B`
/// (57).
pub const ROUTE_KERB_TWIN: &[(i64, i64)] = &[
    (SIDEWALK_KERB_N, 58),
    (SIDEWALK_KERB_S, 59),
    (SIDEWALK_KERB_E, 60),
    (SIDEWALK_KERB_W, 61),
    (SIDEWALK_KERB_MAIN_N, 62),
    (SIDEWALK_KERB_MAIN_S, 63),
    (SIDEWALK_KERB_MAIN_E, 64),
    (SIDEWALK_KERB_MAIN_W, 65),
];

/// The tinted twin for a kerb source, or -1 if `source` is not one of `ROUTE_KERB_SOURCES`.
pub fn route_twin_of(source: i64) -> i64 {
    ROUTE_KERB_TWIN
        .iter()
        .find(|(kerb, _)| *kerb == source)
        .map_or(-1, |&(_, twin)| twin)
}

/// The two floors a playground has.
pub const PLAY_FLOORS: [i64; 2] = [PLAY_POURED, PLAY_TILES];

/// Which of them the playground in the lot anchored at block `lot` has in this city: one or the other, half and half.
pub fn play_floor_of(city_seed: i64, lot: Cell) -> i64 {
    // Drawn and not read off the hash's last bit, which is no more than the parity of the digits hashed.
    let text = format!("play_floor:{city_seed}:{}:{}", lot.x, lot.y);
    let [poured, tiles] = PLAY_FLOORS;
    match Random::new(hash_text(&text)).randi_range(0, 1) {
        0 => poured,
        _ => tiles,
    }
}

#[cfg(test)]
mod tests;
