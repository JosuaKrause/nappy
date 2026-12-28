//! What a car decides of itself, from its lane as it is lent it; how it drives by that is held in `cars/tests/driving.rs`.

mod as_a_kind;
mod beside_her;
mod entering;
mod gives_way;
mod lent;
mod rules;
mod table;

use super::her::travel_speeding_up;
use super::*;
use crate::cars::tests::a_crosswalk::{across, line, streets};
use crate::cars::tests::{bare_streets, streets_with_a_main_road};
use base::StreetLattice;
use facts::{BodyOwner, Today};
use rows::PictureSizes;

fn car() -> Car {
    let sizes = CarSizes::new(&streets().lattice, &PictureSizes::default());
    Car::new(Rc::new(sizes))
}

/// A car in the third street, its middle at `along`, that goes `direction` at 100 px a second with a clear road.
fn lane(runs_up: bool, along: f64, direction: f64) -> LaneNow {
    let lattice = streets().lattice;
    let street = lattice.streets(runs_up);
    let offset = CrowdLanes::road_lane(street, direction);
    let center = CrowdLanes::lane_center(street, 3, offset);
    let lookahead_tiles = 7;
    LaneNow {
        place: world(runs_up, along, center),
        heading: world(runs_up, direction, 0.0),
        runs_up,
        corridor: 3,
        lane: offset,
        direction,
        center,
        off_its_line: 0.0,
        speed: 100.0,
        cruise: 150.0,
        junction: None,
        turn: None,
        run_up: 0.0,
        has_just_turned_in: false,
        lookahead: f64::from(lookahead_tiles) * 32.0,
        lookahead_tiles,
        blocked_in: None,
        gap_ahead: f64::INFINITY,
        leader_speed: 0.0,
        junction_hold: f64::INFINITY,
        gate_hold: f64::INFINITY,
        hut_ahead: None,
    }
}

#[test]
fn it_follows_by_the_room_past_the_gap_it_keeps_at_a_stand() {
    let (car, mut lane) = (car(), lane(false, 1000.0, 1.0));
    assert_eq!(car.following_speed(&lane), lane.cruise);
    let least = car.sizes.least_gap.at(false);
    for (gap, speed) in [(least - 5.0, 0.0), (least, 0.0), (least + 85.0, 100.0)] {
        lane.gap_ahead = gap;
        assert!((car.following_speed(&lane) - speed).abs() < 0.01, "{gap}");
    }
}

/// The road before it ends at the near edge of the tile that is shut, whichever way it goes, and it stops a half turn and
/// a little more short of that.
#[test]
fn it_stops_a_half_turn_short_of_what_shuts_its_street() {
    let moves = Moves::default();
    for runs_up in [false, true] {
        let mut car = car();
        car.run_along(runs_up);
        let crossing = car.sizes.crossing(runs_up).clone();
        let tile = crossing.coordinate_at(2000.0);
        for (direction, edge) in [(1.0, tile + 4), (-1.0, tile - 3)] {
            let mut lane = lane(runs_up, 2000.0, direction);
            assert_eq!(car.room_to_stop_in(&lane, &moves), f64::INFINITY);
            lane.blocked_in = Some(4);
            let road = (crossing.px_of(edge) - 2000.0).abs() - car.nose();
            let found = car.distance_to_the_blockage(&lane, &moves);
            assert!((found - road).abs() < 0.01, "{found} of {road}");
            let room = car.room_to_stop_in(&lane, &moves);
            let needs = car.sizes.half_turn.at(runs_up);
            assert!(room == 0.0 || room < road - needs, "{room}");
            lane.blocked_in = Some(7);
            let far = car.distance_to_the_blockage(&lane, &moves);
            let room = car.room_to_stop_in(&lane, &moves);
            assert!((far - room - needs - TURN_ROOM_MARGIN).abs() < 0.01 || room == 0.0);
        }
        // Whatever it can come away from has the half turn and its nose in it, in whole tiles.
        let tiles = car.sizes.tiles_to_turn.at(runs_up) as f64 * 32.0;
        assert!(tiles + 32.0 >= car.sizes.half_turn.at(runs_up) + car.nose());
    }
}

#[test]
fn it_has_the_turn_once_it_stood_its_time_with_nothing_but_people_before_it() {
    let mut car = car();
    car.has_stood = STANDS_FOR_PEOPLE;
    assert!(!car.has_its_turn());
    car.be_told_of_the_junction(true, false);
    assert!(car.has_its_turn());
    car.has_stood = STANDS_FOR_PEOPLE - 0.01;
    assert!(!car.has_its_turn());
}

#[test]
fn a_car_that_speeds_up_covers_what_its_speed_grows_by() {
    let half_a_second = travel_speeding_up(0.5, 0.0, 150.0);
    assert!((half_a_second - 18.75).abs() < 0.01, "{half_a_second}");
    let two_seconds = travel_speeding_up(2.0, 0.0, 150.0);
    assert!((two_seconds - (75.0 + 150.0)).abs() < 0.01, "{two_seconds}");
    assert_eq!(travel_speeding_up(2.0, 150.0, 150.0), 300.0);
}

fn she_at(car: &mut Car, place: Vec2) {
    car.her = Some(SheIs {
        ground: HerGround::new(place),
        going: Vec2::ZERO,
    });
}

/// `test_car_turns_round_beside_her.gd`: it asks where she stands before a half turn in the street, and waits before it.
#[test]
fn it_does_not_begin_a_half_turn_that_comes_over_her() {
    let mut car = car();
    car.run_along(true);
    let streets = streets();
    let at = line(&streets) - 300.0;
    let entry = crate::cars::tests::a_crosswalk::its_lane(&streets);
    let turn = streets.lays().about_face(entry, across(&streets), at, None);
    let mut lane = lane(true, at - 50.0, 1.0);
    lane.turn = Some(turn.now());
    lane.run_up = turn.entry_along() - lane.place.y();
    car.turn = Some(turn.clone());
    assert!(!car.would_turn_into_her(&turn), "she was never told of");
    let middle = turn.point_at(turn.length() * 0.5);
    for (place, is_in_the_way) in [
        (middle, true),
        (middle + Vec2::DOWN * 60.0, false),
        (middle + Vec2::DOWN * 400.0, false),
    ] {
        she_at(&mut car, place);
        assert_eq!(car.would_turn_into_her(&turn), is_in_the_way, "{place:?}");
        let room = car.room_to_turn_round_beside_her(&lane);
        let expected = if is_in_the_way {
            lane.run_up - 1.0
        } else {
            f64::INFINITY
        };
        assert_eq!(room, expected);
    }
}

/// On the main road alone it comes in from past the map's edge, out of the picture, and leaves it further out.
#[test]
fn the_main_road_alone_goes_on_past_the_edge() {
    let car = car();
    for (map, is_main) in [(bare_streets(), false), (streets_with_a_main_road(3), true)] {
        let today = Today::new(&map);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let limit = city.world_size().y();
        let entry = |at: f64, way: f64| car.hidden_entry(city, &lane(true, at, way));
        assert_eq!(entry(-5.0, 1.0).is_some(), is_main);
        assert_eq!(entry(5.0, 1.0), None);
        assert_eq!(entry(-5.0, -1.0), None);
        assert_eq!(entry(limit + 5.0, -1.0).is_some(), is_main);
        if is_main {
            assert!(entry(-5.0, 1.0).is_some_and(|at| at < -car.sizes.nose.at(true)));
            let seen = tuning::VIEW_HALF_EXTENT.y();
            assert!(entry(limit + 5.0, -1.0).is_some_and(|at| at > limit + seen));
        }
        let is_past = |at: f64, way: f64| car.is_past_the_edge(city, &lane(true, at, way), limit);
        assert!(!is_past(-31.0, -1.0) && !is_past(limit + 31.0, 1.0));
        assert_eq!(is_past(-33.0, -1.0), !is_main);
        assert_eq!(is_past(limit + 33.0, 1.0), !is_main);
        assert!(is_past(-2000.0, -1.0) && is_past(limit + 2000.0, 1.0));
    }
}

/// `test_car_before_a_shut_road.gd`: where a car may be put down before a road that is shut.
#[test]
fn it_is_put_down_only_where_a_half_turn_brings_it_away_again() {
    let mut car = car();
    let lattice: StreetLattice = streets().lattice;
    for runs_up in [false, true] {
        car.run_along(runs_up);
        let map = bare_streets();
        let mut today = Today::new(&map);
        let street = lattice.streets(runs_up);
        let shut = lattice.cross_streets(runs_up).end_px(4) + 8.5 * 32.0;
        let grid = map.lattice().grid();
        let tiles: Vec<Cell> = street
            .road_lanes()
            .iter()
            .map(|own| world(runs_up, shut, CrowdLanes::lane_center(street, 3, *own)))
            .map(|at| grid.tile_at(at))
            .collect();
        today.obstruct_tiles(BodyOwner::Garbage(0), &tiles, false);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let needs = car.sizes.half_turn.at(runs_up) + car.nose() + 16.0;
        for (spare, may) in [(-40.0, false), (100.0, true)] {
            let lane = lane(runs_up, shut - needs - spare, 1.0);
            assert_eq!(car.can_come_away_from_here(city, &lane), may, "{spare}");
        }
        let on_the_road = lane(runs_up, shut - 200.0, 1.0).place;
        let on_the_walk = on_the_road + world(runs_up, 0.0, street.road_px());
        assert!(Car::is_road(city, grid.tile_at(on_the_road)));
        assert!(!Car::is_road(city, grid.tile_at(on_the_walk)));
    }
}
