//! The grid a day's routes are drawn on: a sidewalk, a road or the other sidewalk across a street, two tiles across a
//! block (the old `test_route_cells.gd`).

use super::*;
use base::{CitySizes, StreetSizes};

/// A lattice of square 32 px tiles: streets up the screen `road_up` road tiles between sidewalks of two, those across it
/// `road_across`, on blocks of `block` tiles.
fn square(block: i64, road_up: i64, road_across: i64) -> StreetLattice {
    let game = CitySizes::of_the_game();
    let street = |road: i64| StreetSizes::new(64, road * 32, 2, road);
    StreetLattice::new(
        &CitySizes::new(
            Cell::ONE * block as i32,
            Cell::ONE * 32,
            &street(road_up),
            &street(road_across),
            game.house_rows(),
            game.archways(),
            game.roof_reach(),
        ),
        None,
    )
}

fn game() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

fn widths(cells: &RouteCells, count: i32, down: bool) -> Vec<i32> {
    (0..count)
        .map(|index| {
            let cell = if down {
                Cell::new(0, index)
            } else {
                Cell::new(index, 0)
            };
            let size = cells.rect_of(cell).size;
            if down { size.y } else { size.x }
        })
        .collect()
}

#[test]
fn a_streets_bands_are_its_cells_and_a_block_is_cut_in_twos() {
    let lattice = square(8, 3, 2);
    let cells = RouteCells::new(&lattice, lattice.map_tiles());
    assert_eq!(widths(&cells, 8, false), [2, 3, 2, 2, 2, 2, 2, 2]);
    assert_eq!(widths(&cells, 3, true), [2, 2, 2]);
    let ten = square(10, 3, 2);
    let cells = RouteCells::new(&ten, ten.map_tiles());
    assert_eq!(widths(&cells, 10, false), [2, 3, 2, 2, 2, 2, 2, 2, 2, 3]);
}

/// A block with an odd side has one cell of three at its far end.
#[test]
fn an_odd_block_ends_in_a_cell_of_three() {
    let lattice = square(9, 2, 2);
    let cells = RouteCells::new(&lattice, lattice.map_tiles());
    assert_eq!(widths(&cells, 7, false), [2, 2, 2, 2, 2, 2, 3]);
}

#[test]
fn every_tile_is_in_the_one_cell_that_holds_it_and_no_cell_is_over_a_bands_edge() {
    let band = |street: &StreetSection, coordinate: i32| {
        let offset = street.offset_at(i64::from(coordinate));
        if offset < 0 {
            return 0;
        }
        if street.is_road(offset) {
            1
        } else if offset < street.road_start() {
            2
        } else {
            3
        }
    };
    for lattice in [game(), square(8, 3, 2), square(10, 3, 2), square(9, 1, 2)] {
        let size = lattice.map_tiles();
        let cells = RouteCells::new(&lattice, size);
        let mut held = 0;
        for y in 0..cells.count().y {
            for x in 0..cells.count().x {
                let cell = Cell::new(x, y);
                let rect = cells.rect_of(cell);
                for tile in rect.cells() {
                    assert_eq!(cells.cell_of(tile), cell, "{tile:?}");
                    assert_eq!(
                        band(lattice.up(), tile.x),
                        band(lattice.up(), rect.position.x)
                    );
                    assert_eq!(
                        band(lattice.across(), tile.y),
                        band(lattice.across(), rect.position.y)
                    );
                    held += 1;
                }
            }
        }
        assert_eq!(held, size.x * size.y);
    }
}

#[test]
fn a_junctions_box_is_three_cells_by_three() {
    for lattice in [game(), square(8, 3, 2)] {
        let cells = RouteCells::new(&lattice, lattice.map_tiles());
        for junction in [Cell::ZERO, Cell::new(3, 2)] {
            let box_rect = lattice.box_rect(junction);
            let first = cells.cell_of(box_rect.position);
            let last = cells.rect_of(first + Cell::new(2, 2));
            assert_eq!(cells.rect_of(first).position, box_rect.position);
            assert_eq!(last.end(), box_rect.end());
        }
    }
}

#[test]
fn a_tile_before_the_map_has_a_cell_and_periods_count_backwards() {
    let lattice = square(8, 3, 2);
    let cells = RouteCells::new(&lattice, lattice.map_tiles());
    assert_eq!(cells.cell_of(Cell::new(-1, -1)), Cell::new(-1, -1));
    assert_eq!(
        cells.rect_of(Cell::new(-1, -1)),
        CellRect::new(-2, -2, 2, 2)
    );
    assert_eq!(cells.cell_of(Cell::new(-15, 0)), Cell::new(-7, 0));
}

#[test]
fn the_middle_of_a_cell_is_the_middle_of_its_tiles() {
    let lattice = square(8, 3, 2);
    let cells = RouteCells::new(&lattice, lattice.map_tiles());
    assert_eq!(cells.middle_of(Cell::new(1, 0)), Vec2::new(112.0, 32.0));
}

/// A map drawn smaller than its lattice counts the cells up to its last tile.
#[test]
fn a_smaller_map_counts_its_own_cells() {
    let lattice = square(8, 3, 2);
    assert_eq!(
        RouteCells::new(&lattice, Cell::new(5, 1)).count(),
        Cell::new(2, 1)
    );
    assert_eq!(
        RouteCells::new(&lattice, Cell::new(8, 3)).count(),
        Cell::new(4, 2)
    );
}

/// Along one axis: a street's three bands, then its block, and the same again one period on and back.
#[test]
fn an_axis_tells_where_each_of_its_cells_begins() {
    let lattice = square(8, 3, 2);
    let axis = CellAxis::new(lattice.up());
    let starts: Vec<i64> = (0..8).map(|index| axis.start_of(index)).collect();
    assert_eq!(starts, [0, 2, 5, 7, 9, 11, 13, 15]);
    assert_eq!(axis.start_of(7 + 2), 15 + 5);
    assert_eq!(axis.start_of(-1), -2);
}
