//! Rules of the units and which touch which.

use super::*;
use crate::places::Book;
use crate::places::tests_support::{OFF, ON, book_of, book_of_a_lot, ground_at, lay_beside};
use crate::tests::{city, lattice};
use base::Cell;
use facts::Segment;
use ports::PlaceBook as _;

fn units_of(book: &Book, seed: i64) -> Units {
    let all = book.all();
    let locations: Vec<_> = all.iter().map(|id| (*id, book.place(*id))).collect();
    Units::of(&lattice(), &locations, seed)
}

/// The units `unit` touches, by their numbers.
fn touched(units: &Units, unit: u32) -> Vec<u32> {
    let mut all: Vec<u32> = units.touching(UnitId(unit)).map(|other| other.0).collect();
    all.sort_unstable();
    all
}

#[test]
fn places_are_grouped_by_the_thing_they_are_part_of_in_the_order_met() {
    let units = units_of(&book_of(2, true), 1);
    let kinds: Vec<Kind> = (0..units.len())
        .map(|at| units.unit(UnitId(at)).kind)
        .collect();
    assert_eq!(kinds, [[Kind::Street; 3], [Kind::Junction; 3]].concat());
    let street = units.unit(UnitId(0));
    let tiles = Segment::new(&lattice(), Cell::ZERO, true).tile_rect();
    assert_eq!((street.tiles, street.locations.len()), (tiles, 9));
    assert_eq!(street.locations[0], LocationId(0), "its sections first");
    let part = [
        tiles.position.x,
        tiles.position.y,
        tiles.size.x,
        tiles.size.y,
    ];
    assert_eq!(
        street.name,
        format!(
            "street:({}, {}, {}, {})",
            part[0], part[1], part[2], part[3]
        )
    );
    assert_eq!(units.unit(UnitId(3)).locations, [LocationId(27)]);
    let lot = units_of(&book_of_a_lot(&[OFF; 4]), 1);
    assert_eq!((lot.len(), lot.unit(UnitId(0)).locations.len()), (1, 4));
}

#[test]
fn a_unit_is_seen_as_its_nearest_place_is() {
    let beside = PlacementView::RouteAdjacent;
    for (views, seen) in [
        ([OFF, OFF, ON], ON),
        ([OFF, beside, OFF], beside),
        ([OFF, OFF, OFF], OFF),
    ] {
        assert_eq!(
            units_of(&book_of_a_lot(&views), 1).unit(UnitId(0)).view,
            seen
        );
    }
}

#[test]
fn a_units_rank_and_stream_are_the_days_and_its_own() {
    let book = book_of(8, false);
    let (first, again, other) = (
        units_of(&book, 41),
        units_of(&book, 41),
        units_of(&book, 42),
    );
    let draws = |unit: &Unit| {
        let mut stream = unit.stream();
        [stream.randi(), stream.randi()]
    };
    let street = |of: &Units, at: u32| of.unit(UnitId(at)).clone();
    let one = street(&first, 0);
    assert_eq!(draws(&one), draws(&one), "a fresh stream each time");
    assert_eq!(
        (one.rank, draws(&one)),
        (street(&again, 0).rank, draws(&street(&again, 0)))
    );
    assert_ne!(
        one.rank, one.stream_seed,
        "when it draws says nothing of what"
    );
    assert_ne!(one.rank, street(&other, 0).rank);
    assert_ne!(draws(&one), draws(&street(&other, 0)));
    assert_ne!(draws(&one), draws(&street(&first, 1)));
    // Of two units one draws first, and a tie of ranks goes by the name.
    for (a, b) in [(0, 1), (1, 2), (5, 3)] {
        let (a, b) = (street(&first, a), street(&first, b));
        assert_ne!(a.draws_before(&b), b.draws_before(&a));
        assert_eq!(a.draws_before(&b), a.rank < b.rank);
    }
    let (mut a, mut b) = (one.clone(), one);
    assert!(!a.draws_before(&b));
    (a.name, b.name) = ("a".to_owned(), "b".to_owned());
    assert!(a.draws_before(&b) && !b.draws_before(&a));
}

#[test]
fn a_street_touches_the_boxes_at_its_ends_and_the_streets_that_meet_it_there() {
    // Streets 0, 1 and 2 across the screen, 3 down from the first corner; the boxes 4 to 7.
    let units = units_of(&book_of(3, true), 1);
    assert_eq!(touched(&units, 0), [1, 3, 4, 5]);
    assert_eq!(touched(&units, 1), [0, 2, 5, 6]);
    assert_eq!(touched(&units, 3), [0, 4]);
    assert_eq!(touched(&units, 5), [0, 1]);
    for unit in 0..units.len() {
        let order: Vec<UnitId> = units.touching(UnitId(unit)).collect();
        let in_order = order
            .windows(2)
            .all(|pair| units.unit(pair[0]).draws_before(units.unit(pair[1])));
        assert!(in_order && !order.contains(&UnitId(unit)), "{order:?}");
    }
}

/// Everything round one block borders what lies inside it, so the streets on two sides of the block touch through it.
#[test]
fn a_lot_touches_what_lies_round_its_block() {
    let draft = city(4, &[]);
    let block = lattice().block_rect(Cell::new(0, 0));
    let alley = CellRect::at(block.position + Cell::new(0, 2), Cell::new(block.size.x, 2));
    let square = CellRect::at(block.position, Cell::new(4, 1));
    let below = Segment::new(&lattice(), Cell::new(0, 1), true);
    let ground = [
        ground_at(&draft, alley, alley, OFF, LocationKind::Alley),
        ground_at(&draft, square, square, OFF, LocationKind::Open),
    ];
    let mut book = book_of(3, true);
    lay_beside(&mut book, below, &ground);
    let units = units_of(&book, 1);
    // 8 is the street below, 9 the alley and 10 the square.
    assert_eq!(touched(&units, 9), [0, 1, 3, 4, 5, 8, 10]);
    assert_eq!(touched(&units, 10), [0, 1, 3, 4, 5, 8, 9]);
    assert!(touched(&units, 0).contains(&8), "through the block");
    assert!(
        touched(&units, 5).contains(&8),
        "a box and the street across"
    );
    assert_eq!(touched(&units, 6), [1, 2], "a block away");
    // With no lot in the block its two sides are strangers.
    let mut bare = book_of(3, true);
    lay_beside(&mut bare, below, &[]);
    assert!(!touched(&units_of(&bare, 1), 0).contains(&8));
}

/// The frame is the lot's own block, however far across and however far down it lies.
#[test]
fn a_lot_touches_what_lies_round_it_wherever_in_the_city_it_is() {
    let draft = city(4, &[]);
    let block = lattice().block_rect(Cell::new(2, 0));
    let square = CellRect::at(block.position, Cell::new(4, 4));
    let ground = [ground_at(&draft, square, square, OFF, LocationKind::Open)];
    let mut book = book_of(3, true);
    let far = Segment::new(&lattice(), Cell::new(0, 5), true);
    lay_beside(&mut book, far, &ground);
    // The two streets and the two boxes at the top of its block; the street far off is 8 and it is 9.
    assert_eq!(touched(&units_of(&book, 1), 9), [1, 2, 6, 7]);
}

#[test]
fn the_units_left_to_draw_are_told_nearest_first_and_only_within_the_reach() {
    let book = book_of(6, true);
    let mut units = units_of(&book, 7);
    let scan = |units: &Units, at: Vec2, reach: f64| {
        let mut found: Vec<UnitId> = (0..units.len()).map(UnitId).collect();
        found.retain(|unit| {
            let unit = units.unit(*unit);
            !unit.is_drawn() && unit.distance_from(at) <= reach
        });
        found.sort_by(|a, b| {
            let (a, b) = (units.unit(*a), units.unit(*b));
            let far = a.distance_from(at).total_cmp(&b.distance_from(at));
            far.then((a.rank, &a.name).cmp(&(b.rank, &b.name)))
        });
        found
    };
    for x in 0..40 {
        let at = Vec2::new(f64::from(x) * 97.0 - 300.0, f64::from(x % 7) * 61.0);
        for reach in [0.0, 60.0, 300.0, 1500.0, f64::INFINITY] {
            assert_eq!(
                units.undrawn_within(at, reach),
                scan(&units, at, reach),
                "{at:?}"
            );
        }
    }
    let street = units.unit(UnitId(0)).bounds;
    let above = Vec2::new(street.center().x(), street.position.y() - 200.0);
    assert_eq!(units.unit(UnitId(0)).distance_from(above), 200.0);
    // Under the street across and under the one down, which is taller than it is wide.
    for unit in [0, 6] {
        let ground = units.unit(UnitId(unit)).bounds;
        let below = Vec2::new(ground.center().x(), ground.end().y() + 200.0);
        assert_eq!(
            units.unit(UnitId(unit)).distance_from(below),
            200.0,
            "{unit}"
        );
    }
    let beside = Vec2::new(street.position.x() - 30.0, street.position.y() - 40.0);
    assert_eq!(units.unit(UnitId(0)).distance_from(beside), 50.0);
    assert!(units.undrawn_within(above, 200.0).contains(&UnitId(0)));
    assert!(!units.undrawn_within(above, 199.0).contains(&UnitId(0)));
    assert_eq!(units.undrawn_within(street.center(), 0.0), [UnitId(0)]);
    assert!(units.undrawn_within(street.center(), -1.0).is_empty());
    units.unit_mut(UnitId(0)).drawn = Some(Drawn {
        plans: Vec::new(),
        generation: 1,
    });
    assert!(
        !units
            .undrawn_within(street.center(), 300.0)
            .contains(&UnitId(0))
    );
}

/// A street meets the box at each of its ends, the lower one of a street down the screen among them.
#[test]
fn a_street_down_the_screen_touches_the_box_at_its_lower_end() {
    let draft = city(4, &[]);
    let lower = lattice().box_rect(Cell::new(0, 1));
    let ground = [ground_at(&draft, lower, lower, OFF, LocationKind::Junction)];
    // A street across, the one down from the first corner and their two boxes; then a street far off, so that the box
    // below the first one can be laid.
    let mut book = book_of(1, true);
    let far = Segment::new(&lattice(), Cell::new(0, 5), true);
    lay_beside(&mut book, far, &ground);
    let units = units_of(&book, 1);
    let street = units.unit(UnitId(1)).tiles.size;
    assert!(street.y > street.x, "unit 1 runs down");
    assert_eq!(touched(&units, 5), [1]);
    assert!(touched(&units, 1).contains(&5));
}

/// Where no box lies between them, a lot still meets what borders it, on every block it lies over.
#[test]
fn a_lot_over_two_blocks_touches_what_borders_either_with_no_box_between() {
    let draft = city(4, &[]);
    let first = lattice().block_rect(Cell::new(0, 0));
    let far = lattice().block_rect(Cell::new(1, 1));
    let tiles = CellRect::at(first.position, far.end() - first.position);
    let ground = [ground_at(&draft, tiles, tiles, OFF, LocationKind::Open)];
    // One street, along the lower side of the far block, and the lot: no box at all.
    let below = Segment::new(&lattice(), Cell::new(1, 2), true);
    let mut book = Book::default();
    lay_beside(&mut book, below, &ground);
    let units = units_of(&book, 1);
    assert_eq!(units.len(), 2);
    assert_eq!(touched(&units, 0), [1]);
    assert_eq!(touched(&units, 1), [0]);
}

/// The boxes of a lot's every block are its own: what goes off from a box at its far corner meets it there, though it
/// lies beside none of the lot's blocks.
#[test]
fn a_lot_over_two_blocks_meets_what_leaves_a_box_of_the_far_one() {
    let draft = city(4, &[]);
    let first = lattice().block_rect(Cell::new(0, 0));
    let far = lattice().block_rect(Cell::new(1, 1));
    let tiles = CellRect::at(first.position, far.end() - first.position);
    let corner = lattice().box_rect(Cell::new(2, 2));
    let ground = [
        ground_at(&draft, tiles, tiles, OFF, LocationKind::Open),
        ground_at(&draft, corner, corner, OFF, LocationKind::Junction),
    ];
    let mut book = Book::default();
    let below = Segment::new(&lattice(), Cell::new(1, 2), true);
    let away = Segment::new(&lattice(), Cell::new(2, 2), true);
    lay_beside(&mut book, below, &ground);
    lay_beside(&mut book, away, &[]);
    // The street below, the lot, the box and the street leaving it.
    let units = units_of(&book, 1);
    assert_eq!(touched(&units, 1), [0, 2, 3]);
}
