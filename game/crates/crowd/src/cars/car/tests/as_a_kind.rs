//! What a car answers about itself as a body of the crowd: how it is drawn, where it may be, what it keeps.

use super::lent::{Lent, Pocket, Round};
use super::*;
use crate::cars::tests::{bare_streets, drawn_streets, streets_with_a_main_road};
use base::crowd_numbers::{CAR_HORIZONTAL, CAR_VERTICAL};
use facts::{BodyOwner, map::city_map::PrecinctSpan};
use ports::{CrowdSeen, LaneBody, PastHerAnswer, RoadBefore};

fn knows(car: &Car) -> String {
    format!(
        "{} {} {} {} {} {} {} {:?} {} {} {} {:?} {} {:?} {} {:?} {} {}",
        car.turn.is_some(),
        car.run_up_grew,
        car.turn_is_news,
        car.waited_to_turn,
        car.nowhere_to_turn,
        car.speeding_up,
        car.her.is_some(),
        car.past_her,
        car.stopped_for_her,
        car.has_only_begun,
        car.stood_for_her,
        car.berth,
        car.over_for_her,
        car.before_people,
        car.has_stood,
        car.stood_at,
        car.is_free_but_for_people,
        car.is_at_red,
    )
}

fn nothing() -> String {
    format!(
        "false 0 false 0 false false false {:?} false false 0 {:?} 0 {:?} 0 None false false",
        PastHerAnswer::NOTHING,
        Berth::default(),
        RoadBefore::EMPTY,
    )
}

#[test]
fn a_new_car_and_one_that_comes_in_anew_know_of_nothing() {
    let mut car = car();
    assert_eq!(knows(&car), nothing());
    let turn = car.sizes.streets.lays().about_face(
        its_lane_of(&lane(true, 700.0, 1.0)),
        700.0,
        800.0,
        None,
    );
    car.turn = Some(turn);
    (car.run_up_grew, car.turn_is_news) = (1.0, true);
    (car.speeding_up, car.stopped_for_her, car.has_only_begun) = (true, true, true);
    car.her = Some(SheIs {
        ground: HerGround::new(Vec2::ZERO),
        going: Vec2::ZERO,
    });
    car.past_her.pace = 1.0;
    (car.stood_for_her, car.over_for_her, car.has_stood) = (1.0, 1.0, 1.0);
    (car.before_people.room, car.is_free_but_for_people) = (1.0, true);
    let mut body = Lent::new(lane(true, 700.0, 1.0));
    let mut round = Round::new(bare_streets());
    round.with(|streets| car.on_recycled(&mut body, streets));
    assert_eq!(knows(&car), nothing());
}

fn its_lane_of(lane: &LaneNow) -> LaneOfATurn {
    LaneOfATurn {
        runs_up: lane.runs_up,
        corridor: lane.corridor,
        lane: lane.lane,
        direction: lane.direction,
    }
}

#[test]
fn it_is_drawn_and_measured_by_the_way_its_street_runs() {
    let mut car = car();
    let sizes = car.sizes.clone();
    let footprint = sizes.streets.car;
    for runs_up in [false, true] {
        car.run_along(runs_up);
        assert_eq!(car.nose(), footprint.half_length(runs_up));
        assert_eq!(car.stride_length(), 2.0 * footprint.half_length(runs_up));
        assert_eq!(car.shape(), footprint.shape(runs_up));
        assert_eq!(car.mover(), Mover::in_a_lane(runs_up, Mover::CLOSED));
        assert_eq!(car.picture_reach(runs_up), sizes.picture_reach.at(runs_up));
        let lane = lane(runs_up, 700.0, 1.0);
        let street = sizes.street(runs_up);
        let map = bare_streets();
        let today = Today::new(&map);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        assert_eq!(car.lane_offsets(city, &lane, 0), street.road_lanes());
        assert_eq!(car.placement_problem(city, &lane), None);
        let wrong = LaneNow {
            direction: -1.0,
            ..lane.clone()
        };
        assert!(car.placement_problem(city, &wrong).is_some());
        let off = LaneNow {
            center: 0.0,
            ..lane.clone()
        };
        assert_eq!(car.lane_center_here(city, &off), lane.center);
    }
    let (across, up) = (sizes.picture_reach.at(false), sizes.picture_reach.at(true));
    assert_ne!(across, up, "or the two ways are not told apart here");
    assert_eq!(car.clear_ground_kind(true), CAR_VERTICAL);
    assert_eq!(car.clear_ground_kind(false), CAR_HORIZONTAL);
    assert_eq!(car.speeds(), (tuning::CAR_SPEED.x(), tuning::CAR_SPEED.y()));
    assert_eq!(car.coats(), palette::CAR_PAINT);
    assert_eq!(car.acts_within_tiles(), u32::MAX);
    assert!(car.scans_from_its_lane());
}

fn seen() -> CrowdSeen {
    CrowdSeen {
        id: Lent::new(lane(true, 700.0, 1.0)).id(),
        place: Vec2::ZERO,
        place_before: Vec2::ZERO,
        heading: Vec2::RIGHT,
        velocity: Vec2::ZERO,
        way: 0,
        is_shown: true,
        dress: 0,
        coat: palette::CAR_PAINT[0],
        travelled: 0.0,
        covered_last_step: 0.0,
        is_standing: false,
        stands: Default::default(),
        burst: Default::default(),
        caret: None,
    }
}

/// Its wheels roll by what it covers, round and round, and it is drawn the way it goes.
#[test]
fn its_picture_rolls_and_turns_as_it_goes() {
    let mut car = car();
    let mut seen = seen();
    car.come_in_anew(&mut seen, 7);
    assert_eq!(seen.dress, 7);
    seen.travelled = rolling_wheels::CYCLE - 1.0;
    car.go_on_in_its_picture(&mut seen, Vec2::new(0.0, 3.0), true);
    assert!((seen.travelled - 2.0).abs() < 1e-9, "{}", seen.travelled);
    assert_eq!(seen.covered_last_step, 3.0);
    for (velocity, was) in [
        (Vec2::new(100.0, 0.0), 0),
        (Vec2::new(0.0, -100.0), 0),
        (Vec2::new(0.0, 20.0), 0),
        (Vec2::new(0.0, 3.0), 5),
    ] {
        (seen.velocity, seen.way) = (velocity, was);
        car.face_in_its_picture(&mut seen, &lane(true, 700.0, 1.0), true);
        let way = eight_direction::update(i64::from(was), velocity, IDLE_SPEED);
        assert_eq!(i64::from(seen.way), way, "{velocity:?}");
    }
}

/// Never a street, closed, or obstructed in its own lane: a car goes over none of it, and only the main
/// road goes on past the map's edge.
#[test]
fn it_goes_over_no_ground_that_is_shut() {
    let mut car = car();
    let drawn = bare_streets();
    let grid = drawn.lattice().grid();
    for runs_up in [false, true] {
        car.run_along(runs_up);
        let lane = lane(runs_up, 700.0, 1.0);
        let road = grid.tile_at(lane.place);
        let walk = grid.tile_at(world(runs_up, 700.0, lane.center + 80.0));
        let size = drawn.lattice().map_tiles();
        let end = if runs_up { size.y } else { size.x };
        let tile_at = |along: i32| {
            if runs_up {
                Cell::new(road.x, along)
            } else {
                Cell::new(along, road.y)
            }
        };
        for (map, is_main) in [(bare_streets(), false), (streets_with_a_main_road(3), true)] {
            let today = Today::new(&map);
            let city = CityNow {
                map: &map,
                today: &today,
            };
            let goes = |tile| !car.cannot_go_on(city, &lane, runs_up, tile);
            assert!(goes(road) && car.may_stand_on(city, &lane, road));
            assert!(car.may_be_placed_on(city, &lane, road));
            assert_eq!(goes(walk), car.may_stand_on(city, &lane, walk));
            let leaves = is_main && runs_up;
            for past in [-1, end] {
                assert_eq!(goes(tile_at(past)), leaves, "{runs_up} {is_main} {past}");
                let off = car.may_stand_off_the_map(city, &lane, tile_at(past));
                let is_up = if runs_up { off } else { !off };
                assert_eq!(off && is_up, leaves);
            }
            let beside = if runs_up {
                Cell::new(-1, road.y)
            } else {
                Cell::new(road.x, -1)
            };
            assert!(!goes(beside));
            assert!(goes(tile_at(0)) && goes(tile_at(end - 1)));
        }
        let map = bare_streets();
        let mut today = Today::new(&map);
        today.obstruct_tiles(BodyOwner::Garbage(0), &[road], false);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        assert!(car.cannot_go_on(city, &lane, runs_up, road));
        assert!(!car.may_stand_on(city, &lane, road));
    }
    // A street given to people on foot is no street of a car's.
    for runs_up in [false, true] {
        car.run_along(runs_up);
        let mut draft = drawn_streets();
        draft.add_precinct(PrecinctSpan {
            runs_up,
            corridor: 3,
            from_block: 0,
            to_block: 10,
        });
        let map = draft.finish();
        let today = Today::new(&map);
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let lane = lane(runs_up, 700.0, 1.0);
        let in_it = map.lattice().grid().tile_at(lane.place);
        assert!(!car.may_be_placed_on(city, &lane, in_it));
        assert!(car.cannot_go_on(city, &lane, runs_up, in_it));
    }
}

#[test]
fn a_pocket_holds_it_where_it_is() {
    let car = car();
    let lane = lane(true, 700.0, 1.0);
    let moving = Vec2::new(3.0, 4.0);
    for (may, holds, is_in) in [
        (true, true, true),
        (true, false, false),
        (false, true, false),
    ] {
        let mut round = Round::new(bare_streets());
        round.pocket = Pocket { may, holds };
        round.with(|streets| {
            assert_eq!(car.is_in_a_pocket(&lane, streets), is_in);
            let paced = car.paced_velocity(&lane, streets, moving);
            assert_eq!(paced, if is_in { Vec2::ZERO } else { moving });
        });
    }
}

/// It comes in at an end of its street on the lane that goes on into the city, and is put down behind whoever is there.
#[test]
fn it_takes_its_lane_and_its_place_in_the_books() {
    let mut car = car();
    car.run_along(true);
    let lane = lane(true, 700.0, -1.0);
    let mut body = Lent::new(lane.clone());
    let mut round = Round::new(bare_streets());
    round.with(|streets| assert!(car.has_room_here(&body, streets)));
    round.with(|streets| car.claim_the_road_here(&body, streets));
    assert_eq!(round.traffic.claimed, [(lane_key(&lane), -700.0)]);
    round.with(|streets| assert!(!car.has_room_here(&body, streets)));
    round.with(|streets| car.hold_the_box_here(&body, streets));
    assert!(round.traffic.boxes.is_empty(), "it holds none");
    body.box_held = Some((Cell::new(3, 3), 1, false));
    round.with(|streets| car.hold_the_box_here(&body, streets));
    assert_eq!(round.traffic.boxes, [(Cell::new(3, 3), 1)]);
    round.with(|streets| assert!(car.is_clear_of_crossing_traffic(&body, streets)));
    round.traffic.boxes = vec![(Cell::new(3, 3), 2)];
    round.with(|streets| assert!(!car.is_clear_of_crossing_traffic(&body, streets)));
    let (least, most) = car.speeds();
    let speed = body.draws.clone().randf_range(least, most);
    round.with(|streets| assert!(car.enter_at_an_end(&mut body, streets, 0)));
    let onto = CrowdLanes::road_lane(car.sizes.street(true), -1.0);
    assert_eq!(body.entered, Some((onto, speed)));
    round.with(|streets| car.on_turned_round(&mut body, streets));
    let center = CrowdLanes::lane_center(car.sizes.street(true), 3, onto);
    assert_eq!(body.stepped_over, Some((onto, center)));
    assert_eq!(round.traffic.claimed.len(), 2);
}

#[test]
fn what_it_is_told_is_what_it_answers() {
    let mut car = car();
    let told = PastHerAnswer {
        pace: 3.0,
        ..PastHerAnswer::NOTHING
    };
    car.be_told_of_her(told);
    assert_eq!(car.past_her(), told);
    car.be_told_of_the_people(RoadBefore {
        room: 1.0,
        waits_before_the_junction: true,
    });
    assert!(car.waits_for_people());
    car.has_stood = 2.5;
    assert_eq!(car.has_stood(), 2.5);
    car.be_told_of_the_junction(false, true);
    car.has_stood = STANDS_FOR_PEOPLE;
    assert!(!car.has_its_turn());
    car.nowhere_to_turn = true;
    assert!(car.has_nowhere_to_turn());
    assert_eq!(car.heading_in_the_arc(), Vec2::ZERO);
    assert_eq!(car.pace_seen_in_the_arc(), 1.0);
    car.berth.over = 2.0;
    car.forget_the_detour();
    assert_eq!(car.berth, Berth::begin_at(0.0));
}
