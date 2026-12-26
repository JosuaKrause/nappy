//! The places at the curbs: where the rows stand, who gets which, the room they leave her, and where a light holds them.

use super::Curbs;
use crate::walkers::curb_ground::{CurbGround, CurbGrounds};
use crate::walkers::curb_wait::APART;
use crate::walkers::tests::{bare_streets, streets_with};
use base::{Cell, crowd_numbers};
use facts::{CityMap, CityNow, CrowdLanes, Today, TrafficSignals};
use ports::{Curb, CurbLines, CurbPlace, WalkerId};
use std::rc::Rc;

/// Her width, and how far from their middle somebody of the crowd is in the way, in px.
const HER: f64 = 28.0;
const THEIRS: f64 = 7.0;
const STREET: i64 = 2;
const ROAD: i64 = 3;

fn curb(map: &CityMap, runs_up: bool) -> Curb {
    Curb {
        runs_up,
        road: ROAD,
        street: STREET,
        forward: true,
        first_lane: CurbGrounds::new(map).along(runs_up).first_lane(0),
    }
}

/// The places of so many who come one after another to the same file, each from `within` px before the curb.
fn taken(curbs: &mut Curbs, at: Curb, how_many: u32, within: f64) -> Vec<CurbPlace> {
    (1..=how_many)
        .map(|who| {
            curbs
                .take(WalkerId(who), at, 0, within)
                .expect("there is room")
        })
        .collect()
}

#[test]
fn the_first_ones_stand_beside_each_other_at_the_curb_and_the_next_behind_them() {
    let map = bare_streets();
    let grounds = Rc::new(CurbGrounds::new(&map));
    for runs_up in [false, true] {
        let mut curbs = Curbs::new(&map, &grounds);
        let at = curb(&map, runs_up);
        let corner = grounds.along(runs_up).corner_px();
        let places = taken(&mut curbs, at, 4, corner);
        let stops: Vec<f64> = places
            .iter()
            .map(|place| curbs.stops_before(at, *place))
            .collect();
        assert_eq!((places[0].file, places[1].file), (0, 1));
        assert_eq!(stops[0], stops[1]);
        assert_eq!(stops[2], stops[3]);
        assert!(stops[2] > stops[0] && stops[0] > 0.0);
    }
}

#[test]
fn she_has_room_between_those_who_wait_and_behind_them() {
    let map = bare_streets();
    let grounds = Rc::new(CurbGrounds::new(&map));
    for runs_up in [false, true] {
        let ground = grounds.along(runs_up);
        for sidewalk in [0, 1] {
            let apart = ground.line(STREET, sidewalk, 1) - ground.line(STREET, sidewalk, 0);
            assert!(
                apart - 2.0 * (THEIRS + APART) >= HER,
                "she goes through between two, {apart} px from one line to the other"
            );
        }
        // Along the street they stand beside, whoever walks in a lane of its sidewalk or down its middle passes them
        // and touches nobody. Such a street has the narrower sidewalk where it runs across: a px less between the lines.
        let crossed = map.lattice().cross_streets(runs_up);
        let low = crossed.middle_px(ROAD) - crossed.road_px() * 0.5;
        let lanes = crossed.sidewalk_lanes();
        let line = |lane| low - CrowdLanes::walker_lane_center(crossed, ROAD, lane, lanes);
        let (by_the_wall, by_the_curb) = (line(lanes[0]), line(lanes[1]));
        let passers = [by_the_wall, by_the_curb, (by_the_wall + by_the_curb) * 0.5];
        for off in passers {
            for row in 0..CurbGround::CORNER_ROWS {
                let stands = Curbs::row_stops_before(ground, row);
                assert!(
                    (stands - off).abs()
                        >= crowd_numbers::BUMP_RADIUS - f64::from(u8::from(runs_up)) * 2.0,
                    "somebody {off} px from the curb passes {} px from one who stands",
                    (stands - off).abs()
                );
            }
        }
        // With the corner full, the next ones stand off it, and leave the other street's sidewalk free.
        let mut curbs = Curbs::new(&map, &grounds);
        let at = curb(&map, runs_up);
        taken(&mut curbs, at, 4, ground.corner_px());
        let fifth = curbs
            .take(WalkerId(5), at, 0, curbs.reach(at))
            .expect("behind the corner");
        assert!(curbs.stops_before(at, fifth) - THEIRS >= ground.corner_px());
    }
}

#[test]
fn a_place_is_given_back_by_who_holds_it_and_by_the_days_end() {
    let map = bare_streets();
    let grounds = Rc::new(CurbGrounds::new(&map));
    let mut curbs = Curbs::new(&map, &grounds);
    let at = curb(&map, false);
    let corner = grounds.along(false).corner_px();
    curbs.take(WalkerId(7), at, 0, corner);
    assert!(curbs.has_somebody_in(at, 0) && !curbs.has_somebody_in(at, 1));
    assert!(!curbs.has_somebody_in(curb(&map, true), 0), "another curb");
    curbs.give_back(WalkerId(8));
    assert!(curbs.has_somebody_in(at, 0));
    curbs.give_back(WalkerId(7));
    assert!(!curbs.has_somebody_in(at, 0));
    curbs.take(WalkerId(7), at, 0, corner);
    curbs.empty();
    assert!(!curbs.has_somebody_in(at, 0));
    assert_eq!(
        curbs.take(WalkerId(9), at, 0, corner),
        Some(CurbPlace { row: 0, file: 0 })
    );
}

/// Red is for who crosses the main road, while the light for people on foot there is not open and the lights have power.
#[test]
fn red_is_only_where_a_light_decides() {
    const MAIN: i64 = 4;
    let map = streets_with(|draft| draft.lay_main_road(MAIN));
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let grounds = Rc::new(CurbGrounds::new(&map));
    let mut curbs = Curbs::new(&map, &grounds);
    let mut lights = TrafficSignals::new(&map);
    let junction = Cell::new(MAIN as i32, 2);
    let mut seen = [false; 2];
    for _ in 0..1200 {
        lights.advance(0.1);
        curbs.a_step_goes_by(city, &lights);
        let is_red = curbs.is_red(junction, true);
        assert_eq!(is_red, !lights.walk_is_open(junction));
        seen[usize::from(is_red)] = true;
        assert!(!curbs.is_red(Cell::new(MAIN as i32 + 1, 2), true));
        assert!(
            !curbs.is_red(junction, false),
            "not over the street beside it"
        );
    }
    assert_eq!(seen, [true; 2], "the case needs both");
    lights.use_power(false);
    curbs.a_step_goes_by(city, &lights);
    assert!(!curbs.is_red(junction, true), "with the power out");
}
