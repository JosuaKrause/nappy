//! Which piece of the ground a tile is laid with: its kind, the curb of its own street, the floor of its playground and
//! the cracks of the later days. Replaces `source_for()` of `src/city/ground_tiles.gd`.

use base::hash::hash_text;
use base::tuning::degradation_for;
use base::{Cell, Random, StreetKind, StreetSection, TileType};
use facts::CityNow;
use rows::ground_tiles as tiles;

type Cracks = [[i64; 2]; 3];

const ROAD_CRACKS: Cracks = [
    [
        tiles::ROAD_CRACKED_HAIRLINE_A,
        tiles::ROAD_CRACKED_HAIRLINE_B,
    ],
    [tiles::ROAD_CRACKED_CRACKED_A, tiles::ROAD_CRACKED_CRACKED_B],
    [tiles::ROAD_CRACKED_BROKEN_A, tiles::ROAD_CRACKED_BROKEN_B],
];
const SIDEWALK_CRACKS: Cracks = [
    [
        tiles::SIDEWALK_CRACKED_HAIRLINE_A,
        tiles::SIDEWALK_CRACKED_HAIRLINE_B,
    ],
    [
        tiles::SIDEWALK_CRACKED_CRACKED_A,
        tiles::SIDEWALK_CRACKED_CRACKED_B,
    ],
    [
        tiles::SIDEWALK_CRACKED_BROKEN_A,
        tiles::SIDEWALK_CRACKED_BROKEN_B,
    ],
];
const ALLEY_CRACKS: Cracks = [
    [
        tiles::ALLEY_CRACKED_HAIRLINE_A,
        tiles::ALLEY_CRACKED_HAIRLINE_B,
    ],
    [
        tiles::ALLEY_CRACKED_CRACKED_A,
        tiles::ALLEY_CRACKED_CRACKED_B,
    ],
    [tiles::ALLEY_CRACKED_BROKEN_A, tiles::ALLEY_CRACKED_BROKEN_B],
];
const SIDEWALK_CRACK_FACTOR: f64 = 1.0;
const ALLEY_CRACK_FACTOR: f64 = 1.0;
const ROAD_CRACK_FACTOR: f64 = 0.6;

/// The number of the piece in [`rows::ground_tiles`], -1 where nothing of the ground shows.
pub fn ground_of(city: CityNow<'_>, tile: Cell, day: i64) -> i64 {
    let map = city.map;
    match city.tile_at(tile) {
        TileType::Building => -1,
        TileType::Sidewalk => cracked(
            city,
            tile,
            day,
            sidewalk_variant(city, tile),
            tiles::SIDEWALK,
            &SIDEWALK_CRACKS,
            SIDEWALK_CRACK_FACTOR,
        ),
        TileType::Road => {
            if may_crack(city, tile) {
                let road = tiles::ROAD;
                cracked(city, tile, day, road, road, &ROAD_CRACKS, ROAD_CRACK_FACTOR)
            } else {
                tiles::ROAD
            }
        }
        TileType::Crossing => tiles::ROAD,
        TileType::Park => tiles::GRASS,
        TileType::Playground => {
            let block = Cell::new(
                map.lattice().up().index_at(i64::from(tile.x)) as i32,
                map.lattice().across().index_at(i64::from(tile.y)) as i32,
            );
            tiles::play_floor_of(map.city_seed(), map.anchor_of(block))
        }
        TileType::Alley => {
            let alley = tiles::ALLEY;
            cracked(
                city,
                tile,
                day,
                alley,
                alley,
                &ALLEY_CRACKS,
                ALLEY_CRACK_FACTOR,
            )
        }
        TileType::Square => tiles::PLAZA,
        TileType::Home => tiles::STOOP,
        TileType::Forest => tiles::FOREST,
        TileType::QuietSquare => tiles::QUIET_SQUARE,
        TileType::Courtyard => tiles::COURTYARD,
        TileType::Spoiled => tiles::SPOILED,
    }
}

/// `source`, or a cracked piece of its kind: by the day's damage and the tile's own roll, or as a scene lists it.
fn cracked(
    city: CityNow<'_>,
    tile: Cell,
    day: i64,
    source: i64,
    plain: i64,
    levels: &Cracks,
    factor: f64,
) -> i64 {
    if source != plain {
        return source;
    }
    if let Some(stretch) = city.map.stretch() {
        return match stretch.cracks.get(&tile) {
            Some(crack) => levels[crack.x as usize][crack.y as usize],
            None => source,
        };
    }
    let scaled = degradation_for(day) * factor;
    if scaled <= 0.0 {
        return source;
    }
    let name = format!("crack:{}:{}:{}", city.map.city_seed(), tile.x, tile.y);
    let mut draws = Random::new(hash_text(&name));
    let severity = draws.randf();
    if severity > scaled {
        return source;
    }
    let pattern = usize::from(draws.randf() >= 0.5);
    let level = if severity > scaled * (2.0 / 3.0) {
        0
    } else if severity > scaled * (1.0 / 3.0) {
        1
    } else {
        2
    };
    levels[level][pattern]
}

fn sidewalk_variant(city: CityNow<'_>, tile: Cell) -> i64 {
    let lattice = city.map.lattice();
    let x = lattice.up().offset_at(i64::from(tile.x));
    let y = lattice.across().offset_at(i64::from(tile.y));
    let x_kind = city.map.street_kind_at(true, tile);
    let y_kind = city.map.street_kind_at(false, tile);
    if (x >= 0 && x_kind == StreetKind::Pedestrian) || (y >= 0 && y_kind == StreetKind::Pedestrian)
    {
        return tiles::PRECINCT;
    }
    if x >= 0 && y < 0 {
        let curbs = lattice.up().curb_lanes();
        let main = x_kind == StreetKind::Main;
        if x == curbs[0] {
            return if main {
                tiles::SIDEWALK_KERB_MAIN_E
            } else {
                tiles::SIDEWALK_KERB_E
            };
        }
        if x == curbs[1] {
            return if main {
                tiles::SIDEWALK_KERB_MAIN_W
            } else {
                tiles::SIDEWALK_KERB_W
            };
        }
    }
    if y >= 0 && x < 0 {
        let curbs = lattice.across().curb_lanes();
        let main = y_kind == StreetKind::Main;
        if y == curbs[0] {
            return if main {
                tiles::SIDEWALK_KERB_MAIN_S
            } else {
                tiles::SIDEWALK_KERB_S
            };
        }
        if y == curbs[1] {
            return if main {
                tiles::SIDEWALK_KERB_MAIN_N
            } else {
                tiles::SIDEWALK_KERB_N
            };
        }
    }
    tiles::SIDEWALK
}

/// Painted road keeps its paint: none of a main road, and not the middle of a street outside a junction.
fn may_crack(city: CityNow<'_>, tile: Cell) -> bool {
    let up = city.map.lattice().up();
    let across = city.map.lattice().across();
    let x = up.offset_at(i64::from(tile.x));
    let y = across.offset_at(i64::from(tile.y));
    if (x >= 0 && city.map.street_kind_at(true, tile) == StreetKind::Main)
        || (y >= 0 && city.map.street_kind_at(false, tile) == StreetKind::Main)
    {
        return false;
    }
    if x >= 0 && y >= 0 {
        return true;
    }
    !(x >= 0 && is_at_the_middle(up, x) || y >= 0 && is_at_the_middle(across, y))
}

fn is_at_the_middle(street: &StreetSection, offset: i64) -> bool {
    let middle = street.width_px() * 0.5;
    street.px_of(offset) <= middle && middle <= street.px_of(offset + 1)
}

#[cfg(test)]
mod tests;
