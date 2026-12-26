//! `test_crowd_on_streets.gd`, what is a car's: whose a junction box is, and that nobody enters one it cannot leave.

use super::figures::REACH;
use super::turning::JUNCTION;
use super::{STEP, Street};
use base::crowd_numbers::{FIGURE_SETBACK, world};
use base::{Cell, Vec2, VehicleFootprint, tuning};
use facts::{BodyOwner, CrowdLanes};
use ports::LaneBodyNow;

impl Street {
    /// The middle of the lane of junction street 5 that goes `direction`, across the street.
    fn line(&self, runs_up: bool, direction: f64) -> f64 {
        let street = self.lattice().streets(runs_up);
        let lane = CrowdLanes::road_lane(street, direction);
        CrowdLanes::lane_center(street, JUNCTION, lane)
    }
    /// The near and the far edge of the box, along an axis.
    fn box_edges(&self, runs_up: bool) -> (f64, f64) {
        let crossing = self.lattice().cross_streets(runs_up);
        (crossing.start_px(JUNCTION), crossing.end_px(JUNCTION))
    }
}

/// How far along the axis `runs_up` its nose and its tail are.
fn ends(now: &LaneBodyNow, runs_up: bool) -> (f64, f64) {
    let at = if runs_up {
        now.place.y()
    } else {
        now.place.x()
    };
    let half = VehicleFootprint::of("crowd_car").half_length(runs_up);
    (at + half, at - half)
}

#[test]
fn the_nearer_car_takes_an_unsignalled_box_first() {
    let mut street = Street::new();
    let cruise = tuning::CAR_SPEED.x();
    let body = VehicleFootprint::of("crowd_car");
    let (top, bottom) = street.box_edges(true);
    let (left, _) = street.box_edges(false);
    let near_at = top - 100.0 - body.half_length(true);
    let near = street.car(true, JUNCTION, near_at, 1.0, cruise);
    let far_at = left - 190.0 - body.half_length(false);
    let far = street.car(false, JUNCTION, far_at, 1.0, cruise);
    let mut far_is_in = false;
    for step in 0..240 {
        street.step();
        let (one, two) = (street.now(near), street.now(far));
        let (nose, tail) = ends(&one, true);
        if tail < bottom {
            assert!(one.speed > cruise * 0.9, "step {step}: {one:?}");
        }
        if ends(&two, false).0 > left && !far_is_in {
            far_is_in = true;
            assert!(one.place.y() > bottom || nose < top, "both at step {step}");
        }
    }
    assert!(far_is_in);
}

#[test]
fn a_car_follows_a_leader_that_moves_off_past_the_box() {
    let mut street = Street::new();
    let cruise = tuning::CAR_SPEED.x();
    let body = VehicleFootprint::of("crowd_car");
    let (top, bottom) = street.box_edges(true);
    let at = top - 134.0;
    let follower = street.car(true, JUNCTION, at, 1.0, cruise);
    let room = 134.0 + (bottom - top) + body.half_length(true) + body.least_gap(true) - 20.0;
    let leader = street.car(true, JUNCTION, at + room, 1.0, cruise);
    for step in 0..30 {
        street.step();
        let now = street.now(follower);
        assert!(now.speed > cruise * 0.95, "step {step}: {now:?}");
    }
    assert!(street.now(leader).place.y() > top);
}

#[test]
fn the_last_car_of_a_queue_stops_before_a_box_it_cannot_leave() {
    let body = VehicleFootprint::of("crowd_car");
    for runs_up in [false, true] {
        let clear = body.least_gap(runs_up) + body.half_length(runs_up) + 1.0;
        for (past, drives_through) in [(50.0, false), (84.0, false), (clear, true)] {
            for rolls in [false, true] {
                let mut street = Street::new();
                let (near, far) = street.box_edges(runs_up);
                let line = street.line(runs_up, 1.0);
                let stands = far + past + body.half_length(runs_up) + FIGURE_SETBACK + REACH;
                let figure = world(runs_up, stands, line);
                street.a_figure(figure, false);
                let start = near - 330.0;
                let lead_at = if rolls { start + 140.0 } else { far + past };
                street.car(runs_up, JUNCTION, lead_at, 1.0, 150.0);
                let last = street.car(runs_up, JUNCTION, start, 1.0, 170.0);
                for _ in 0..450 {
                    street.step();
                }
                let (nose, tail) = ends(&street.now(last), runs_up);
                let said = format!("up {runs_up}, {past} past, rolls {rolls}: {nose}, {tail}");
                if drives_through {
                    assert!(tail >= far, "{said}");
                } else {
                    assert!(nose <= near, "{said}");
                }
            }
        }
    }
}

#[test]
fn a_car_with_no_room_beyond_the_box_keeps_nobody_waiting() {
    let mut street = Street::new();
    let body = VehicleFootprint::of("crowd_car");
    let (top, bottom) = street.box_edges(true);
    let (left, right) = street.box_edges(false);
    let line = street.line(true, 1.0);
    let stands = bottom + 50.0 + body.half_length(true) + FIGURE_SETBACK + REACH;
    street.a_figure(Vec2::new(line, stands), false);
    street.car(true, JUNCTION, bottom + 50.0, 1.0, 130.0);
    let held = street.car(true, JUNCTION, top - 90.0, 1.0, 130.0);
    let crossing = street.car(false, JUNCTION, right + 400.0, -1.0, 130.0);
    let mut has_crossed = false;
    for step in 0..450 {
        street.step();
        assert!(ends(&street.now(held), true).0 <= top, "step {step}");
        let now = street.now(crossing);
        has_crossed |= now.direction < 0.0 && now.place.x() + body.half_length(false) < left;
    }
    assert!(has_crossed);
}

/// Both can only turn into the one arm that is open: the one that steps second does not turn into the lane the first has
/// booked.
#[test]
fn a_turning_cars_landing_is_booked_for_the_others() {
    let mut street = Street::new();
    let (top, bottom) = street.box_edges(true);
    let (left, _) = street.box_edges(false);
    let lanes = [street.line(true, 1.0), street.line(true, -1.0)];
    let mut walls = Vec::new();
    for row in [0.0, 1.0] {
        walls.push(Vec2::new(lanes[0], bottom + 16.0 + row * 32.0));
        walls.push(Vec2::new(lanes[1], top - 16.0 - row * 32.0));
        let rows = ((bottom - top) / 32.0) as i32;
        walls.extend((0..rows).map(|down| {
            let y = top + 16.0 + f64::from(down) * 32.0;
            Vec2::new(left - 16.0 - row * 32.0, y)
        }));
    }
    let grid = street.map.lattice().grid();
    let tiles: Vec<Cell> = walls.into_iter().map(|at| grid.tile_at(at)).collect();
    street
        .today
        .obstruct_tiles(BodyOwner::Garbage(1), &tiles, false);
    let cruise = tuning::CAR_SPEED.x();
    let cars = [
        street.car(true, JUNCTION, bottom + 230.0, -1.0, cruise),
        street.car(true, JUNCTION, top - 150.0, 1.0, cruise),
    ];
    let mut has_turned = [false; 2];
    for step in 0..300 {
        street.step();
        let turns = cars.map(|car| street.now(car).turn);
        for (turn, has) in turns.iter().zip(&mut has_turned) {
            *has |= turn.is_some();
        }
        if let [Some(one), Some(two)] = turns {
            let is_one_lane = one.exit_lane == two.exit_lane;
            assert!(
                !is_one_lane,
                "both into one at {} s",
                f64::from(step) * STEP
            );
        }
    }
    assert_eq!(has_turned, [true; 2]);
}
