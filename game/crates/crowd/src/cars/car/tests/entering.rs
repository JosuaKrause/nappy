//! Where a car comes in, where it is gone, and where it is put so that it shuts nobody in.

use super::lent::{Lent, Round};
use super::*;
use crate::cars::tests::{bare_streets, streets_with_a_main_road};
use base::crowd_numbers::{box_near_edge, braking_distance, has_room_past_a_box, stop_line};
use base::vehicle_footprint::CROWD_CAR_LONG;
use facts::{BodyOwner, Today};
use rows::city_edge_sizes::{BRIDGE_DECK_PX, DARK_FROM_PX, ROOF_PX};

fn car_up() -> Car {
    let mut car = car();
    car.run_along(true);
    car
}

/// Into the tunnel until it is in the dark, along the bridge as far as its deck carries it, and in from where nobody sees
/// it come.
#[test]
fn the_main_roads_ends_are_the_tunnels_dark_and_the_bridges_deck() {
    let car = car_up();
    let map = streets_with_a_main_road(3);
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let long = CROWD_CAR_LONG * tuning::PICTURES_UP_THE_SCREEN;
    let tunnel = DARK_FROM_PX + long * 0.5;
    let bridge = BRIDGE_DECK_PX - long;
    let deep = city.map.outside_depth() as f64 * 32.0;
    let under_the_roof = deep.min(ROOF_PX) - car.nose();
    assert!(deep != 32.0 && tunnel != bridge);
    assert_eq!(car.main_road_room(city, true), bridge);
    assert_eq!(car.main_road_room(city, false), under_the_roof);
    let limit = city.world_size().y();
    let from_the_foot = limit
        + tuning::VIEW_HALF_EXTENT.y()
        + tuning::CAMERA_LOOK_AHEAD
        + tuning::CAMERA_LEAD_GROWS_DOWN
        + long
        + 24.0;
    let entry = |at: f64, way: f64| car.hidden_entry(city, &lane(true, at, way));
    for (at, way, goes_to) in [
        (-5.0, 1.0, Some(-tunnel)),
        (-3000.0, 1.0, Some(-3000.0)),
        (limit + 5.0, 1.0, None),
        (limit + 5.0, -1.0, Some(from_the_foot)),
        (limit + 3000.0, -1.0, Some(limit + 3000.0)),
        (-5.0, -1.0, None),
    ] {
        assert_eq!(entry(at, way), goes_to, "{at} {way}");
    }
    for (way, north) in [(1.0, under_the_roof), (-1.0, tunnel)] {
        let is_past = |at: f64| car.is_past_the_edge(city, &lane(true, at, way), limit);
        assert!(!is_past(-north + 0.5) && is_past(-north - 0.5), "{way}");
        assert!(!is_past(limit + bridge - 0.5) && is_past(limit + bridge + 0.5));
    }
}

/// It starts on either way, either lane of its road, going as that lane goes, at a speed of its own.
#[test]
fn it_starts_on_either_way_in_either_lane() {
    let mut car = car();
    let mut round = Round::new(streets_with_a_main_road(0));
    let mut body = Lent::new(lane(true, 700.0, 1.0));
    let mut up = 0;
    let mut lanes = [0; 2];
    let mut speeds = Vec::new();
    for _ in 0..600 {
        round.with(|streets| car.choose_one(&mut body, streets));
        let started = body.started.take().expect("it starts");
        let street = car.sizes.street(started.runs_up);
        let side = street
            .road_lanes()
            .iter()
            .position(|at| *at == started.lane);
        lanes[side.expect("a lane of the road")] += 1;
        assert_eq!(
            started.direction,
            CrowdLanes::road_direction(street, started.lane)
        );
        assert_eq!(car.runs_up, started.runs_up);
        speeds.push(started.speed);
        up += usize::from(started.runs_up);
    }
    assert!(
        up > 400 && up < 500,
        "{up}: the main road runs up, and weighs as it is busy"
    );
    assert!(lanes.iter().all(|taken| *taken > 200), "{lanes:?}");
    let (least, most) = car.speeds();
    assert!(speeds.iter().all(|speed| (least..=most).contains(speed)));
    let fastest = speeds.iter().copied().fold(0.0, f64::max);
    assert!(fastest > most - 2.0, "{fastest}");
}

/// A car ahead leaves it room past the box it holds, or not: the room is from its nose to the box's far side.
#[test]
fn it_looks_for_room_past_the_box_it_holds() {
    let car = car_up();
    let mut answers = [0; 2];
    for direction in [1.0, -1.0] {
        let junction = Cell::new(3, 4);
        let crossing = car.sizes.crossing(true);
        let middle = crossing.middle_px(4);
        let half = crossing.road_px() * 0.5;
        for short in [30.0, 90.0] {
            let along = middle - direction * (half + short);
            let lane = lane(true, along, direction);
            let mut body = Lent::new(lane.clone());
            let mut round = Round::new(bare_streets());
            round.with(|streets| assert!(car.can_leave_the_box_it_holds(&body, streets)));
            body.box_held = Some((junction, 1, false));
            round.with(|streets| assert!(car.can_leave_the_box_it_holds(&body, streets)));
            let far = box_near_edge(crossing, 4, -direction);
            let far_side = far * direction - along * direction - car.nose();
            for gap in (60..400).step_by(2).map(f64::from) {
                let ahead = (lane_key(&lane), queue_position(&lane) + gap);
                round.traffic.claimed = vec![ahead];
                let may = has_room_past_a_box(true, far_side, gap, 0.0);
                round.with(|streets| {
                    let found = car.can_leave_the_box_it_holds(&body, streets);
                    assert_eq!(found, may, "{direction} {short} {gap}");
                });
                answers[usize::from(may)] += 1;
            }
        }
    }
    assert!(answers.iter().all(|count| *count > 20), "{answers:?}");
}

/// Behind the last car is where it goes; and where it could not leave the box from there, or a crossing car holds the
/// box, short of the line it could stand at. Never forward, and never onto ground it could not have driven onto.
#[test]
fn it_is_put_behind_the_last_car_or_short_of_a_box_it_may_not_take() {
    for direction in [1.0, -1.0] {
        let car_of = car_up;
        let mut car = car_of();
        let junction = Cell::new(3, 4);
        let crossing = car.sizes.crossing(true).clone();
        let near = box_near_edge(&crossing, 4, direction);
        let along = near - direction * 20.0;
        let lane = lane(true, along, direction);
        let least = car.sizes.least_gap.at(true);
        let line = near * direction - car.nose() - braking_distance(lane.speed);
        let stands = stop_line(line, tuning::CAR_STOP_LINE_SPARE);
        assert!(stands < line);
        let mut body = Lent::new(lane.clone());
        body.box_held = Some((junction, 1, false));
        // Clear and free: it stays.
        let mut round = Round::new(bare_streets());
        round.with(|streets| car.go_behind_the_last(&mut body, streets));
        assert!(body.stood_along.is_empty());
        // Somebody crosses: short of the line.
        round.traffic.boxes = vec![(junction, 2)];
        round.with(|streets| car.go_behind_the_last(&mut body, streets));
        assert_eq!(body.stood_along, [stands * direction], "{direction}");
        // The last of its lane far ahead: it is not moved up to them.
        body.stood_along.clear();
        body.box_held = None;
        let ahead = (lane_key(&lane), queue_position(&lane) + 500.0);
        round.traffic.claimed = vec![ahead, (lane_key(&lane), queue_position(&lane) + 1.0)];
        round.traffic.claimed.remove(1);
        round.with(|streets| car.go_behind_the_last(&mut body, streets));
        assert!(body.stood_along.is_empty(), "it has room, and stays");
        // Its own place is taken and the ground behind the last is shut.
        let last = queue_position(&lane) - 5.0;
        round.traffic.claimed = vec![(lane_key(&lane), last)];
        let target = world(true, (last - least) * direction, lane.across());
        let tile = round.city().world_to_tile(target);
        round
            .today
            .obstruct_tiles(BodyOwner::Garbage(0), &[tile], false);
        round.with(|streets| car.go_behind_the_last(&mut body, streets));
        assert!(body.stood_along.is_empty(), "{:?}", body.stood_along);
    }
}

/// It is put down where the road before it takes a half turn, to the tile; and where the lane back is shut as near, not at
/// all.
#[test]
fn it_is_put_down_with_a_half_turns_tiles_before_it() {
    let mut car = car_up();
    for direction in [1.0, -1.0] {
        let needed = car.sizes.tiles_to_turn.at(true);
        let lane = lane(true, 1500.0, direction);
        let lookahead = i64::from(lane.lookahead_tiles);
        assert!(needed > 1 && needed < lookahead);
        let map = bare_streets();
        let grid = map.lattice().grid();
        let from = grid.tile_at(lane.place);
        let step = Cell::DOWN * if direction < 0.0 { -1 } else { 1 };
        for tiles in 1..=lookahead + 1 {
            let mut today = Today::new(&map);
            let shut = from + step * tiles as i32;
            today.obstruct_tiles(BodyOwner::Garbage(0), &[shut], false);
            let city = CityNow {
                map: &map,
                today: &today,
            };
            let may = tiles > needed;
            assert_eq!(car.can_come_away_from_here(city, &lane), may, "{tiles}");
        }
        // The other way shut too, a tile inside the half turn or past it.
        let street = car.sizes.street(true);
        let back = CrowdLanes::road_lane(street, -direction);
        let across = CrowdLanes::lane_center(street, 3, back);
        let behind = grid.tile_at(world(true, lane.along(), across));
        for (tiles, is_none) in [(needed, true), (needed + 1, false)] {
            let mut today = Today::new(&map);
            let shut = behind - step * tiles as i32;
            today.obstruct_tiles(BodyOwner::Garbage(0), &[shut], false);
            let city = CityNow {
                map: &map,
                today: &today,
            };
            assert_eq!(car.has_no_road_the_other_way(&lane, city), is_none);
        }
    }
    car.run_along(false);
}
