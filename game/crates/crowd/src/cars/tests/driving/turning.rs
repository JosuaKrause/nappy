//! `test_turns.gd`: how a car gets round a corner among what stands and drives there. Junction (5, 5) of bare streets, a
//! car four tiles before it; an arm is shut by holding its street for the day.

use super::{STEP, Street};
use crate::cars::on_the_street::coordinate;
use crate::cars::tests::streets_with_a_main_road;
use base::crowd_numbers::world;
use base::{Cell, StreetId, Vec2, VehicleFootprint, tuning};
use facts::map::tiles::Tile;
use facts::{CityNow, CrowdLanes, HeldFor, StreetNetwork, WorldMap as _};
use ports::{CarId, LaneBodyNow};
use ports::{FakePastHer, HerNow, PastHerAnswer, Told};

pub const JUNCTION: i64 = 5;

/// The street that leaves the junction along the axis `runs_up`, the way `direction`.
fn arm(runs_up: bool, direction: f64) -> StreetId {
    let mut junction = Cell::new(JUNCTION as i32, JUNCTION as i32);
    if direction < 0.0 && runs_up {
        junction.y -= 1;
    } else if direction < 0.0 {
        junction.x -= 1;
    }
    StreetId { junction, runs_up }
}

impl Street {
    fn hold(&mut self, runs_up: bool, direction: f64) {
        self.today
            .hold_segment(arm(runs_up, direction), HeldFor::Seal);
    }
    /// A car in the street of the junction, four tiles before it and `back` px further.
    pub fn coming(&mut self, runs_up: bool, direction: f64, back: f64) -> CarId {
        let crossing = self.lattice().cross_streets(runs_up);
        let at = if direction > 0.0 {
            crossing.start_px(JUNCTION) - 128.0
        } else {
            crossing.end_px(JUNCTION) + 128.0
        };
        let speed = tuning::CAR_SPEED.x();
        self.car(runs_up, JUNCTION, at - direction * back, direction, speed)
    }
    fn is_road(&self, at: Vec2) -> bool {
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        Tile::is_road(city.tile_at(city.world_to_tile(at)))
    }
}

/// The line of the lane it is in, and how far across its street it is from it.
fn off_its_lane(street: &Street, now: &LaneBodyNow) -> f64 {
    let own = street.lattice().streets(now.runs_up);
    let lane = CrowdLanes::road_lane(own, now.direction);
    coordinate(now.place, !now.runs_up) - CrowdLanes::lane_center(own, now.corridor, lane)
}

/// The car is driven through one turn and into its new lane, and no step of it jumps, swings or leaves the road.
fn through_its_turn(street: &mut Street, car: CarId, said: &str) -> LaneBodyNow {
    let body = VehicleFootprint::of("crowd_car");
    let mut was = street.now(car);
    for step in 0..360 {
        street.step();
        let now = street.now(car);
        let said = format!("{said}, step {step}: {now:?}");
        let moved = now.place - was.place;
        assert!(
            moved.length() <= tuning::CAR_SPEED.y() * STEP + 0.01,
            "a jump of {moved:?}, {said}"
        );
        let swung = now.heading.dot(was.heading);
        // The cosine of 40 degrees.
        assert!(swung >= 0.766, "a swing of {swung}, {said}");
        if now.is_in_the_arc && was.is_in_the_arc {
            let way = moved.normalized().dot(now.heading);
            assert!(way > 0.97, "it goes {moved:?}, {said}");
            let seen = moved.length() / STEP;
            let says = now.velocity.length();
            assert!((seen - says).abs() < 0.1 * says, "{seen} of {says}, {said}");
            for corner in [(1.0, 1.0), (1.0, -1.0), (-1.0, 1.0), (-1.0, -1.0)] {
                let share = Vec2::new(corner.0, corner.1);
                let at = now.place + body.place_in_it(now.heading, share);
                assert!(street.is_road(at), "off the road, {said}");
            }
        }
        if let (Some(turn), None) = (was.turn, now.turn) {
            let on = (now.place - turn.exit).dot(turn.exit_heading);
            let rest = turn.covered + now.speed * STEP - turn.length;
            assert!((on - rest).abs() < 0.01, "{on} on, {rest} left, {said}");
            return now;
        }
        was = now;
    }
    panic!("no turn made, {said}: {was:?}");
}

#[test]
fn a_car_turns_into_each_arm_from_every_approach() {
    for runs_up in [false, true] {
        for direction in [-1.0, 1.0] {
            for turning in [-1.0, 1.0] {
                let mut street = Street::new();
                street.hold(runs_up, direction);
                street.hold(!runs_up, -turning);
                let car = street.coming(runs_up, direction, 0.0);
                let said = format!("up {runs_up}, {direction} into {turning}");
                let now = through_its_turn(&mut street, car, &said);
                assert_eq!((now.runs_up, now.direction), (!runs_up, turning), "{said}");
                assert!(off_its_lane(&street, &now).abs() < 1.0, "{said}: {now:?}");
            }
        }
    }
}

#[test]
fn a_car_turns_round_in_the_box_when_every_arm_is_shut() {
    for runs_up in [false, true] {
        for direction in [-1.0, 1.0] {
            let mut street = Street::new();
            street.hold(runs_up, direction);
            street.hold(!runs_up, 1.0);
            street.hold(!runs_up, -1.0);
            let car = street.coming(runs_up, direction, 0.0);
            let said = format!("up {runs_up}, {direction}");
            let now = through_its_turn(&mut street, car, &said);
            assert_eq!(
                (now.runs_up, now.direction),
                (runs_up, -direction),
                "{said}"
            );
            assert!(off_its_lane(&street, &now).abs() < 1.0, "{said}: {now:?}");
        }
    }
}

/// With less than a half turn's road at either end it stands, and does not turn to and fro where it is.
#[test]
fn a_car_with_no_road_either_way_stands() {
    let mut street = Street::new();
    let here = street.lattice().cross_streets(true).start_px(JUNCTION) - 112.0;
    for off in [-64.0, 64.0] {
        street.shut_the_road(true, JUNCTION, here + off);
    }
    let car = street.car(true, JUNCTION, here, 1.0, tuning::CAR_SPEED.x());
    let was = street.now(car);
    for step in 0..180 {
        street.step();
        let now = street.now(car);
        assert_eq!(now.direction, 1.0, "step {step}: {now:?}");
        assert_eq!(now.turn, None, "step {step}: {now:?}");
        assert_eq!(now.place.x(), was.place.x(), "step {step}");
    }
}

/// An arm that is plugged two tiles in is not turned into: it takes the other way, or turns back.
#[test]
fn a_plugged_arm_is_refused() {
    for runs_up in [false, true] {
        for plugged in [-1.0, 1.0] {
            let mut street = Street::new();
            street.hold(runs_up, 1.0);
            street.hold(!runs_up, -plugged);
            let crossing = street.lattice().streets(runs_up);
            let (lower, upper) = (crossing.start_px(JUNCTION), crossing.end_px(JUNCTION));
            for in_by in [16.0, 48.0] {
                let edge = if plugged > 0.0 {
                    upper + in_by
                } else {
                    lower - in_by
                };
                street.shut_the_road(!runs_up, JUNCTION, edge);
            }
            let car = street.coming(runs_up, 1.0, 0.0);
            let said = format!("up {runs_up}, plugged {plugged}");
            let now = through_its_turn(&mut street, car, &said);
            assert_eq!((now.runs_up, now.direction), (runs_up, -1.0), "{said}");
        }
    }
}

/// Those behind a car that turns keep their length and are never moved further than a car's own gap.
#[test]
fn a_queue_keeps_its_distance_behind_a_turning_car() {
    let mut street = Street::new();
    street.hold(true, 1.0);
    street.hold(false, -1.0);
    let least = VehicleFootprint::of("crowd_car").least_gap(true);
    let leader = street.coming(true, 1.0, 0.0);
    let followers = [1.0, 2.0].map(|which| street.coming(true, 1.0, which * least * 1.6));
    let mut has_turned = false;
    let mut moves = false;
    for step in 0..300 {
        let was = followers.map(|car| street.now(car));
        street.step();
        let now = followers.map(|car| street.now(car));
        has_turned |= street.now(leader).turn.is_some();
        for (was, now) in was.iter().zip(&now) {
            let went = was.place.distance_to(now.place);
            assert!(went <= least, "moved {went} at step {step}");
            moves |= has_turned && now.speed > tuning::CAR_STOPPED_SPEED;
        }
        if now[0].lane == now[1].lane {
            let apart = now[0].place.distance_to(now[1].place);
            assert!(apart >= now[0].nose * 2.0, "{apart} at step {step}");
        }
    }
    assert!(has_turned && moves);
}

/// A lane that already has traffic takes a car from a turn without moving any of it: each keeps a headway to the place
/// the turn booked, and drives there no faster than it drives.
#[test]
fn a_turn_merges_into_a_lane_without_resetting_it() {
    let mut street = Street::new();
    street.hold(true, 1.0);
    let turner = street.coming(true, 1.0, 0.0);
    let turn = (0..180).find_map(|_| {
        street.step();
        let now = street.now(turner);
        now.turn.filter(|turn| now.lane != turn.exit_lane)
    });
    let turn = turn.expect("it books a place in a lane it is not in");
    let least = VehicleFootprint::of("crowd_car").least_gap(false);
    let way = turn.exit_heading.x();
    let queue = [0.0, 1.0, 2.0].map(|back| {
        let at = turn.exit.x() - way * (150.0 + back * least * 1.6);
        street.car(false, JUNCTION, at, way, tuning::CAR_SPEED.x())
    });
    let along = |street: &Street, car| street.now(car).along;
    let mut came_for_the_spot = false;
    let mut has_landed = false;
    for step in 0..360 {
        let was = queue.map(|car| street.now(car));
        street.step();
        let its = street.now(turner);
        has_landed |= its.turn.is_none() && its.lane == turn.exit_lane;
        for (which, car) in queue.into_iter().enumerate() {
            let now = street.now(car);
            // It is set down elsewhere as it leaves the crowd's field.
            if now.place.distance_to(street.focus) > 600.0 {
                continue;
            }
            let went = was[which].place.distance_to(now.place);
            assert!(
                went <= tuning::CAR_SPEED.y() * STEP + 0.01,
                "{went} at {step}"
            );
            assert!(
                now.along >= was[which].along - 0.01,
                "pushed back at {step}"
            );
            if street.now(turner).turn.is_some() {
                came_for_the_spot |= turn.landing() - now.along < least * 2.0;
            }
        }
        let order = queue.map(|car| along(&street, car));
        let is_near = order.map(|at| (at - turn.landing()).abs() < 300.0);
        if is_near == [true; 3] {
            assert!(order[0] > order[1] && order[1] > order[2], "{order:?}");
        }
    }
    assert!(
        came_for_the_spot,
        "the queue never came to the booked place"
    );
    assert!(has_landed, "it never took up: {:?}", street.now(turner));
}

/// One that turns takes the box from the one that crosses as any car does.
#[test]
fn a_car_that_turns_does_not_share_the_box() {
    let mut street = Street::new();
    let turner = street.coming(true, 1.0, 0.0);
    let crossing = street.coming(false, 1.0, 0.0);
    street.hold(true, 1.0);
    street.hold(false, -1.0);
    let body = VehicleFootprint::of("crowd_car");
    let mut has_turned = false;
    for step in 0..360 {
        street.step();
        let (one, two) = (street.now(turner), street.now(crossing));
        has_turned |= one.turn.is_some();
        let apart = one.place.distance_to(two.place);
        let bodies = body.half_length(true) + body.half_width(true);
        assert!(apart > bodies, "{apart} at step {step}");
        let moves = |now: &LaneBodyNow| now.speed > tuning::CAR_STOPPED_SPEED;
        assert!(
            step != 240 || moves(&one) || moves(&two),
            "both wait for good"
        );
    }
    assert!(has_turned);
}

/// The light holds a car that has a turn before it as it holds any.
#[test]
fn a_red_light_holds_a_car_that_is_to_turn() {
    let mut street = Street::on(streets_with_a_main_road(JUNCTION));
    street.hold(true, 1.0);
    let box_at = Cell::new(JUNCTION as i32, JUNCTION as i32);
    assert!(street.lights.is_signalled(box_at));
    for tick in 0..4000 {
        if !street.lights.green_for(box_at, true) && street.lights.green_for(box_at, false) {
            break;
        }
        assert!(tick < 3999, "no red");
        street.lights.advance(0.1);
    }
    let car = street.coming(true, 1.0, 0.0);
    let edge = street.lattice().across().start_px(JUNCTION);
    let mut waited = false;
    let mut has_turned = false;
    for step in 0..900 {
        street.step();
        street.lights.advance(STEP);
        let now = street.now(car);
        has_turned |= now.turn.is_some() && now.is_in_the_arc;
        if !street.lights.green_for(box_at, true) && !has_turned {
            let nose = now.place.y() + now.nose;
            assert!(nose <= edge, "in the box on red at step {step}: {now:?}");
            waited |= now.speed < tuning::CAR_STOPPED_SPEED;
        }
    }
    assert!(waited && has_turned);
}

/// A car on a side street does not drive off the map: it turns at the last junction or before the edge.
#[test]
fn a_car_turns_at_the_last_junction_before_the_boundary() {
    let mut street = Street::new();
    let last = i64::from(StreetNetwork::junction_count().x) - 1;
    let at = street.lattice().up().start_px(last) - 128.0;
    street.focus = Vec2::new(at, street.focus.y());
    let car = street.car(false, JUNCTION, at, 1.0, tuning::CAR_SPEED.x());
    let size = CityNow {
        map: &street.map,
        today: &street.today,
    }
    .world_size();
    let now = through_its_turn(&mut street, car, "at the edge");
    assert!(now.place.x() > 0.0 && now.place.x() < size.x(), "{now:?}");
}

/// The seconds from the car's horn to its strike on her, who stands where `at` says, the car driven at her through
/// the turn the held arms leave it; `None` where it never sounds or never strikes.
fn warning_round_a_corner(mut street: Street, at: Vec2) -> Option<f64> {
    street.her = Some(HerNow::standing(at, Vec2::UP));
    // What the question answers for somebody on the road where no crosswalk is: nothing holds a car that drives, and
    // none that has not come to its speed goes on speeding up at her.
    street.past_her = FakePastHer(PastHerAnswer {
        may_set_off: false,
        is_worked_out: true,
        ..PastHerAnswer::NOTHING
    });
    let mut horn = None;
    for step in 0..600 {
        street.step();
        for told in &street.told {
            match told {
                Told::CarNearMiss(..) => horn = horn.or(Some(step)),
                Told::HardFail(_) => {
                    return horn.map(|horn| f64::from(step - horn) * STEP);
                }
                _ => {}
            }
        }
    }
    None
}

/// Whichever way it turns, a car that comes to strike her past the corner has sounded its horn long enough before for
/// her to walk off the road, on the lane it turns into as on the lane it came by.
#[test]
fn a_car_that_turns_warns_her_on_the_lane_it_turns_into() {
    for runs_up in [false, true] {
        for direction in [-1.0, 1.0] {
            // Into the arm on one side, into the arm on the other, and round, every arm being held.
            for turning in [Some(-1.0), Some(1.0), None] {
                for past in [40.0, 140.0] {
                    let mut street = Street::new();
                    street.hold(runs_up, direction);
                    match turning {
                        Some(way) => street.hold(!runs_up, -way),
                        None => {
                            street.hold(!runs_up, -1.0);
                            street.hold(!runs_up, 1.0);
                        }
                    }
                    street.coming(runs_up, direction, 0.0);
                    let lattice = street.lattice().clone();
                    let (lane_runs_up, way) = match turning {
                        Some(way) => (!runs_up, way),
                        None => (runs_up, -direction),
                    };
                    let own = lattice.streets(lane_runs_up);
                    let across =
                        CrowdLanes::lane_center(own, JUNCTION, CrowdLanes::road_lane(own, way));
                    let crossing = lattice.cross_streets(lane_runs_up);
                    let edge = if way > 0.0 {
                        crossing.end_px(JUNCTION)
                    } else {
                        crossing.start_px(JUNCTION)
                    };
                    // Coming round, she stands behind where it came from.
                    let back = if turning.is_none() { 160.0 } else { 0.0 };
                    let at = world(lane_runs_up, edge + way * (past + back), across);
                    let said = format!("up {runs_up}, {direction}, {turning:?}, {past}");
                    let warned = warning_round_a_corner(street, at).expect(&said);
                    let needs = tuning::required_horn_time(own.road_px());
                    assert!(warned >= needs, "{said}: {warned} < {needs}");
                }
            }
        }
    }
}
