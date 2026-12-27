use crate::testing::{door_tile, lattice, town, town_with};
use base::{Cell, Vec2};
use facts::{CityFixtures, CityNow, Today, WorldMap};
use rows::{EventCatalogue, EventDef, Fixture, fixture::Kind as FixtureKind};
use std::rc::Rc;

fn van() -> Rc<EventDef> {
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(lattice()),
    );
    rows.by_id("night_raid").expect("the raid's van")
}

/// The tile of the far sidewalk of her street, `along` tiles from her doorstep.
fn far_side(along: i32) -> Cell {
    let map = town();
    let door = doorstep_column(&map, &Today::new(&map));
    let start = door_tile(&lattice()).y + 1;
    let far = i32::try_from(lattice().across().road_end()).expect("tiles");
    Cell::new(door + along, start + far)
}

fn places(city: &facts::CityMap, today: &Today) -> Vec<Vec2> {
    super::stand_on(CityNow { map: city, today }, &van())
}

/// The column of the doorstep's tile, which the vans and the patrol's beat are measured from.
fn doorstep_column(map: &facts::CityMap, today: &Today) -> i32 {
    let city = CityNow { map, today };
    city.world_to_tile(map.doorstep_world_position()).x
}

/// How many tiles along her street from her doorstep each van stands.
fn along(map: &facts::CityMap, today: &Today) -> Vec<i32> {
    let city = CityNow { map, today };
    let door = doorstep_column(map, today);
    let tiles = places(map, today)
        .into_iter()
        .map(|at| city.world_to_tile(at));
    tiles
        .map(|tile| {
            assert_eq!(tile.y, far_side(0).y, "on the far sidewalk");
            tile.x - door
        })
        .collect()
}

#[test]
fn the_two_stand_three_tiles_either_side_of_her_door_across_the_street() {
    let map = town();
    assert_eq!(along(&map, &Today::new(&map)), [-3, 3]);
}

#[test]
fn a_tile_that_is_no_sidewalk_gives_its_van_to_the_nearest_one_that_is() {
    let map = town_with(|draft, _| draft.set_tile(far_side(-3), base::TileType::Road));
    // Of the two one tile off, the one that comes first along the street.
    assert_eq!(along(&map, &Today::new(&map)), [-4, 3]);
}

#[test]
fn a_lamps_foot_moves_a_van_off_the_tile_it_stands_on() {
    let at = far_side(3);
    let map = town_with(|draft, _| {
        let middle = facts::WorldMap::tile_to_world(&draft.so_far(), at);
        let lamp = Fixture::in_a_crossing(FixtureKind::StreetLamp, middle, at, Cell::LEFT);
        let grid = draft.laid().grid().clone();
        draft.lay_fixtures(CityFixtures::new(&[lamp], &grid));
    });
    let stands = along(&map, &Today::new(&map));
    assert_eq!(stands.len(), 2);
    assert_eq!(stands[0], -3);
    assert_ne!(stands[1], 3, "not on the foot");
}

#[test]
fn a_sidewalk_with_room_for_one_holds_one_and_none_holds_none() {
    let only = |kept: &[i32]| {
        let map = town_with(|draft, _| {
            for along in -7..=7 {
                if !kept.contains(&along) {
                    draft.set_tile(far_side(along), base::TileType::Road);
                }
            }
        });
        along(&map, &Today::new(&map))
    };
    assert_eq!(only(&[6]), [6]);
    // Two tiles side by side are not clear of each other.
    assert_eq!(only(&[3, 4]), [3]);
    assert_eq!(only(&[]), [0; 0]);
}

#[test]
fn a_van_may_stand_seven_tiles_from_her_door_and_no_further() {
    let only = |kept: i32| {
        let map = town_with(|draft, _| {
            for along in -9..=9 {
                let is = if along == kept {
                    base::TileType::Sidewalk
                } else {
                    base::TileType::Road
                };
                draft.set_tile(far_side(along), is);
            }
        });
        along(&map, &Today::new(&map))
    };
    assert_eq!(only(7), [7]);
    assert_eq!(only(-7), [-7]);
    assert_eq!(only(8), [0; 0]);
    assert_eq!(only(-8), [0; 0]);
}
