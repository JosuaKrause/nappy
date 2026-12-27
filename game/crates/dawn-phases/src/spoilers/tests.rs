use super::{MOST_IN_A_PARK, grid_over, is_nearest_to, nearest_first, nearest_of};
use base::{Cell, CitySizes, EventKind, Rect, StreetLattice, Vec2};
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

fn rows() -> Vec<Rc<EventDef>> {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let catalogue = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    catalogue.of_kind(EventKind::Recurring, 1, 0)
}

#[test]
fn tiles_go_from_the_middle_outward_and_ties_by_row_and_then_by_column() {
    let tiles = [(2, 1), (1, 2), (1, 0), (0, 1), (1, 1), (4, 1)].map(|(x, y)| Cell::new(x, y));
    let order = nearest_first(&tiles, Cell::new(1, 1));
    let wanted = [(1, 1), (1, 0), (0, 1), (2, 1), (1, 2), (4, 1)].map(|(x, y)| Cell::new(x, y));
    assert_eq!(order, wanted);
}

#[test]
fn the_first_of_two_tiles_as_near_is_the_nearest() {
    let tiles = [Cell::new(2, 0), Cell::new(0, 0)];
    assert_eq!(nearest_of(&tiles, Cell::new(1, 0)), Some(tiles[0]));
    assert_eq!(nearest_of(&[], Cell::ZERO), None);
}

#[test]
fn a_tile_as_near_two_cells_is_both_cells_own() {
    let cells = [Vec2::new(0.0, 0.0), Vec2::new(10.0, 0.0)];
    let between = Vec2::new(5.0, 0.0);
    assert!(
        cells
            .iter()
            .all(|&cell| is_nearest_to(cell, between, &cells))
    );
    assert!(!is_nearest_to(cells[0], Vec2::new(6.0, 0.0), &cells));
}

#[test]
fn a_small_court_gets_one_thing_in_its_middle_and_the_widest_park_no_more_than_the_most() {
    let pool = rows();
    let court = Rect::at(Vec2::new(100.0, 200.0), Vec2::new(40.0, 40.0));
    assert_eq!(grid_over(court, &pool), [Vec2::new(120.0, 220.0)]);
    let wide = Rect::at(Vec2::ZERO, Vec2::new(9000.0, 9000.0));
    let points = grid_over(wide, &pool);
    assert_eq!(points.len() as i64, MOST_IN_A_PARK);
    assert_eq!(points[0], Vec2::new(1500.0, 1500.0));
    assert_eq!(points[1], Vec2::new(4500.0, 1500.0), "row by row");
}
