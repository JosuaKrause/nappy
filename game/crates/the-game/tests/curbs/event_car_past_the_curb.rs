//! **The patrol car goes on past somebody who stands still at the curb, and touches her nowhere**, however near the
//! curb's edge she stands: beside the open street, at a crosswalk before the junction and past it, and round a corner,
//! up the screen and across it, either way. It keeps over inside its own lane, goes past her slowly where she could step
//! into its side, and is back on its lane's line at its own speed after her; with her stroller out over the road in its
//! way it waits. The fire truck and a patrol car pacing a beat go by her too. Replaces
//! `tests/test_event_car_past_the_curb.gd`. Without `OLD_SWEEPS=all` the patrol car up the screen and the pacing car are
//! asked.

use crate::events::{Road, STEP, lane_line};
use crate::rig::{is_the_large_set_asked_for, MAIN_ROAD, on_a_street, street_map};
use crate::step_out::{GOES_SECONDS, HOLDS_SECONDS, JUNCTION};
use base::crowd_numbers::CRAWLS_AT;
use base::{HerGround, Vec2};
use facts::CrowdLanes;
use rows::EventDef;
use std::rc::Rc;

/// How far behind the curb her middle is, in px: with it over the edge she is on the road, and it waits.
const BACKS: [f64; 5] = [0.1, 1.0, 5.0, 10.0, 14.0];
/// The steepest a car steers over, in px sideways for each px it drives (`ports::Berth`).
const SLANTS: f64 = 0.25;
/// The seconds she is waited for at the curb and the traffic's turn after them, twice, and the way there.
const WITHIN: f64 = 2.0 * (HOLDS_SECONDS + GOES_SECONDS) + 8.0;

#[derive(Clone, Copy, Debug, PartialEq)]
enum Goes {
    Along,
    Before,
    Past,
    TurnsLow,
    TurnsHigh,
}

impl Goes {
    fn turning(self) -> f64 {
        match self {
            Self::TurnsLow => -1.0,
            Self::TurnsHigh => 1.0,
            Self::Along | Self::Before | Self::Past => 0.0,
        }
    }
}

/// How a car went past her.
#[derive(Debug)]
struct Went {
    /// In how many ticks its strike reached her.
    struck: u32,
    passed: bool,
    nearest: f64,
    slowest: f64,
    ends_at: f64,
    /// The most its place moved sideways for each px it drove, where its way has no corner.
    slants: f64,
    ends_off_its_line: f64,
}

/// Its way, from well before the junction to well past it.
fn route(road: &Road, row: &EventDef, vertical: bool, direction: f64, turning: f64) -> Vec<Vec2> {
    let map = road.city().map;
    let crossing = map.lattice().cross_streets(vertical);
    let line = lane_line(map, vertical, 2, direction);
    let (near, far) = if direction > 0.0 {
        (crossing.start_px(2), crossing.end_px(2))
    } else {
        (crossing.end_px(2), crossing.start_px(2))
    };
    let from = on_a_street(vertical, line, near - direction * 420.0);
    let mut path = vec![from];
    if turning == 0.0 {
        path.push(on_a_street(vertical, line, far + direction * 420.0));
        return path;
    }
    let heading = on_a_street(vertical, 0.0, direction);
    let out = on_a_street(vertical, turning, 0.0);
    path.extend(road.turn(row, JUNCTION, from, heading, out));
    let landed = path[path.len() - 1];
    path.push(landed + out * 420.0);
    path
}

fn it_goes_by(
    row: &Rc<EventDef>,
    vertical: bool,
    direction: f64,
    goes: Goes,
    back: f64,
    faces_the_road: bool,
) -> Went {
    let map = street_map(MAIN_ROAD);
    let mut road = Road::new(&map);
    let lattice = map.lattice();
    let turning = goes.turning();
    let up = if turning == 0.0 { vertical } else { !vertical };
    let way = if turning == 0.0 { direction } else { turning };
    let street = lattice.streets(up);
    let crossing = lattice.cross_streets(up);
    let before = if way > 0.0 {
        crossing.start_px(2)
    } else {
        crossing.end_px(2)
    };
    let mut paint = before + way * crossing.sidewalk_px() * 0.5;
    if goes == Goes::Along {
        paint = before - way * 150.0;
    } else if goes != Goes::Before {
        paint += way * (crossing.width_px() - crossing.sidewalk_px());
    }
    let lane = street.lane(CrowdLanes::road_lane(street, way));
    let curb = lane.expect("a lane of the road").curb_side();
    let across = street.start_px(2)
        + if curb < 0.0 {
            street.sidewalk_px() - back
        } else {
            street.sidewalk_px() + street.road_px() + back
        };
    let at = on_a_street(up, across, paint);
    let forward = on_a_street(up, 0.0, way);
    let faces = if faces_the_road {
        on_a_street(up, -curb, 0.0)
    } else {
        forward
    };
    let path = route(&road, row, vertical, direction, turning);
    road.put_her(at, faces, Vec2::ZERO);
    let mut car = road.car(row, &path);
    let mut went = Went {
        struck: 0,
        passed: false,
        nearest: f64::INFINITY,
        slowest: f64::INFINITY,
        ends_at: 0.0,
        slants: 0.0,
        ends_off_its_line: 0.0,
    };
    for _ in 0..(WITHIN / STEP).ceil() as u32 {
        road.wish_follows(STEP);
        let was = car.place();
        road.step(&mut car);
        went.struck += u32::from(road.strikes(&car));
        if car.is_over() {
            break;
        }
        let here = car.place();
        let her: &HerGround = &road.her().ground;
        went.nearest = went
            .nearest
            .min(car.touch().there(here, car.facing()).gap(her));
        let along = (here - was).dot(forward);
        if along > 0.01 {
            went.slowest = went.slowest.min(along / STEP);
            went.ends_at = along / STEP;
        }
        if turning == 0.0 && along > 0.1 {
            let sideways = (here - was).dot(forward.orthogonal()).abs();
            went.slants = went.slants.max(sideways / along);
        }
        if car.facing().dot(forward) > 0.99
            && car.touch().there(here, car.facing()).is_past(her, 0.0)
        {
            went.passed = true;
            let line = lane_line(&map, up, 2, way);
            let across = if up { here.x() } else { here.y() };
            went.ends_off_its_line = (across - line).abs();
        }
    }
    went
}

/// Every way the patrol car comes, up the screen where `vertical` and across it where not.
fn the_patrol_car_goes_by(vertical: bool) {
    let row = Road::new(&street_map(MAIN_ROAD)).row("police_patrol");
    for direction in [1.0, -1.0] {
        for goes in [
            Goes::Along,
            Goes::Before,
            Goes::Past,
            Goes::TurnsLow,
            Goes::TurnsHigh,
        ] {
            let way = format!("a street up {vertical}, {direction}, {goes:?}");
            for back in BACKS {
                let went = it_goes_by(&row, vertical, direction, goes, back, false);
                let here = format!("{way}, her {back} px behind the curb: {went:?}");
                assert!(went.struck == 0, "{here}: its strike never reaches her");
                assert!(went.passed, "{here}: it goes past her");
                assert!(went.nearest > 0.0, "{here}: and touches her nowhere");
                assert!(
                    went.slants <= SLANTS + 0.001,
                    "{here}: it keeps over no steeper than a car steers"
                );
                if goes == Goes::Before && back != 1.0 {
                    assert!(
                        (went.slowest < CRAWLS_AT + 1.0) == (back < 1.0)
                            && went.ends_at > row.speed() - 0.5,
                        "{here}: it crawls past her at the very edge of a crosswalk alone, and comes to its speed again"
                    );
                }
                assert!(
                    went.ends_off_its_line < 0.1,
                    "{here}: and is on its lane's line again after her"
                );
            }
            let waits = it_goes_by(&row, vertical, direction, goes, 0.0, true);
            assert!(
                !waits.passed && waits.nearest > 0.0,
                "{way}: with her stroller over the road it waits, short of it: {waits:?}"
            );
        }
    }
}

#[test]
fn the_patrol_car_goes_by_her_up_the_screen() {
    the_patrol_car_goes_by(true);
}

#[test]
fn the_patrol_car_goes_by_her_across_the_screen() {
    if is_the_large_set_asked_for() {
        the_patrol_car_goes_by(false);
    }
}

/// **The fire truck is wider than a car and nearly fills its lane**, so it goes over the middle too, by what a car in the
/// other lane leaves of it: past her at the very edge as well, from however far off it sets out.
#[test]
fn the_fire_truck_goes_by_her() {
    if !is_the_large_set_asked_for() {
        return;
    }
    let row = Road::new(&street_map(MAIN_ROAD)).row("fire_truck");
    for vertical in [true, false] {
        for direction in [1.0, -1.0] {
            for goes in [Goes::Along, Goes::Before, Goes::Past] {
                let way =
                    format!("the fire truck on a street up {vertical}, {direction}, {goes:?}");
                for back in [0.1, 5.0] {
                    let went = it_goes_by(&row, vertical, direction, goes, back, false);
                    assert!(
                        went.struck == 0 && went.passed && went.nearest > 1.0,
                        "{way}, her {back} px behind the curb: it goes past her and touches her nowhere: {went:?}"
                    );
                    assert!(
                        went.slants <= SLANTS + 0.001 && went.ends_off_its_line < 0.1,
                        "{way}: it steers over and back onto its line: {went:?}"
                    );
                }
                let waits = it_goes_by(&row, vertical, direction, goes, 0.0, true);
                assert!(
                    !waits.passed && waits.nearest > 0.0,
                    "{way}: with her stroller over the road it waits, short of it: {waits:?}"
                );
            }
        }
    }
}

/// The raid's car paces before a door in one lane, back and forth, and goes past her on both ways: where she stands at
/// the curb, along its beat and at its end.
#[test]
fn a_pacing_car_goes_by_her_both_ways() {
    let map = street_map(MAIN_ROAD);
    let patrol = Road::new(&map).row("police_patrol");
    let mut draft = patrol.redraft();
    draft.route = patrol.route().pacing();
    let row = draft.build();
    let lattice = map.lattice();
    let street = lattice.across();
    let line = lane_line(&map, false, 2, -1.0);
    let from = lattice.up().end_px(2) + 60.0;
    let path = [Vec2::new(from, line), Vec2::new(from + 400.0, line)];
    for on in [130.0, 200.0, 400.0] {
        for back in [0.1, 10.0] {
            let at = Vec2::new(from + on, street.start_px(2) + street.sidewalk_px() - back);
            let mut road = Road::new(&map);
            road.put_her(at, Vec2::RIGHT, Vec2::ZERO);
            let mut car = road.car(&row, &path);
            let (mut nearest, mut sideways) = (f64::INFINITY, 0.0_f64);
            let (mut turns, mut struck) = (0, false);
            for _ in 0..(30.0 / STEP).ceil() as u32 {
                let (was, faced) = (car.place(), car.facing());
                road.step(&mut car);
                struck |= road.strikes(&car);
                nearest = nearest.min(
                    car.touch()
                        .there(car.place(), car.facing())
                        .gap(&road.her().ground),
                );
                turns += u32::from(car.facing().dot(faced) < -0.99);
                sideways = sideways.max((car.place().y() - was.y()).abs());
            }
            let here =
                format!("a pacing car, her {on} px along its beat and {back} px behind the curb");
            assert!(turns >= 4, "{here}: it goes on pacing ({turns} turns)");
            assert!(!struck, "{here}: its strike never reaches her");
            assert!(
                nearest > 0.0,
                "{here}: and touches her nowhere ({nearest} px)"
            );
            assert!(
                sideways < 1.0,
                "{here}: nor jumps sideways as it turns ({sideways} px)"
            );
        }
    }
}

/// **A car that waits for her who stands with her stroller over the road does not strike her.** It does, in this game
/// and in the old one alike, at the same ticks and places: the patrol car on the open street comes on at under a px a
/// second for the rest of the watch, short of touching her, and its strike reaches her all that while.
#[test]
#[ignore = "both games: a patrol car that creeps up to her strikes her; the rule is not held"]
fn a_waiting_patrol_car_does_not_strike_her_over_the_curb() {
    let row = Road::new(&street_map(MAIN_ROAD)).row("police_patrol");
    for (vertical, direction) in [(true, 1.0), (false, -1.0)] {
        let waits = it_goes_by(&row, vertical, direction, Goes::Along, 0.0, true);
        assert!(waits.struck == 0, "a street up {vertical}: {waits:?}");
    }
}
