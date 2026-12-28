use super::*;
use crate::drawn::{City, PARKS, city, city_with, key, tree_along};
use base::tuning::DAY_LENGTH_SECONDS;
use base::{CellRect, TileType};
use facts::CityFixtures;
use rows::DaySpec;

/// The streets of `pins` closed on the first day that closes `room` streets.
fn pinned(city: &City, room: i64, pins: &[(StreetId, ClosureKind)]) -> PinnedClosures {
    let number = (1..=14)
        .find(|day| counts::count_on(*day, city.map.city_seed()) >= room)
        .expect("a day closes that many");
    let spec = DaySpec::for_day(number, DAY_LENGTH_SECONDS);
    let tree = tree_along(city, &[key(2, 5, false), key(3, 5, false), key(4, 2, true)]);
    let day = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    let pins: Vec<_> = pins
        .iter()
        .map(|&(street, kind)| (Some(street), kind))
        .collect();
    pin(day, city.now(), &RegionPlan::new(), &pins)
}

#[test]
fn a_street_the_day_may_close_is_closed_with_its_cause() {
    let city = city();
    let street = key(7, 3, false);
    let found = pinned(&city, 1, &[(street, ClosureKind::Roadworks)]);
    assert_eq!(found.refused, []);
    assert_eq!(found.closed.len(), 1);
    assert_eq!(found.closed[0].street_key(), Some(street));
    assert_eq!(found.closed[0].kind(), ClosureKind::Roadworks);
    assert!(found.emptied.is_empty());
}

#[test]
fn each_rule_of_the_day_refuses_what_breaks_it() {
    let city = city_with(&[], |draft| draft.lay_fixtures(CityFixtures::none()));
    let on_her_way = key(3, 5, false);
    let free = key(7, 3, false);
    let one = |street, kind| pinned(&city, 1, &[(street, kind)]).refused;
    let works = ClosureKind::Roadworks;
    let many = [(free, works); 9];
    let found = pinned(&city, 1, &many);
    assert_eq!(
        (found.refused, found.closed.len()),
        (vec![NotClosed::TooMany], 0)
    );
    assert_eq!(one(on_her_way, works), [NotClosed::NotOffered(on_her_way)]);
    assert_eq!(
        one(free, ClosureKind::Rubble),
        [NotClosed::NotYet(ClosureKind::Rubble)]
    );
    assert_eq!(one(free, ClosureKind::FallenTree), [NotClosed::NoTree]);
    let upright = key(9, 3, true);
    assert_eq!(
        one(upright, ClosureKind::Crane),
        [NotClosed::NoRoomForACrane(upright)]
    );
    assert_eq!(
        one(free, works),
        [NotClosed::CutsHerOff(free)],
        "no park is left to reach"
    );
}

#[test]
fn a_pin_that_names_no_street_is_told_in_its_place_and_counts_among_the_day_s() {
    let city = city();
    let number = (1..=14)
        .find(|day| counts::count_on(*day, city.map.city_seed()) >= 1)
        .expect("a day closes a street");
    let spec = DaySpec::for_day(number, DAY_LENGTH_SECONDS);
    let tree = tree_along(&city, &[key(2, 5, false)]);
    let day = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    let none = (None, ClosureKind::Roadworks);
    let found = pin(day, city.now(), &RegionPlan::new(), &[none]);
    assert_eq!(found.refused, [NotClosed::NoStreet(0)]);
    let room = counts::count_on(number, city.map.city_seed()) as usize;
    let pins = vec![none; room + 1];
    let found = pin(day, city.now(), &RegionPlan::new(), &pins);
    assert_eq!(found.refused, [NotClosed::TooMany]);
}

#[test]
fn a_second_closure_is_judged_with_the_first_one_shut() {
    // Houses across the whole city south of her, but for two streets: the one way to the second calm area and the other.
    let city = city_with(&[PARKS[1], PARKS[2]], |draft| {
        let lattice = crate::drawn::lattice();
        let row = lattice.block_rect(Cell::new(0, 7));
        let width = lattice.map_tiles().x;
        draft.fill_rect(
            CellRect::new(0, row.position.y, width, row.size.y),
            TileType::Building,
        );
        for x in [4, 5] {
            let from = lattice.block_rect(Cell::new(x - 1, 7)).end().x;
            let to = lattice.block_rect(Cell::new(x, 7)).position.x;
            let gap = CellRect::new(from, row.position.y, to - from, row.size.y);
            draft.fill_rect(gap, TileType::Sidewalk);
        }
        draft.lay_fixtures(CityFixtures::none());
    });
    let (west, east) = (key(4, 7, true), key(5, 7, true));
    let works = |street| (street, ClosureKind::Roadworks);
    for street in [west, east] {
        let alone = pinned(&city, 2, &[works(street)]);
        assert_eq!(alone.refused, [], "each may close alone");
    }
    let found = pinned(&city, 2, &[works(west), works(east)]);
    assert_eq!(found.refused, [NotClosed::CutsHerOff(east)]);
    assert_eq!(found.closed.len(), 1);
}

/// Day 9 needs a door off her home block: a street shut that cuts her off from one is refused, though the calm is left.
#[test]
fn the_doors_of_the_region_are_places_the_day_has_to_reach() {
    // Houses across the whole city south of her but for one street, which leads to a door and to no park.
    let city = city_with(&[PARKS[0], PARKS[1]], |draft| {
        let lattice = crate::drawn::lattice();
        let row = lattice.block_rect(Cell::new(0, 7));
        let width = lattice.map_tiles().x;
        draft.fill_rect(
            CellRect::new(0, row.position.y, width, row.size.y),
            TileType::Building,
        );
        let from = lattice.block_rect(Cell::new(3, 7)).end().x;
        let to = lattice.block_rect(Cell::new(4, 7)).position.x;
        draft.fill_rect(
            CellRect::new(from, row.position.y, to - from, row.size.y),
            TileType::Sidewalk,
        );
        draft.lay_fixtures(CityFixtures::none());
    });
    let way = key(4, 7, true);
    let network = city.map.street_network();
    let door = network
        .by_key(key(4, 9, false))
        .expect("a street of the south");
    let mut region = RegionPlan::new();
    region.add_door(*door);
    let spec = DaySpec::for_day(9, DAY_LENGTH_SECONDS);
    let tree = tree_along(&city, &[key(2, 5, false)]);
    let day = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    let pins = [(Some(way), ClosureKind::Roadworks)];
    let without = pin(day, city.now(), &RegionPlan::new(), &pins);
    assert_eq!(without.refused, []);
    let with = pin(day, city.now(), &region, &pins);
    assert_eq!(with.refused, [NotClosed::CutsHerOff(way)]);
}
