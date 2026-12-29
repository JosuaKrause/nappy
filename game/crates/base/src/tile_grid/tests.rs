//! Carries over `tests/test_tile_grid.gd`: the px of every column and row and the tile at a place, on the even grid
//! of 32 px and on one whose columns and rows are in repeating patterns of their own, where a tile is neither square
//! nor like its neighbor. What a shape covers of a grid is the shape's.

use super::*;

fn uneven() -> TileGrid {
    TileGrid::new(
        &TileAxis::new(&[40, 40, 44, 40, 44, 40, 40, 32]),
        &TileAxis::new(&[36, 36, 48, 48, 36, 36, 32]),
    )
}

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

#[test]
fn the_even_grid_is_a_plain_multiple_of_its_side() {
    let even = TileGrid::new(&TileAxis::new(&[32]), &TileAxis::new(&[32]));
    for tile in [(0, 0), (3, 5), (159, 159), (-2, -1)] {
        let tile = Cell::new(tile.0, tile.1);
        assert_eq!(even.start_of(tile), tile.to_vec2() * 32.0);
        assert_eq!(even.size_of(tile), at(32.0, 32.0));
        assert_eq!(even.middle_of(tile), (tile.to_vec2() + at(0.5, 0.5)) * 32.0);
    }
    assert_eq!(even.tile_at(at(95.9, 96.0)), Cell::new(2, 3));
    assert_eq!(even.tile_at(at(-0.1, -32.1)), Cell::new(-1, -2));
}

#[test]
fn a_tile_is_where_its_column_and_row_put_it() {
    let grid = uneven();
    let tile = Cell::new(2, 3);
    assert_eq!(
        (grid.start_of(tile), grid.size_of(tile)),
        (at(80.0, 120.0), at(44.0, 48.0))
    );
    assert_eq!(grid.middle_of(tile), at(102.0, 144.0));
    let next_period = Cell::new(8, 7);
    assert_eq!(grid.start_of(next_period), at(320.0, 272.0));
    assert_eq!(grid.size_of(next_period), at(40.0, 36.0));
}

#[test]
fn a_tile_holds_its_own_corner_middle_and_last_place() {
    let grid = uneven();
    for column in -9..18 {
        for row in -8..15 {
            let tile = Cell::new(column, row);
            let low = grid.start_of(tile);
            let high = low + grid.size_of(tile);
            assert_eq!(grid.tile_at(low), tile);
            assert_eq!(grid.tile_at(grid.middle_of(tile)), tile);
            assert_eq!(grid.tile_at(high - at(0.01, 0.01)), tile);
            assert_eq!(grid.tile_at(high), tile + Cell::ONE);
        }
    }
}

#[test]
fn a_rect_of_tiles_covers_the_ground_of_its_tiles() {
    let grid = uneven();
    assert_eq!(
        grid.rect_of(CellRect::new(1, 2, 3, 2)),
        Rect::new(40.0, 72.0, 124.0, 96.0)
    );
    let none = grid.rect_of(CellRect::new(5, 4, 0, 0));
    assert_eq!(none, Rect::new(208.0, 168.0, 0.0, 0.0));
    let even = TileGrid::even().rect_of(CellRect::new(2, 3, 4, 5));
    assert_eq!(even, Rect::new(64.0, 96.0, 128.0, 160.0));
}

#[test]
fn each_axis_is_asked_by_its_direction() {
    let grid = uneven();
    assert_eq!(grid.axis(false).start_of(3), grid.columns().start_of(3));
    assert_eq!(
        (grid.axis(false).start_of(3), grid.axis(true).start_of(3)),
        (124.0, 120.0)
    );
}

/// Columns start at 0, 40, 80, 124, 164, 208, 248, 288 and again at 320; rows at 0, 36, 72, 120, 168, 204, 240, 272.
#[test]
fn a_count_of_tiles_is_the_px_they_add_up_to() {
    let grid = uneven();
    let span = |x, y, along_y, count| grid.span_from(at(x, y), along_y, count);
    assert_eq!(
        (span(100.0, 0.0, false, 2), span(100.0, 0.0, false, 1)),
        (84.0, 44.0)
    );
    assert_eq!(
        (span(100.0, 0.0, false, -2), span(100.0, 0.0, false, -1)),
        (-80.0, -40.0)
    );
    assert_eq!(
        span(300.0, 0.0, false, 3),
        112.0,
        "over the seam of a period"
    );
    assert_eq!(
        (span(0.0, 150.0, true, 2), span(0.0, 150.0, true, -3)),
        (84.0, -120.0)
    );
    assert_eq!(
        (span(0.0, 150.0, true, 0), span(-10.0, -10.0, false, -1)),
        (0.0, -40.0)
    );
}

/// A park's cordon steps out of its park by the first tile beyond it: asked of the rect of columns 3 and 4 and rows 2
/// and 3, whose four tiles beyond are 44, 40, 36 and 36 px wide or high.
#[test]
fn the_first_tile_beyond_a_rect_is_the_one_outside_it_on_every_side() {
    let grid = uneven();
    let park = CellRect::new(3, 2, 2, 2);
    let beyond =
        [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN].map(|way| grid.size_beyond(park, way));
    assert_eq!(beyond, [44.0, 40.0, 36.0, 36.0]);
    for way in [Cell::UP, Cell::RIGHT, Cell::DOWN, Cell::LEFT] {
        assert_eq!(TileGrid::even().size_beyond(park, way), 32.0);
    }
}

#[test]
#[cfg(debug_assertions)]
#[should_panic(expected = "a tile is asked of no place")]
fn a_tile_is_not_asked_of_a_place_without_a_column() {
    TileGrid::even().tile_at(at(f64::INFINITY, 0.0));
}

#[test]
#[cfg(debug_assertions)]
#[should_panic(expected = "a tile is asked of no place")]
fn a_tile_is_not_asked_of_a_place_without_a_row_on_uneven_tiles_either() {
    uneven().tile_at(at(0.0, f64::NEG_INFINITY));
}

/// No tile whose middle lies within a reach is left out of the count of tiles it covers, on smaller and uneven tiles
/// too, where the reach over 32 would stop short.
#[test]
fn a_reach_covers_every_tile_within_it_whatever_their_size() {
    let small = TileGrid::new(&TileAxis::new(&[40, 28, 28, 28]), &TileAxis::new(&[48]));
    assert_eq!(small.least_tile(), 28.0);
    assert_eq!(
        (
            small.most_tiles_in(280.0),
            TileGrid::even().most_tiles_in(280.0)
        ),
        (10, 9)
    );
    for grid in [TileGrid::even(), small, uneven()] {
        for reach in [20.0, 100.0, 280.0] {
            for column in 0..8 {
                let middle = grid.middle_of(Cell::new(column, 0)).x();
                let beyond = grid.most_tiles_in(reach) as i32 + 1;
                for side in [column + beyond, column - beyond] {
                    let far = grid.middle_of(Cell::new(side, 0)).x();
                    assert!(
                        (far - middle).abs() > reach,
                        "{reach} px of column {column}"
                    );
                }
            }
        }
    }
}
