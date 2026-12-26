//! What each kind of ground is.

use super::*;

/// A saved city, and every recorded one, holds a tile as its type's number.
#[test]
fn a_tile_type_comes_back_from_its_number() {
    for (number, kind) in Tile::EVERY.into_iter().enumerate() {
        assert_eq!(kind as usize, number);
        assert_eq!(Tile::from_byte(number as u8), Some(kind));
        assert_eq!(Tile::WALKABLE[number] == 1, Tile::is_walkable(kind));
    }
    assert_eq!(Tile::from_byte(Tile::EVERY.len() as u8), None);
}

#[test]
fn calm_ground_may_be_walked_and_is_no_street() {
    for kind in Tile::EVERY {
        assert!(!Tile::is_calm(kind) || Tile::is_walkable(kind) && !Tile::is_street(kind));
        assert!(!Tile::is_road(kind) || Tile::is_street(kind));
    }
    assert!(!Tile::is_calm(TileType::Spoiled) && !Tile::is_calm(TileType::Square));
}

/// A sideways press on a flight is turned along it, so a flight has to be ground she stands on.
#[test]
fn a_flight_of_stairs_goes_down_one_way_and_is_walked() {
    let flights = [
        (InteriorTileKind::StairTopE, 1),
        (InteriorTileKind::StairMiddleE, 1),
        (InteriorTileKind::StairTopW, -1),
        (InteriorTileKind::StairMiddleW, -1),
    ];
    for (kind, way) in flights {
        assert_eq!(InteriorTile::flight_direction(kind), way);
        assert!(InteriorTile::is_walkable(kind));
    }
    let level = InteriorTileKind::StairDown;
    assert_eq!(InteriorTile::flight_direction(level), 0);
    assert!(InteriorTile::is_walkable(level));
    assert!(!InteriorTile::is_walkable(InteriorTileKind::StairCornerE));
}
