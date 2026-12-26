//! The rules of `pieces.rs`, carried over from `tests/test_ground_pieces.gd`: every source a tile can be given has a
//! row, its floor is a floor with a picture that lies on nothing else, and a route's tinted curb is paved as the curb it
//! tints.

use super::*;
use crate::fakes::Sheet;
use paint::Pictures;

/// Every number a tile can be given, the water excepted, which the harbor draws.
const EVERY_GROUND: [i64; 44] = [
    tiles::ROAD,
    tiles::SIDEWALK,
    tiles::SIDEWALK_KERB_N,
    tiles::SIDEWALK_KERB_S,
    tiles::SIDEWALK_KERB_E,
    tiles::SIDEWALK_KERB_W,
    tiles::GRASS,
    tiles::PLAY_POURED,
    tiles::PLAY_TILES,
    tiles::ALLEY,
    tiles::PLAZA,
    tiles::STOOP,
    tiles::FOREST,
    tiles::QUIET_SQUARE,
    tiles::COURTYARD,
    tiles::SPOILED,
    tiles::SIDEWALK_KERB_MAIN_N,
    tiles::SIDEWALK_KERB_MAIN_S,
    tiles::SIDEWALK_KERB_MAIN_E,
    tiles::SIDEWALK_KERB_MAIN_W,
    tiles::PRECINCT,
    tiles::BULKHEAD,
    tiles::FENCE,
    tiles::FENCE_EAST,
    tiles::MOUNTAIN,
    tiles::MOUNTAIN_FOOT,
    tiles::ROAD_CRACKED_HAIRLINE_A,
    tiles::ROAD_CRACKED_HAIRLINE_B,
    tiles::ROAD_CRACKED_CRACKED_A,
    tiles::ROAD_CRACKED_CRACKED_B,
    tiles::ROAD_CRACKED_BROKEN_A,
    tiles::ROAD_CRACKED_BROKEN_B,
    tiles::SIDEWALK_CRACKED_HAIRLINE_A,
    tiles::SIDEWALK_CRACKED_HAIRLINE_B,
    tiles::SIDEWALK_CRACKED_CRACKED_A,
    tiles::SIDEWALK_CRACKED_CRACKED_B,
    tiles::SIDEWALK_CRACKED_BROKEN_A,
    tiles::SIDEWALK_CRACKED_BROKEN_B,
    tiles::ALLEY_CRACKED_HAIRLINE_A,
    tiles::ALLEY_CRACKED_HAIRLINE_B,
    tiles::ALLEY_CRACKED_CRACKED_A,
    tiles::ALLEY_CRACKED_CRACKED_B,
    tiles::ALLEY_CRACKED_BROKEN_A,
    tiles::ALLEY_CRACKED_BROKEN_B,
];

/// Every number above and the tinted twins of the curbs.
fn every_ground() -> Vec<i64> {
    let twins = tiles::ROUTE_KERB_TWIN.iter().map(|&(_, twin)| twin);
    EVERY_GROUND.into_iter().chain(twins).collect()
}

#[test]
fn every_ground_has_a_row_and_a_floor_that_is_a_floor_of_its_own() {
    let sheet = Sheet::of_the_ground_pictures();
    for source in every_ground() {
        let row = row_of(source).unwrap_or_else(|| panic!("{source} has no row"));
        let under = row.floor;
        assert_eq!(
            row_of(under).map(|row| row.floor),
            Some(under),
            "{source} lies on {under}, which lies on something else"
        );
        assert!(
            sheet.of_the_ground(under, 0).is_some(),
            "{source} lies on {under}, which has no picture"
        );
    }
    assert_eq!(row_of(tiles::WATER), None);
}

#[test]
fn a_routes_tinted_curb_is_paved_as_the_curb_it_tints() {
    for &curb in tiles::ROUTE_KERB_SOURCES {
        let twin = tiles::route_twin_of(curb);
        assert!(every_ground().contains(&twin), "{twin}");
        assert_eq!(row_of(twin), row_of(curb), "{twin} and {curb}");
    }
}

/// What each ground is laid as and on which floor, as `src/city/ground_pieces.gd` has it: the fence's rail stands on the
/// west side of both its columns, the sea wall's line on its south side.
#[test]
fn every_ground_is_laid_as_its_kind_on_its_floor() {
    let floor = |of| (Kind::Floor, of);
    let mark = |of| (Kind::Mark, of);
    let fence = (Kind::OpenEdge(Cell::LEFT), tiles::GRASS);
    for source in every_ground() {
        let expected = match source {
            tiles::GRASS => mark(tiles::GRASS),
            tiles::FOREST => mark(tiles::FOREST),
            tiles::FENCE | tiles::FENCE_EAST => fence,
            tiles::BULKHEAD => (Kind::Edge(Cell::DOWN), tiles::PRECINCT),
            tiles::ROAD | tiles::ROAD_CRACKED_HAIRLINE_A..=tiles::ROAD_CRACKED_BROKEN_B => {
                floor(tiles::ROAD)
            }
            tiles::ALLEY | tiles::ALLEY_CRACKED_HAIRLINE_A..=tiles::ALLEY_CRACKED_BROKEN_B => {
                floor(tiles::ALLEY)
            }
            tiles::PRECINCT
            | tiles::PLAZA
            | tiles::QUIET_SQUARE
            | tiles::COURTYARD
            | tiles::PLAY_POURED
            | tiles::PLAY_TILES
            | tiles::SPOILED
            | tiles::MOUNTAIN
            | tiles::MOUNTAIN_FOOT => floor(source),
            _ => floor(tiles::SIDEWALK),
        };
        let row = row_of(source).expect("it has a row");
        assert_eq!((row.kind, row.floor), expected, "{source}");
    }
    for no_ground in [tiles::WATER, -1, 999] {
        assert_eq!(row_of(no_ground), None, "{no_ground}");
    }
}
