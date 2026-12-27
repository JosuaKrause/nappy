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
    assert!(hold.is_held);
    hold.watch_her(&map, &mut today, Vec2::new(-500.0, -500.0));
    assert!(!hold.is_held);
}

#[test]
fn it_keeps_the_ground_until_given_back_and_gives_it_once() {
    let (map, mut today) = city();
    let kept = |today: &Today| today.blocked().todays_body_tiles().len();
    assert_eq!(kept(&today), 0);
    let mut hold = DoorstepHold::over(&map, &mut today);
    assert_eq!(kept(&today), map.doorstep_tiles().len());
    hold.give_back(&mut today);
    assert_eq!(kept(&today), 0);
    hold.watch_her(
        &map,
        &mut today,
        map.grid().middle_of(map.doorstep_tiles()[0]),
    );
    assert_eq!(kept(&today), 0, "coming back does not take it again");
    let mut next = DoorstepHold::over(&map, &mut today);
    hold.give_back(&mut today);
    assert_eq!(
        kept(&today),
        map.doorstep_tiles().len(),
        "one day's end leaves the next's"
    );
    next.watch_her(&map, &mut today, Vec2::new(-500.0, -500.0));
    assert_eq!(
        kept(&today),
        0,
        "a start above it gives it back the first time"
    );
}

#[test]
fn the_doorstep_is_kept_as_a_body_that_stays() {
    let (map, mut today) = city();
    DoorstepHold::over(&map, &mut today);
    let tile = map.doorstep_tiles()[0];
    assert!(today.blocked().blocks(tile, facts::Mover::BODIES_THAT_STAY));
}
