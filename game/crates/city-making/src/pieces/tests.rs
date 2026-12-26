use super::*;

const LOT: CellRect = CellRect::new(10, 20, 10, 12);

#[test]
fn a_hole_leaves_what_is_round_it() {
    let hole = CellRect::new(13, 24, 4, 4);
    let left = [
        CellRect::new(10, 20, 10, 4),
        CellRect::new(10, 28, 10, 4),
        CellRect::new(10, 24, 3, 4),
        CellRect::new(17, 24, 3, 4),
    ];
    assert_eq!(subtract(&[LOT], hole), left);
    // Through the whole lot: two slabs. In a corner: an L of two. Beside it: the lot.
    let alley = CellRect::new(14, 20, 2, 12);
    assert_eq!(
        subtract(&[LOT], alley),
        [CellRect::new(10, 20, 4, 12), CellRect::new(16, 20, 4, 12)]
    );
    let corner = CellRect::new(16, 28, 4, 4);
    assert_eq!(
        subtract(&[LOT], corner),
        [CellRect::new(10, 20, 10, 8), CellRect::new(10, 28, 6, 4)]
    );
    assert_eq!(subtract(&[LOT], CellRect::new(20, 20, 4, 4)), [LOT]);
}

#[test]
fn a_shallow_piece_joins_one_of_its_own_columns_first() {
    let (shallow, below, above) = (
        CellRect::new(0, 4, 3, 1),
        CellRect::new(0, 5, 3, 5),
        CellRect::new(0, 0, 9, 4),
    );
    let joined = without_shallow_pieces(&[above, shallow, below], 4);
    assert_eq!(joined, [above, CellRect::new(0, 4, 3, 6)]);
}

#[test]
fn else_a_wider_piece_gives_it_the_strip_over_its_columns() {
    let (shallow, above) = (CellRect::new(0, 4, 3, 1), CellRect::new(0, 0, 9, 4));
    let west = without_shallow_pieces(&[above, shallow], 4);
    assert_eq!(west, [CellRect::new(3, 0, 6, 4), CellRect::new(0, 0, 3, 5)]);
    let shallow = CellRect::new(6, 4, 3, 1);
    let east = without_shallow_pieces(&[above, shallow], 4);
    assert_eq!(east, [CellRect::new(0, 0, 6, 4), CellRect::new(6, 0, 3, 5)]);
}

/// Under the middle of a wider piece it would cut that in three, and a piece that is shallow itself has nothing to give.
#[test]
fn a_piece_that_cannot_be_joined_stays() {
    for pieces in [
        [CellRect::new(0, 0, 9, 4), CellRect::new(3, 4, 3, 1)],
        [CellRect::new(0, 0, 9, 3), CellRect::new(0, 3, 3, 1)],
        [CellRect::new(0, 0, 9, 4), CellRect::new(0, 5, 3, 1)],
    ] {
        assert_eq!(without_shallow_pieces(&pieces, 4), pieces);
    }
}

#[test]
fn a_court_is_left_the_rows_there_are_and_no_more_than_the_least() {
    assert_eq!(rows_beside_a_court(4, 10, 4), 3);
    assert_eq!(rows_beside_a_court(4, 8, 4), 2);
    assert_eq!(rows_beside_a_court(4, 14, 4), 4);
}

/// A piece of just the least rows is deep enough and is left as it is.
#[test]
fn a_piece_of_the_least_rows_is_not_joined() {
    let pieces = [CellRect::new(0, 0, 3, 5), CellRect::new(0, 5, 3, 4)];
    assert_eq!(without_shallow_pieces(&pieces, 4), pieces);
}

/// One that cannot be joined is passed over for the next.
#[test]
fn every_shallow_piece_is_tried() {
    let alone = CellRect::new(20, 0, 3, 1);
    let (shallow, above) = (CellRect::new(0, 4, 3, 1), CellRect::new(0, 0, 3, 4));
    let joined = without_shallow_pieces(&[alone, above, shallow], 4);
    assert_eq!(joined, [alone, CellRect::new(0, 0, 3, 5)]);
}

/// Of two that would take it, the one listed first does.
#[test]
fn the_first_piece_of_its_columns_takes_a_shallow_one() {
    let below = CellRect::new(0, 5, 3, 4);
    let (above, shallow) = (CellRect::new(0, 0, 3, 4), CellRect::new(0, 4, 3, 1));
    let joined = without_shallow_pieces(&[below, above, shallow], 4);
    assert_eq!(joined, [CellRect::new(0, 4, 3, 5), above]);
}

/// Half a row is no row, and an apartment complex, a lot of four blocks, keeps the city's number, as a building that
/// reaches out of its block does.
#[test]
fn only_a_court_inside_one_block_lowers_what_a_building_needs() {
    assert_eq!(rows_beside_a_court(4, 9, 4), 2);
    let lattice = roads_of_eight();
    let mut city = facts::CityDraft::new(&lattice, lattice.ground_rule());
    let (one, zone) = (Cell::new(1, 1), Cell::new(3, 3));
    for block in [one, zone] {
        city.plan_block(block, facts::BlockPlan::of(BlockPurpose::Courtyard));
    }
    city.record_zone(zone, CellRect::at(zone, Cell::new(2, 2)));
    let map = city.laid();
    let least = map.least_building_rows();
    assert_eq!(least_rows_in(map, one), rows_beside_a_court(least, 8, 4));
    assert_eq!(least_rows_in(map, zone), least);
    let lot = lattice.block_rect(one);
    assert_eq!(least_rows_of(map, lot), least_rows_in(map, one));
    let reaches_out = CellRect::new(lot.position.x, lot.position.y, lot.size.x + 1, 2);
    assert_eq!(least_rows_of(map, reaches_out), least);
}

/// Blocks of eight and four rows to a building, so that a court leaves fewer.
fn roads_of_eight() -> base::StreetLattice {
    let game = base::CitySizes::of_the_game();
    let street = base::StreetSizes::new(64, 64, 2, 2);
    let sizes = base::CitySizes::new(
        Cell::new(8, 8),
        Cell::new(32, 32),
        &street,
        &street,
        4,
        1,
        game.roof_reach(),
    );
    base::StreetLattice::new(&sizes, None)
}
