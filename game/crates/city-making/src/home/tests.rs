use super::*;
use crate::tests::stand_ins::{roads_of, sizes_named};
use base::{CitySizes, StreetSizes};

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
        assert!(
            home.cells()
                .all(|at| city.laid().laid_tile(at) == TileType::Home)
        );
        assert_eq!(
            pieces[&Cell::new(5, 5)],
            [CellRect::at(lot.position, lot.size - Cell::new(0, 2))]
        );
    }
}

fn with_one_piece(lattice: &StreetLattice) -> (CityDraft, Vec<CellRect>) {
    let mut city = CityDraft::new(lattice, lattice.ground_rule());
    let mut pieces = Pieces::new();
    pieces.insert(home_block(), vec![lattice.block_rect(home_block())]);
    place(&mut city, &mut pieces);
    (city, pieces[&home_block()].clone())
}

/// Where a building needs no more rows than the door is deep, the pieces beside it are buildings.
#[test]
fn a_piece_as_deep_as_a_building_needs_is_no_yard() {
    let (city, kept) = with_one_piece(&roads_of(2, 2));
    assert_eq!(city.laid().least_building_rows(), 2);
    assert_eq!(city.laid().front_yard_lots(), []);
    assert_eq!(kept.len(), 3);
}

/// In a block 9 tiles wide the door is half a tile west of the middle.
#[test]
fn a_door_in_a_block_of_odd_width_leans_west() {
    let game = CitySizes::of_the_game();
    let street = StreetSizes::new(64, 64, 2, 2);
    let sizes = CitySizes::new(
        Cell::new(9, 8),
        Cell::new(32, 32),
        &street,
        &street,
        2,
        1,
        game.roof_reach(),
    );
    let lattice = StreetLattice::new(&sizes, None);
    let (city, _) = with_one_piece(&lattice);
    let lot = lattice.block_rect(home_block());
    assert_eq!(city.laid().home_tile_rect().position.x, lot.position.x + 3);
}
