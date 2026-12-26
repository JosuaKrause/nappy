//! Carries over `tests/test_tile_axis.gd`: where each column or row of tiles starts and which holds a place, on a
//! pattern of sizes that repeats along the whole axis, both ways past the map's edges.
//!
//! The pattern 40, 40, 44, 40, 44, 40, 40, 32, 32 is nine tiles of 352 px: tile 2 starts at 80 and is 44 wide, tile
//! 9 starts at 352 as tile 0 does at 0.

use super::*;

fn street() -> TileAxis {
    TileAxis::new(&[40, 40, 44, 40, 44, 40, 40, 32, 32])
}

#[test]
fn even_tiles_are_the_squares_of_a_plain_sum() {
    let even = TileAxis::new(&[32]);
    for place in [0.0, 0.5, 31.99, 32.0, 63.0, 1000.25, -0.01, -32.0, -33.0] {
        assert_eq!(
            even.index_at(place),
            floats::floori(place / 32.0),
            "{place}"
        );
    }
    for index in [-3, 0, 1, 7, 160] {
        assert_eq!(even.start_of(index), (index * 32) as f64);
        assert_eq!(even.size_of(index), 32.0);
    }
}

#[test]
fn uneven_tiles_start_where_their_sizes_add_up() {
    let street = street();
    let starts = [
        0.0, 40.0, 80.0, 124.0, 164.0, 208.0, 248.0, 288.0, 320.0, 352.0,
    ];
    for (index, start) in starts.iter().enumerate() {
        assert_eq!(street.start_of(index as i64), *start, "tile {index}");
    }
    assert_eq!((street.size_of(2), street.size_of(7)), (44.0, 32.0));
}

#[test]
fn a_place_is_in_the_tile_that_holds_it() {
    let street = street();
    for (place, tile) in [
        (0.0, 0),
        (39.99, 0),
        (40.0, 1),
        (79.0, 1),
        (80.0, 2),
        (123.9, 2),
        (124.0, 3),
        (287.9, 6),
        (288.0, 7),
        (319.9, 7),
        (320.0, 8),
        (351.9, 8),
    ] {
        assert_eq!(street.index_at(place), tile, "{place}");
    }
}

#[test]
fn the_pattern_repeats_both_ways() {
    let street = street();
    for index in -20..=20 {
        assert_eq!(street.index_at(street.start_of(index)), index);
        assert_eq!(street.index_at(street.start_of(index + 1) - 0.01), index);
    }
    let starts = [9, -1, 18].map(|index| street.start_of(index));
    assert_eq!(starts, [352.0, -32.0, 704.0]);
}

/// A hair below the start of a period is in the last tile of the one before, and the lookup stays inside the period.
#[test]
fn a_place_at_an_edge_is_in_a_tile() {
    let mut sizes = vec![40, 40, 44, 40, 44, 40, 40];
    sizes.extend([32; 10]);
    for (axis, tiles) in [(street(), 9), (TileAxis::new(&sizes), 17)] {
        for below in [-1.0e-15, -1.0e-14, -0.0001] {
            assert_eq!(axis.index_at(below), -1, "{below}");
        }
        let end = axis.start_of(tiles);
        assert_eq!(axis.index_at(0.0), 0);
        assert_eq!(axis.index_at(end - 1.0e-9), tiles - 1);
        assert_eq!(
            (axis.index_at(end), axis.index_at(end + 1.0e-9)),
            (tiles, tiles)
        );
        for index in -2..2 * tiles + 2 {
            let start = axis.start_of(index);
            assert_eq!(axis.index_at(start), index, "tile {index}");
            assert_eq!(axis.index_at(start - 1.0e-12), index - 1, "tile {index}");
            assert_eq!(axis.index_at(start + 1.0e-9), index, "tile {index}");
        }
    }
}
