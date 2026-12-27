//! Rules of the units and which touch which.

use super::*;
use crate::places::tests_support::book_of_two_streets;
use crate::tests::lattice;
use ports::PlaceBook as _;

#[test]
fn a_street_is_one_unit_and_two_that_meet_one_box_touch() {
    let book = book_of_two_streets();
    let locations: Vec<_> = book
        .all()
        .into_iter()
        .map(|id| (id, book.place(id)))
        .collect();
    let units = Units::of(&lattice(), &locations, 4242);
    assert_eq!(units.len(), 3);
    let (first, second) = (UnitId(0), UnitId(1));
    assert_eq!(units.unit(first).locations.len(), 9);
    let tiles = units.unit(first).tiles;
    assert_eq!(
        units.unit(first).name,
        format!(
            "street:({}, {}, {}, {})",
            tiles.position.x, tiles.position.y, tiles.size.x, tiles.size.y
        )
    );
    // The two streets meet the one box, and each other through it, the one that draws first first.
    let mut touched: Vec<UnitId> = units.touching(first).collect();
    assert!(units.unit(touched[0]).draws_before(units.unit(touched[1])));
    touched.sort_by_key(|unit| unit.0);
    assert_eq!(touched, vec![second, UnitId(2)]);
    let here = units.unit(second).bounds.center();
    assert_eq!(units.undrawn_within(here, f64::INFINITY)[0], second);
    assert_eq!(units.undrawn_within(here, 0.0), vec![second]);
}
