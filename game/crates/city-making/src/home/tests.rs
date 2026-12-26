use super::*;
use crate::tests::stand_ins::sizes_named;

/// The door is two tiles in the middle of the south edge of the middle block, and what is left beside it is as deep.
#[test]
fn the_pieces_beside_her_door_are_yards_where_no_building_fits() {
    for (sizes, are_yards) in [("even", true), ("shallow", true)] {
        let lattice = sizes_named(sizes);
        let mut city = CityDraft::new(&lattice, lattice.ground_rule());
        let lot = lattice.block_rect(Cell::new(5, 5));
        let mut pieces = Pieces::new();
        pieces.insert(Cell::new(5, 5), vec![lot]);
        place(&mut city, &mut pieces);
        let home = city.laid().home_tile_rect();
        assert_eq!(
            home,
            CellRect::new(lot.position.x + 4, lot.end().y - 2, 2, 2)
        );
        assert_eq!(city.laid().front_yard_lots().len() == 2, are_yards);
        assert_eq!(
            pieces[&Cell::new(5, 5)],
            [CellRect::at(lot.position, lot.size - Cell::new(0, 2))]
        );
    }
}
