use crate::testing::{Stage, door_tile, station_tile, town, town_with};
use base::{Cell, Vec2};
use facts::{BodyOwner, WorldMap};
use ports::{EventWord, SendAsk};

const TILE: f64 = 32.0;

/// A stage on day 1 with the run of seed 7, her street's two ways this long.
fn morning(east: u32, west: u32) -> Stage {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    stage.builds.east = east;
    stage.builds.west = west;
    stage
}

fn send(stage: &mut Stage, day: i64) {
    stage.lend(|around, beside| {
        let mut chance = around.run.day_rng(day, "happenings");
        super::send_to_work(&mut chance, around, beside.sender);
    });
}

fn door(stage: &Stage) -> Vec2 {
    stage.city.map.doorstep_world_position()
}

#[test]
fn he_comes_out_beside_her_and_walks_to_the_station_door_where_he_goes_in() {
    let mut stage = morning(20, 3);
    send(&mut stage, 1);
    let [(id, spawn)] = &stage.events.spawned[..] else {
        panic!("one is sent: {:?}", stage.events.spawned.len());
    };
    assert_eq!(spawn.row.id(), "neighbor");
    // A tile and a half along the way with more room.
    assert_eq!(spawn.at, door(&stage) + Vec2::new(1.5 * TILE, 0.0));
    assert_eq!(spawn.route[0], spawn.at);
    assert_eq!(spawn.facing, Vec2::RIGHT, "east, until he walks");
    let end = stage.city.map.lattice().up();
    let last = *spawn.route.last().expect("a way");
    let station = station_tile(&crate::testing::lattice());
    let last_tile = stage.city.world_to_tile(last);
    assert!(
        last_tile.y == station.y && (last_tile.x == station.x || last_tile.x == station.x + 1),
        "ends on the door's ground: {last_tile:?} of {end:?}"
    );
    let told = stage
        .events
        .told
        .iter()
        .map(|(who, word)| (who, matches!(word, EventWord::GoInAt(_))));
    assert_eq!(told.collect::<Vec<_>>(), [(id, true)]);
    let said = stage.said();
    assert!(
        said.iter()
            .any(|line| line.starts_with("the neighbor leaves for work, ")
                && line.ends_with(" tiles of walk to the station door")),
        "{said:?}"
    );
}

#[test]
fn he_goes_west_where_that_way_has_more_room() {
    let mut stage = morning(3, 20);
    send(&mut stage, 1);
    assert_eq!(
        stage.events.spawned[0].1.at,
        door(&stage) - Vec2::new(1.5 * TILE, 0.0)
    );
}

#[test]
fn a_coin_decides_only_where_both_ways_have_a_whole_period_of_room() {
    let lattice = crate::testing::lattice();
    let period = u32::try_from(lattice.up().period()).expect("a period");
    let mut ways = [0, 0];
    for seed in 0..40 {
        let mut stage = Stage::on(town());
        stage.run.start_run(seed);
        stage.builds.east = period;
        stage.builds.west = period;
        send(&mut stage, 1);
        ways[usize::from(stage.events.spawned[0].1.at.x() < door(&stage).x())] += 1;
    }
    assert!(ways[0] > 5 && ways[1] > 5, "both sides come: {ways:?}");
    // One tile short of a period on either side, and the side with more room is taken without a draw.
    for seed in 0..20 {
        let mut stage = morning(period, period - 1);
        stage.run.start_run(seed);
        let mut drawn = stage.run.day_rng(1, "happenings");
        let first = drawn.state();
        stage.lend(|around, beside| super::send_to_work(&mut drawn, around, beside.sender));
        assert_eq!(drawn.state(), first, "no draw");
        assert!(stage.events.spawned[0].1.at.x() > door(&stage).x());
    }
}

#[test]
fn the_ground_along_his_street_is_drawn_every_eighth_tile_until_it_is_shut_to_him() {
    let mut stage = morning(20, 3);
    send(&mut stage, 1);
    let below = stage.city.world_to_tile(door(&stage));
    let at = |tiles: i32| stage.city.tile_to_world(below + Cell::new(tiles, 0));
    let asked: Vec<(Vec2, f64)> = (stage.sender.asked.iter())
        .map(|ask| match ask {
            SendAsk::TheGroundRound(at, reach) => (*at, *reach),
            other => panic!("only the ground is asked: {other:?}"),
        })
        .collect();
    assert_eq!(asked, [(at(1), 320.0), (at(9), 320.0), (at(17), 320.0)]);
    // A body nine tiles along stops the drawing there.
    let mut stage = morning(20, 3);
    let shut = below + Cell::new(9, 0);
    stage
        .city
        .today
        .obstruct_tiles(BodyOwner::Garbage(1), &[shut], false);
    send(&mut stage, 1);
    assert_eq!(
        stage.sender.asked.len(),
        2,
        "the tile that stops it was drawn first"
    );
}

#[test]
fn a_city_with_no_station_sends_nobody_and_draws_nothing() {
    let mut stage = Stage::on(town_with(|_, _| {}));
    stage.run.start_run(7);
    send(&mut stage, 1);
    assert!(stage.events.spawned.is_empty() && stage.sender.asked.is_empty());
}

#[test]
fn where_no_way_reaches_the_station_he_walks_as_far_as_the_ground_goes() {
    let mut stage = morning(20, 3);
    let lattice = crate::testing::lattice();
    let door = door_tile(&lattice);
    // A wall of bodies across the whole town between the two streets.
    let station = station_tile(&lattice);
    let wall: Vec<Cell> = (0..stage.city.map.size_in_tiles().x)
        .map(|x| Cell::new(x, station.y + 8))
        .collect();
    assert!(wall[0].y > station.y && wall[0].y < door.y);
    stage
        .city
        .today
        .obstruct_tiles(BodyOwner::Garbage(1), &wall, false);
    send(&mut stage, 1);
    assert_eq!(stage.events.spawned.len(), 1);
    let told = stage
        .events
        .told
        .iter()
        .map(|(who, word)| (*who, matches!(word, EventWord::GoInAt(_))));
    let him = stage.events.spawned[0].0;
    assert_eq!(
        told.collect::<Vec<_>>(),
        [(him, true)],
        "told to go in still"
    );
    let said = stage.said();
    assert!(
        said.iter()
            .any(|line| line.ends_with("ending short of the station door")),
        "{said:?}"
    );
}

#[test]
fn of_two_ways_with_the_same_room_he_takes_the_eastern() {
    let mut stage = morning(9, 9);
    send(&mut stage, 1);
    assert!(stage.events.spawned[0].1.at.x() > door(&stage).x());
}

#[test]
fn shut_in_at_his_door_he_does_not_leave() {
    let mut stage = morning(20, 3);
    let size = stage.city.map.size_in_tiles();
    let all: Vec<Cell> = (0..size.y)
        .flat_map(|y| (0..size.x).map(move |x| Cell::new(x, y)))
        .collect();
    stage
        .city
        .today
        .obstruct_tiles(BodyOwner::Garbage(1), &all, false);
    send(&mut stage, 1);
    assert!(stage.events.spawned.is_empty());
}

#[test]
fn the_walk_he_is_said_to_have_counts_every_way_it_turns() {
    let mut stage = morning(20, 3);
    send(&mut stage, 1);
    let route = stage.events.spawned[0].1.route.clone();
    let travel = stage.city.map.ground_rule().travel();
    let across = travel.length(Vec2::new(route[route.len() - 1].x() - route[0].x(), 0.0));
    let up = travel.length(Vec2::new(0.0, route[route.len() - 1].y() - route[0].y()));
    let line = stage.said().pop().expect("a line");
    let words = line.split(", ").nth(1).expect("the tiles");
    let tiles: f64 = words
        .split(' ')
        .next()
        .expect("a number")
        .parse()
        .expect("tiles");
    let walk = tiles * stage.city.map.mean_tile_of_walk();
    assert!(
        walk > across + up * 0.5,
        "{walk} of {across} across and {up} up"
    );
}

#[test]
fn the_coin_takes_him_west_on_its_low_half() {
    let lattice = crate::testing::lattice();
    let period = u32::try_from(lattice.up().period()).expect("a period");
    for seed in 0..12 {
        let mut stage = morning(period, period);
        stage.run.start_run(seed);
        let is_low = stage.run.day_rng(1, "happenings").randf() < 0.5;
        send(&mut stage, 1);
        let went_west = stage.events.spawned[0].1.at.x() < door(&stage).x();
        assert_eq!(went_west, is_low, "seed {seed}");
    }
}

#[test]
fn he_walks_as_somebody_on_foot_whom_a_shut_sidewalk_stops() {
    let mut stage = morning(20, 3);
    let below = stage.city.world_to_tile(door(&stage));
    let shut = below + Cell::new(9, 0);
    stage.city.today.seal_soft_tile(shut);
    send(&mut stage, 1);
    assert_eq!(stage.sender.asked.len(), 2, "no further than the seal");
    let route = stage.events.spawned[0].1.route.clone();
    let through = route.windows(2).any(|leg| {
        let (from, to) = (
            stage.city.world_to_tile(leg[0]),
            stage.city.world_to_tile(leg[1]),
        );
        let between = |a: i32, at: i32, b: i32| a.min(b) <= at && at <= a.max(b);
        between(from.x, shut.x, to.x) && between(from.y, shut.y, to.y)
    });
    assert!(!through, "and his way goes round it: {route:?}");
}
