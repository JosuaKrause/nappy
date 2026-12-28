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
