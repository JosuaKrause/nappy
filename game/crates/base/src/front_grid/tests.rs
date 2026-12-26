//! Carries over `tests/test_front_grid.gd`: how a front is divided into bays and floors, on grids of which some have
//! a bay and a floor of different sizes, so that no answer holds only because they are alike.

use super::*;

#[test]
fn a_bay_and_a_floor_are_as_many_tiles_as_the_grid_says() {
    let grid = FrontGrid::new(2, 2);
    assert_eq!(
        (grid.bay_width(), grid.floor_height()),
        (2.0 * TILE, 2.0 * TILE)
    );
    assert_eq!((grid.width_of(3), grid.tiles_of_bays(3)), (6.0 * TILE, 6));
    assert_eq!(FrontGrid::new(1, 2).tiles_of_floors(3), 6);
    assert_eq!(FrontGrid::new(2, 1).tiles_of_floors(3), 3);
    let lanky = FrontGrid::new(3, 2);
    assert_eq!(
        (lanky.bay_width(), lanky.floor_height()),
        (3.0 * TILE, 2.0 * TILE)
    );
}

/// What is left over at the end of a front is no bay, and under its head no floor.
#[test]
fn a_front_has_only_its_whole_bays_and_floors() {
    let grid = FrontGrid::new(2, 2);
    assert_eq!((grid.bays_in(8), grid.floors_in(6)), (4, 3));
    assert_eq!((grid.bays_in(7), grid.floors_in(5)), (3, 2));
    assert_eq!((grid.bays_in(1), grid.floors_in(1)), (0, 0));
    let wide = FrontGrid::new(3, 1);
    assert_eq!((wide.bays_in(10), wide.floors_in(5)), (3, 5));
}

#[test]
fn a_row_is_in_the_floor_that_holds_it() {
    let grid = FrontGrid::new(2, 3);
    let floors = [0, 2, 3].map(|row| grid.floor_of_tile(row));
    assert_eq!(floors, [0, 0, 1]);
}
