//! A book other modules' tests lay their units over.

use super::*;
use crate::tests::{city, lattice};
use facts::map::city_draft::CityDraft;

pub(crate) const ON: PlacementView = PlacementView::OnTheRoute;
pub(crate) const OFF: PlacementView = PlacementView::OffTheRoute;

/// A row of `streets` across the screen from the city's first corner, the first on the route and the others off it, and
/// `down`, whether one more goes down from there; then the boxes they meet at. Its places are numbered street by street,
/// three sections and then six sidewalks, and then the boxes.
pub(crate) fn book_of(streets: i32, down: bool) -> Book {
    let draft = city(80, &[]);
    let mut book = Book::default();
    for at in 0..streets {
        let street = Segment::new(&lattice(), Cell::new(at, 0), true);
        book.add_street(draft.so_far(), &street, if at == 0 { ON } else { OFF });
    }
    if down {
        let street = Segment::new(&lattice(), Cell::ZERO, false);
        book.add_street(draft.so_far(), &street, OFF);
    }
    for at in 0..=streets {
        let tiles = lattice().box_rect(Cell::new(at, 0));
        book.push(
            ground_at(&draft, tiles, tiles, OFF, LocationKind::Junction),
            None,
        );
    }
    book
}

/// A place of no street, a part of `whole`.
pub(crate) fn ground_at(
    draft: &CityDraft,
    tiles: CellRect,
    whole: CellRect,
    view: PlacementView,
    kind: LocationKind,
) -> Location {
    let center = draft.so_far().tile_rect_to_world(tiles).center();
    Location::new(None, 0, tiles, center, view, true, kind, whole)
}

/// A lot of `cells` open cells of 4 tiles in a row, each in the view told.
pub(crate) fn book_of_a_lot(views: &[PlacementView]) -> Book {
    let draft = city(80, &[]);
    let side = Cell::new(OPEN_CELL, OPEN_CELL);
    let whole = CellRect::at(
        Cell::new(8, 8),
        Cell::new(OPEN_CELL * views.len() as i32, OPEN_CELL),
    );
    let mut book = Book::default();
    for (at, view) in (0i32..).zip(views) {
        let tiles = CellRect::at(whole.position + Cell::new(at * OPEN_CELL, 0), side);
        book.push(
            ground_at(&draft, tiles, whole, *view, LocationKind::Open),
            None,
        );
    }
    book
}

/// Lays one more street, off the route, and then ground beyond the streets.
pub(crate) fn lay_beside(book: &mut Book, street: Segment, ground: &[Location]) {
    let draft = city(80, &[]);
    book.add_street(draft.so_far(), &street, OFF);
    for place in ground {
        book.push(place.clone(), None);
    }
}
