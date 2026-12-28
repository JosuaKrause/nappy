//! On the recorded city: what is held may never differ from what a new sweep would give.

use super::*;
use crate::{City, Made, run_config};
use facts::WorldMap as _;

fn city() -> City {
    let made = Made::of(&crate::tried::table()).expect("the table is read");
    let text = crate::tried::read("facts/tests/old_game/answers/city-4242.json");
    City::of_a_file(&text, &run_config(""), &made).expect("the city is read")
}

/// The neighbor walks home along sidewalks and crossings where he can, and over a road only where nothing else leads there.
#[test]
fn a_walk_that_keeps_off_the_roads_is_never_shorter_and_reaches_no_road() {
    let (city, mut asks) = (city(), TasksAsk::new());
    let now = city.now();
    let door = now.world_to_tile(now.map.doorstep_world_position());
    let [aside, over] = &mut asks.neighbors_walks;
    let (aside, over) = (aside.lay(now, door, &[]), over.lay(now, door, &[]));
    let mut longer = 0;
    for road in now.tiles_of_type(TileType::Road) {
        assert_eq!(now.map.distance_at(aside, *road), -1);
    }
    for (aside, over) in aside.iter().zip(over).filter(|(aside, _)| **aside >= 0) {
        assert!(aside >= over);
        longer += i32::from(aside > over);
    }
    assert!(longer > 0, "no walk of this city goes round a road");
}

#[test]
fn a_held_walk_is_swept_anew_for_another_door_and_for_more_that_is_shut() {
    let (city, mut asks) = (city(), TasksAsk::new());
    let now = city.now();
    let door = now.world_to_tile(now.map.doorstep_world_position());
    let far = now.world_to_tile(now.map.doorstep_world_position() + base::Vec2::new(0.0, 640.0));
    let held = &mut asks.neighbors_walks[1];
    let first = held.lay(now, door, &[]).to_vec();
    assert_eq!(held.lay(now, door, &[]), first);
    let next = (0..4).map(|_| door).collect::<Vec<_>>();
    let round = [(1, 0), (-1, 0), (0, 1), (0, -1)];
    let round: Vec<Cell> = round
        .iter()
        .zip(next)
        .map(|((x, y), at)| Cell::new(at.x + x, at.y + y))
        .collect();
    let shut_in = held.lay(now, door, &round);
    assert!(
        now.map.distance_at(shut_in, far) < 0,
        "a door shut in on all sides leads nowhere"
    );
    assert_ne!(held.lay(now, far, &[]), first);
    assert_eq!(
        held.lay(now, door, &[]),
        first,
        "what was shut is open again"
    );
}

/// A walk of five rows under one block of building at `wall`, on ground that has been painted as often as `painted`.
fn a_street(wall: usize, painted: u32) -> (facts::CityMap, facts::Today) {
    let lattice = std::rc::Rc::new(base::StreetLattice::new(
        &base::CitySizes::of_the_game(),
        None,
    ));
    let open = ".".repeat(9);
    let mut walled = open.clone();
    walled.replace_range(wall..=wall, "#");
    let rows = [&*walled, &*walled, &*walled, &*walled, &*open];
    let map = facts::CityDraft::drawn(&lattice, &rows)
        .expect("letters it knows")
        .finish();
    let mut today = facts::Today::new(&map);
    for _ in 0..painted {
        today.clear_day_holds();
    }
    (map, today)
}

/// The next day paints the ground anew, and a walk held over from the day before is not the walk over it.
#[test]
fn a_held_walk_is_swept_anew_once_the_ground_is_painted_again() {
    let mut held = WalksHome::default();
    let door = Cell::new(0, 0);
    let (map, today) = a_street(3, 0);
    let day = CityNow {
        map: &map,
        today: &today,
    };
    let before = held.lay(day, door, &[]).to_vec();
    let (map, today) = a_street(5, 1);
    let next = CityNow {
        map: &map,
        today: &today,
    };
    let after = held.lay(next, door, &[]).to_vec();
    assert_ne!(after, before);
    assert_eq!(after, WalksHome::default().lay(next, door, &[]));
}

/// What is walked round the cordon's ground is walked round it: nothing inside it is on the way.
#[test]
fn a_walk_kept_outside_a_ground_reaches_no_tile_of_it() {
    let (city, mut asks) = (city(), TasksAsk::new());
    let now = city.now();
    let home = now.map.home_tile_rect().position;
    let held = &mut asks.neighbors_walks[1];
    let open = held.lay(now, home, &[]).to_vec();
    let far = now
        .tiles_of_type(TileType::Sidewalk)
        .iter()
        .copied()
        .find(|&tile| now.map.distance_at(&open, tile) > 20)
        .expect("a sidewalk away from home");
    let ground = CellRect::new(far.x, far.y, 1, 1);
    let outside = held.outside(now, ground, &[]);
    assert_eq!(now.map.distance_at(outside, far), -1);
}
