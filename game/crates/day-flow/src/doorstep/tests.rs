use super::*;
use base::{CitySizes, StreetLattice};
use facts::map::city_draft::CityDraft;
use std::rc::Rc;

fn city() -> (CityMap, Today) {
    let line = ".".repeat(40);
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let map = CityDraft::drawn(&lattice, &[line.as_str(); 40])
        .expect("letters it knows")
        .finish();
    let today = Today::new(&map);
    (map, today)
}

#[test]
fn the_ground_is_given_back_once_she_stands_off_it_and_not_before() {
    let (map, mut today) = city();
    let mut hold = DoorstepHold::over(&map, &mut today);
    let tiles = map.doorstep_tiles();
    assert!(!tiles.is_empty());
    hold.watch_her(&map, &mut today, map.grid().middle_of(tiles[0]));
    assert!(hold.is_held());
    hold.watch_her(&map, &mut today, Vec2::new(-500.0, -500.0));
    assert!(!hold.is_held());
}
