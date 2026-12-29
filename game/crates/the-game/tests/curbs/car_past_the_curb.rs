//! **Every car goes on past somebody who stands still at the curb of a crosswalk, and touches her nowhere**, however
//! near the curb's edge she stands: three cars in a row, on a street running up the screen and on one across it, straight
//! on before the junction and past it, and out of a turn. A car on its lane's line would touch her at the very edge, so
//! it keeps over toward the middle inside its lane; and it goes on past her though she could step into its side, since
//! she waits. With her stroller out over the road in its way it waits for her, for as long as she stands there.
//!
//! **And past somebody who runs up along the curb from behind it and stops there**: it slows for her before she is level
//! with it, and has to have come over by then, since a car that stands cannot steer. Replaces
//! `tests/test_car_past_the_curb.gd`.

use crate::rig::{MAIN_ROAD, Mother, Street, TICK, car_touch, lattice, on_a_street, street_map};
use crate::step_out::{GOES_SECONDS, Goes, HOLDS_SECONDS, JUNCTION};
use base::{Vec2, tuning};
use facts::CrowdLanes;
use ports::CarId;

/// How far behind the curb she stands, in px, and the ones asked again of the other ways a car comes.
const BACKS: [f64; 5] = [0.0, 1.0, 5.0, 10.0, 14.0];
const FEWER_BACKS: [f64; 2] = [1.0, 10.0];
const CARS: u32 = 3;
/// Each car's share of the time in all: the seconds she is waited for at the curb and the traffic's turn after them,
/// twice.
const EACH_WITHIN: f64 = 2.0 * (HOLDS_SECONDS + GOES_SECONDS);
/// How far behind the car she comes from, running along the curb, and how far behind the curb's edge she does.
const COMES_FROM_BEHIND: [f64; 3] = [50.0, 100.0, 150.0];
const RUNS_UP_AT: [f64; 2] = [1.0, 4.0];

/// How many of the cars had passed her when the time was up, and the nearest any came to her.
struct Went {
    past: u32,
    nearest: f64,
}

/// She stands `back` px behind the curb the cars pass her at, half way along the crosswalk, along the street or turned
/// to the road.
fn cars_go_by(vertical: bool, goes: Goes, back: f64, faces_the_road: bool) -> Went {
    let lattice = lattice();
    let turning = goes.turning();
    let direction = if turning == 0.0 { 1.0 } else { turning };
    let hers = if turning == 0.0 { vertical } else { !vertical };
    let street = lattice.streets(hers);
    let crossing = lattice.cross_streets(hers);
    let mut near = if direction > 0.0 {
        crossing.start_px(2)
    } else {
        crossing.end_px(2)
    };
    if goes != Goes::Before {
        near += direction * (crossing.width_px() - crossing.sidewalk_px());
    }
    let along = near + direction * crossing.sidewalk_px() * 0.5;
    let lane = street.lane(CrowdLanes::road_lane(street, direction));
    let curb_side = lane.expect("a lane of the road").curb_side();
    let across = street.start_px(2)
        + if curb_side < 0.0 {
            street.sidewalk_px() - back
        } else {
            street.sidewalk_px() + street.road_px() + back
        };
    let forward = on_a_street(hers, 0.0, direction);
    let over = on_a_street(hers, -curb_side, 0.0);
    let at = on_a_street(hers, across, along);
    let faces = if faces_the_road { over } else { forward };

    let mut on = Street::new(street_map(MAIN_ROAD));
    let mut her = Mother::at(at, faces);
    her.put(on.city(), at, faces, Vec2::ZERO);
    let heads = on_a_street(vertical, 0.0, 1.0);
    if turning != 0.0 {
        on.shut_the_arms_of(JUNCTION, &[-heads, forward]);
    }
    let cars_street = lattice.streets(vertical);
    let line = CrowdLanes::lane_center(cars_street, 2, CrowdLanes::road_lane(cars_street, 1.0));
    let first = lattice.cross_streets(vertical).start_px(2) - 130.0;
    // Three cars in a row, straight on. A car that must turn is put down once the one before it has passed her: one
    // whose only arm has a car in the lane it would land in turns round instead, and the rig has no way to hand it
    // the turn.
    let put = |on: &mut Street, i: u32| {
        let along = first
            - if turning == 0.0 {
                110.0 * f64::from(i)
            } else {
                0.0
            };
        on.add_car(on_a_street(vertical, line, along), heads, 150.0, 1)
    };
    let at_once = if turning == 0.0 { CARS } else { 1 };
    let mut cars: Vec<CarId> = (0..at_once).map(|i| put(&mut on, i)).collect();
    let touch = car_touch();
    let mut went = Went {
        past: 0,
        nearest: f64::INFINITY,
    };
    let mut has_passed = vec![false; CARS as usize];
    let times = if faces_the_road { 1 } else { CARS };
    for _ in 0..(EACH_WITHIN * f64::from(times) / TICK).ceil() as u32 {
        on.step(Some(her.now()), TICK);
        for (car, passed) in cars.iter().zip(&mut has_passed) {
            if *passed {
                continue;
            }
            let now = on.car(*car);
            let there = touch.there(now.place, now.heading);
            went.nearest = went.nearest.min(there.gap(&her.now().ground));
            if now.heading.dot(forward) > 0.99 && there.is_past(&her.now().ground, 0.0) {
                *passed = true;
                went.past += 1;
            }
        }
        if went.past == CARS {
            break;
        }
        if went.past == cars.len() as u32 {
            let next = put(&mut on, went.past);
            cars.push(next);
        }
    }
    assert!(!on.was_struck(), "a car struck her where she stands");
    went
}

/// She runs along the curb from `behind` px behind a car, `back` px from the edge, and stops at the corner before the
/// other street's road. Whether the car has gone past her when its time was up, and whether it struck her.
fn she_runs_up_on_it(vertical: bool, behind: f64, back: f64) -> (bool, bool) {
    let lattice = lattice();
    let street = lattice.streets(vertical);
    let crossing = lattice.cross_streets(vertical);
    let lane = CrowdLanes::road_lane(street, 1.0);
    let curb_side = street.lane(lane).expect("a lane of the road").curb_side();
    let across = street.start_px(2)
        + if curb_side < 0.0 {
            street.sidewalk_px() - back
        } else {
            street.sidewalk_px() + street.road_px() + back
        };
    let car_at = crossing.start_px(2) - 130.0;
    let stops_at = crossing.start_px(2) + crossing.sidewalk_px() - 6.0;
    let forward = on_a_street(vertical, 0.0, 1.0);
    let mut on = Street::new(street_map(MAIN_ROAD));
    let from = on_a_street(vertical, across, car_at - behind);
    let mut her = Mother::at(from, forward);
    her.put(on.city(), from, forward, Vec2::ZERO);
    let line = CrowdLanes::lane_center(street, 2, lane);
    let car = on.add_car(on_a_street(vertical, line, car_at), forward, 145.0, 1);
    let touch = car_touch();
    for _ in 0..(EACH_WITHIN / TICK).ceil() as u32 {
        let runs = her.now().place.dot(forward) + tuning::RUN_SPEED * TICK < stops_at;
        let going = if runs {
            forward * tuning::RUN_SPEED
        } else {
            Vec2::ZERO
        };
        let to = her.now().place + going * TICK;
        her.put(on.city(), to, forward, going);
        on.step(Some(her.now()), TICK);
        let now = on.car(car);
        if !runs
            && touch
                .there(now.place, now.heading)
                .is_past(&her.now().ground, 0.0)
        {
            return (true, on.was_struck());
        }
    }
    (false, on.was_struck())
}

fn every_car_goes_past(vertical: bool, goes: Goes) {
    let backs: &[f64] = if goes == Goes::Before {
        &BACKS
    } else {
        &FEWER_BACKS
    };
    for &back in backs {
        let went = cars_go_by(vertical, goes, back, false);
        assert!(
            went.past == CARS && went.nearest > 0.0,
            "a street up {vertical}, {goes:?}: {} of {CARS} cars go past her standing {back} px behind the curb, the \
             nearest at {:.1} px",
            went.past,
            went.nearest
        );
    }
    let over_the_curb = cars_go_by(vertical, goes, 0.0, true);
    assert!(
        over_the_curb.past == 0 && over_the_curb.nearest > 0.0,
        "a street up {vertical}, {goes:?}: with her stroller over the road at the edge they wait, short of it ({} past, \
         {:.1} px)",
        over_the_curb.past,
        over_the_curb.nearest
    );
}

#[test]
fn every_car_goes_past_her_before_a_junction() {
    for vertical in [true, false] {
        every_car_goes_past(vertical, Goes::Before);
    }
}

#[test]
fn every_car_goes_past_her_past_a_junction() {
    for vertical in [true, false] {
        every_car_goes_past(vertical, Goes::Past);
    }
}

#[test]
fn every_car_goes_past_her_round_a_corner() {
    for vertical in [true, false] {
        for goes in [Goes::TurnsLow, Goes::TurnsHigh] {
            every_car_goes_past(vertical, goes);
        }
    }
}

#[test]
fn a_car_goes_past_her_who_ran_up_from_behind_it() {
    for vertical in [true, false] {
        for behind in COMES_FROM_BEHIND {
            for back in RUNS_UP_AT {
                let (passed, struck) = she_runs_up_on_it(vertical, behind, back);
                assert!(
                    passed && !struck,
                    "a street up {vertical}: she ran up from {behind} px behind it and stopped {back} px behind the \
                     curb: passed {passed}, struck {struck}"
                );
            }
        }
    }
}
