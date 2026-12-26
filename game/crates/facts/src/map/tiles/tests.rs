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

/// Every type of ground by name: whether she may walk it, whether sleep grows on it, and whether it is an alley, a
/// carriageway or a street.
#[test]
fn each_type_of_ground_says_what_it_is() {
    use TileType as T;
    for (kind, [walked, calm, alley, road, street]) in [
        (T::Building, [false, false, false, false, false]),
        (T::Sidewalk, [true, false, false, false, true]),
        (T::Road, [true, false, false, true, true]),
        (T::Crossing, [true, false, false, true, true]),
        (T::Park, [true, true, false, false, false]),
        (T::Square, [true, false, false, false, false]),
        (T::Alley, [true, false, true, false, false]),
        (T::Playground, [true, true, false, false, false]),
        (T::Home, [true, false, false, false, false]),
        (T::Forest, [true, true, false, false, false]),
        (T::QuietSquare, [true, true, false, false, false]),
        (T::Courtyard, [true, true, false, false, false]),
        (T::Spoiled, [true, false, false, false, false]),
    ] {
        assert_eq!(Tile::is_walkable(kind), walked, "{kind:?}");
        assert_eq!(Tile::is_calm(kind), calm, "{kind:?}");
        assert_eq!(Tile::is_alley(kind), alley, "{kind:?}");
        assert_eq!(Tile::is_road(kind), road, "{kind:?}");
        assert_eq!(Tile::is_street(kind), street, "{kind:?}");
    }
}

/// Every kind of tile inside the building by name: whether she stands on it, and which way it is a flight down.
#[test]
fn each_kind_of_the_buildings_tiles_says_whether_it_is_walked() {
    use InteriorTileKind as K;
    for (kind, walked, down) in [
        (K::None, false, 0),
        (K::HallwayFloorEdgeN, true, 0),
        (K::HallwayFloorEdgeS, true, 0),
        (K::StairwellFloor, true, 0),
        (K::StairDown, true, 0),
        (K::StairTopE, true, 1),
        (K::StairMiddleE, true, 1),
        (K::StairTopW, true, -1),
        (K::StairMiddleW, true, -1),
        (K::StairCornerE, false, 0),
        (K::StairCornerW, false, 0),
        (K::StairBlock, false, 0),
        (K::BasementFloor, true, 0),
        (K::Wall, false, 0),
        (K::Window, false, 0),
        (K::WallLamp, false, 0),
        (K::LiftDoor, false, 0),
        (K::EntranceDoor, false, 0),
        (K::Door, true, 0),
        (K::EmergencyExit, true, 0),
    ] {
        assert_eq!(InteriorTile::is_walkable(kind), walked, "{kind:?}");
        assert_eq!(InteriorTile::flight_direction(kind), down, "{kind:?}");
    }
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
