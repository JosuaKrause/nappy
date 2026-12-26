use super::*;
use crate::tests::stand_ins::sizes_named;

fn pair(x: i32, y: i32) -> CellRect {
    CellRect::new(x, y, 2, 1)
}

#[test]
fn industrial_ground_comes_first_then_half_of_it_then_the_nearest() {
    let industrial: CellSet = [Cell::new(4, 4), Cell::new(5, 4), Cell::new(8, 8)]
        .into_iter()
        .collect();
    let ranks = [pair(4, 4), pair(7, 8), pair(6, 7), pair(1, 1)].map(|at| rank(at, &industrial));
    assert_eq!(ranks, [0, 1, 3, 6]);
    let none = CellSet::new();
    assert_eq!(rank(pair(1, 1), &none), rank(pair(6, 6), &none));
    // By rank, by the pool's order where that is alike, and none that is two blocks deep.
    let pool = [
        pair(1, 1),
        CellRect::new(4, 4, 1, 2),
        pair(7, 8),
        pair(8, 8),
        pair(4, 4),
    ];
    assert_eq!(
        in_the_order_tried(&pool, &industrial),
        [pair(4, 4), pair(7, 8), pair(8, 8), pair(1, 1)]
    );
}

#[test]
fn a_door_is_four_blocks_away_and_the_nearer_one_is_tried_first() {
    let lattice = sizes_named("even");
    let mut city = facts::CityDraft::new(&lattice, lattice.ground_rule());
    let doors = |city: &facts::CityDraft, at: CellRect| {
        let found = door_blocks(city.laid(), at);
        found
            .into_iter()
            .map(|(block, _)| block)
            .collect::<Vec<_>>()
    };
    assert_eq!(doors(&city, pair(2, 2)), [Cell::new(3, 2), Cell::new(2, 2)]);
    assert_eq!(
        doors(&city, pair(2, 4)),
        [Cell::new(2, 4)],
        "the other is three away"
    );
    let south = city
        .laid()
        .street_network()
        .beside_block(Cell::new(3, 2), BlockSide::South);
    let key = south.unwrap().key();
    city.mark_street_absent(key);
    assert_eq!(
        doors(&city, pair(2, 2)),
        [Cell::new(2, 2)],
        "its street is gone"
    );
}

#[test]
fn the_door_is_in_the_middle_of_the_blocks_south_side() {
    let lattice = sizes_named("even");
    let lot = lattice.block_rect(Cell::new(2, 2));
    let door = door_rect(Cell::new(2, 2), &lattice);
    assert_eq!(door, CellRect::new(lot.position.x + 4, lot.end().y, 2, 1));
}
