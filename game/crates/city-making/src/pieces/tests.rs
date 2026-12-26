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
