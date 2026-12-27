//! A book two other modules' tests lay their units over.

use super::*;
use crate::tests::{city, lattice, street};

/// Two streets and the junction box they meet at.
pub(crate) fn book_of_two_streets() -> Book {
    let draft = city(40, &[]);
    let down = Segment::new(&lattice(), Cell::new(0, 0), false);
    let mut book = Book::default();
    book.add_street(draft.so_far(), &street(), PlacementView::OnTheRoute);
    book.add_street(draft.so_far(), &down, PlacementView::OffTheRoute);
    let tiles = lattice().box_rect(Cell::new(0, 0));
    let junction = Location::new(
        None,
        0,
        tiles,
        draft.so_far().tile_rect_to_world(tiles).center(),
        PlacementView::OffTheRoute,
        true,
        LocationKind::Junction,
        tiles,
    );
    book.push(junction, None);
    book
}
