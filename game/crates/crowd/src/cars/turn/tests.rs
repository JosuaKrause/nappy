use super::super::on_the_street::TheStreets;
use super::*;
use base::CitySizes;

fn streets() -> TheStreets {
    TheStreets::new(&StreetLattice::new(&CitySizes::of_the_game(), None))
}

fn lane(streets: &TheStreets, runs_up: bool, direction: f64) -> LaneOfATurn {
    LaneOfATurn {
        runs_up,
        corridor: 3,
        lane: CrowdLanes::road_lane(streets.lattice.streets(runs_up), direction),
        direction,
    }
}

fn line(streets: &TheStreets, of: LaneOfATurn) -> f64 {
    CrowdLanes::lane_center(streets.lattice.streets(of.runs_up), of.corridor, of.lane)
}

/// Each turn of the four ways into both arms, and turned back in a box and in the street.
fn every_turn(streets: &TheStreets) -> Vec<CarTurn> {
    let mut turns = Vec::new();
    for runs_up in [false, true] {
        for direction in [-1.0, 1.0] {
            let entry = lane(streets, runs_up, direction);
            let across = line(streets, entry);
            let lays = streets.lays();
            for turning in [-1.0, 1.0] {
                turns.push(lays.into_an_arm(entry, across, 4, turning));
            }
            let at = streets.lattice.cross_streets(runs_up).middle_px(4);
            let junction = junction_at(4, 3, runs_up);
            turns.push(lays.about_face(entry, across, at, Some(junction)));
            turns.push(lays.about_face(entry, across, at, None));
        }
    }
    turns
}

#[test]
fn a_turn_begins_in_its_lane_and_ends_in_the_other_pointing_along_it() {
    let streets = streets();
    for turn in every_turn(&streets) {
        let (entry, exit) = (turn.entry(), turn.exit());
        let begins = turn.point_at(0.0);
        let from = world(entry.runs_up, turn.entry_along(), line(&streets, entry));
        assert!(begins.distance_to(from) < 0.01, "{turn:?}");
        let ahead = world(entry.runs_up, entry.direction, 0.0);
        assert!(turn.heading_at(0.0).dot(ahead) > 0.9999, "{turn:?}");
        let lands = turn.lands_at();
        let across = if exit.runs_up { lands.x() } else { lands.y() };
        assert!((across - line(&streets, exit)).abs() < 0.01, "{turn:?}");
        let on = world(exit.runs_up, exit.direction, 0.0);
        assert!(turn.landing_heading().dot(on) > 0.9999, "{turn:?}");
    }
}

#[test]
fn no_place_of_a_turn_jumps() {
    for turn in every_turn(&streets()) {
        let steps = 200;
        let every = turn.length() / f64::from(steps);
        for step in 0..steps {
            let (at, next) = (f64::from(step) * every, f64::from(step + 1) * every);
            let went = turn.point_at(at).distance_to(turn.point_at(next));
            assert!(went <= every * 1.01, "{went} of {every}");
            assert!(turn.heading_at(at).dot(turn.heading_at(next)) > 0.99);
        }
    }
}

#[test]
fn a_half_turn_in_the_street_stays_between_the_curbs() {
    let streets = streets();
    let turns = every_turn(&streets);
    let in_the_street = turns.iter().filter(|turn| turn.is_in_the_street());
    let mut asked = 0;
    for turn in in_the_street {
        let up = turn.entry().runs_up;
        let street = streets.lattice.streets(up);
        let (middle, half) = (street.middle_px(3), street.road_px() * 0.5);
        for step in 0..=100 {
            let at = turn.length() * f64::from(step) / 100.0;
            for corner in [(-1.0, -1.0), (-1.0, 1.0), (1.0, -1.0), (1.0, 1.0)] {
                let share = Vec2::new(corner.0, corner.1);
                let place = turn.point_at(at) + streets.car.place_in_it(turn.heading_at(at), share);
                let across = if up { place.x() } else { place.y() };
                assert!((across - middle).abs() <= half, "{across} at {at}");
                asked += 1;
            }
        }
    }
    assert!(asked > 0);
}

/// What the others lay out again of what they are told is the turn itself, wherever a car is on it.
#[test]
fn a_turn_laid_again_is_the_same_to_the_last_digit() {
    let streets = streets();
    let mut turns = every_turn(&streets);
    for turn in turns.clone() {
        // One that learned late that it turns, where its arc has slack.
        let mut late = turn;
        let at = late.entry_along() + late.entry().direction * 2.0;
        if late.tighten_to(Vec2::new(at, 0.0).x(), line(&streets, late.entry())) {
            turns.push(late);
        }
    }
    assert!(turns.len() > 16, "no turn had slack");
    for mut turn in turns {
        turn.travel_on(7.25);
        let again = CarTurn::again(streets.lays(), &turn.now());
        for step in 0..=40 {
            let at = turn.length() * f64::from(step) / 40.0;
            assert_eq!(turn.point_at(at), again.point_at(at), "{turn:?}");
            assert_eq!(turn.heading_at(at), again.heading_at(at), "{turn:?}");
        }
        assert_eq!(turn.travelled(), again.travelled());
        assert_eq!(turn.junction(), again.junction());
        assert_eq!((turn.entry(), turn.exit()), (again.entry(), again.exit()));
    }
}

#[test]
fn a_late_turn_is_tighter_and_one_too_tight_is_refused() {
    let streets = streets();
    let entry = lane(&streets, true, 1.0);
    let across = line(&streets, entry);
    // The arm over the far lane has the wider arc, so it has slack to give.
    let arms = [-1.0, 1.0].map(|way| streets.lays().into_an_arm(entry, across, 4, way));
    let [one, other] = arms;
    let mut wide = if one.length() > other.length() {
        one
    } else {
        other
    };
    let (length, exit) = (wide.length(), wide.lands_at());
    assert!(wide.tighten_to(wide.entry_along() + 2.0, across));
    assert!(wide.length() < length);
    assert!((wide.lands_at().y() - exit.y()).abs() < 0.01);
    assert!(!wide.tighten_to(wide.entry_along() + 200.0, across) || wide.length() > length);
    let mut back = streets.lays().about_face(entry, across, 0.0, None);
    assert!(!back.tighten_to(1.0, across));
}

/// A leg is laid through the places, and the walkers and the crowd's cars ask a place so many px along: both are one way.
#[test]
fn a_long_vehicles_turn_goes_through_its_places_and_a_cars_has_none() {
    let streets = streets();
    let arcs = Arcs::new(&streets.lattice);
    let engine = VehicleFootprint::of("fire_truck");
    assert!(is_for(&engine) && !is_for(&streets.car));
    let entry = lane(&streets, true, 1.0);
    for out in [Cell::new(1, 0), Cell::new(-1, 0)] {
        let asked = |vehicle: &VehicleFootprint| TurnAsk {
            vehicle: *vehicle,
            at: Vec2::new(line(&streets, entry), 0.0),
            heading: Vec2::new(0.0, 1.0),
            junction: Cell::new(3, 4),
            out,
        };
        let car = arcs.turn_into_an_arm(&asked(&streets.car));
        let car = car.expect("a car a block before the junction may turn");
        assert!(arcs.places_of_a_long_turn(&car).is_empty());
        let turn = arcs.turn_into_an_arm(&asked(&engine));
        let turn = turn.expect("an engine a block before the junction may turn");
        let places = arcs.places_of_a_long_turn(&turn);
        assert!(places.len() > 10);
        assert_eq!(places.first(), Some(&turn.entry));
        assert_eq!(places.last(), Some(&turn.exit));
        let mut covered = 0.0;
        for pair in places.windows(2) {
            assert!(arcs.along(&turn, covered).0.distance_to(pair[0]) < 0.01);
            assert!(pair[0].distance_to(pair[1]) < 13.0);
            covered += pair[0].distance_to(pair[1]);
        }
        assert!((covered - turn.length).abs() < 0.01);
    }
}

/// The turn of an event's vehicle goes by that vehicle's length, and whoever asks where it is on it has the turn alone: it
/// is there to the last digit, begun where its street lets it or later on a tighter circle, and as good as there where it
/// ends off its line.
#[test]
fn a_turn_is_the_same_again_whatever_vehicle_it_was_laid_for() {
    let streets = streets();
    let arcs = Arcs::new(&streets.lattice);
    let mut on_circles_of_their_own = 0;
    for name in ["police_car", "events_vehicle_turning"] {
        let vehicle = VehicleFootprint::of(name);
        let lays = Lays {
            vehicle: &vehicle,
            ..streets.lays()
        };
        for number in 0..64 {
            let is = |bit: i64| if number & bit == 0 { 1.0 } else { -1.0 };
            let entry = LaneOfATurn {
                corridor: 2 + number / 8 % 4,
                ..lane(&streets, number & 1 == 0, is(2))
            };
            let across = line(&streets, entry);
            let band = 3 + number / 32;
            let own = lays.into_an_arm(entry, across, band, is(4));
            let of_a_car = streets.lays().into_an_arm(entry, across, band, is(4));
            on_circles_of_their_own += u32::from(own.radius != of_a_car.radius);
            let mut later = own.clone();
            later.tighten_to(own.entry_along() + entry.direction * 1.5, across);
            for turn in [&own, &later] {
                let now = turn.now();
                for part in 0..=11 {
                    let at = turn.length() * f64::from(part) / 11.0;
                    assert_eq!(
                        arcs.along(&now, at),
                        (turn.point_at(at), turn.heading_at(at)),
                        "{name} {number}, part {part}"
                    );
                }
            }
            let mut over = own.clone();
            over.land_off_its_line(4.0);
            let again = CarTurn::again(arcs.lays(), &over.now());
            assert!((again.off_its_line() - 4.0).abs() < 0.001);
            assert!(again.lands_at().distance_to(over.lands_at()) < 0.001);
        }
    }
    assert!(on_circles_of_their_own > 20, "{on_circles_of_their_own}");
}

/// A car that turns comes over her at the very px its box does, on the arc and on the lane it lands in, off that lane's
/// line where it ends so.
#[test]
fn a_turning_car_comes_over_her_where_its_box_does() {
    let streets = streets();
    let entry = lane(&streets, true, 1.0);
    let mut turn = streets
        .lays()
        .into_an_arm(entry, line(&streets, entry), 4, 1.0);
    let car = &streets.car;
    for share in [0.3, 0.45, 0.6, 0.75, 0.9] {
        // Just outside of the arc, so that a corner of the box alone comes over her.
        let at = turn.length() * share;
        let out = turn.heading_at(at).rotated(-PI * 0.5 * turn.spin);
        let here = turn.point_at(at) + turn.heading_at(at) * 30.0 + out * 12.0;
        let covers =
            |on: f64| CarStrike::covers(car, turn.point_at(on), turn.heading_at(on), here, 1.0);
        let first = (0..turn.length() as i32)
            .map(f64::from)
            .find(|on| covers(*on));
        let first = first.expect("the arc brings it over her");
        assert_eq!(turn.covered_after(car, here, 500.0, 1.0), first, "{share}");
    }
    turn.land_off_its_line(10.0);
    let on_it = turn.lands_at() + turn.landing_heading() * 200.0;
    let half_wide = car.half_width(turn.exit().runs_up);
    for (across, is_covered) in [(half_wide - 1.0, true), (1.0 - half_wide - 10.0, false)] {
        let here = on_it + Vec2::new(0.0, across);
        let after = turn.covered_after(car, here, 1000.0, 1.0);
        assert_eq!(after < f64::INFINITY, is_covered, "{across} px beside it");
    }
}

/// `test_turns.gd`: a half turn takes the road before it that it says, and keeps as much of its lane free behind the
/// landing as it sweeps back over past the gap a queue keeps.
#[test]
fn a_half_turn_takes_the_road_it_says() {
    let streets = streets();
    for turn in every_turn(&streets) {
        if !turn.is_about_face() {
            continue;
        }
        let entry = turn.entry();
        let forward = world(entry.runs_up, entry.direction, 0.0);
        let begins = turn.point_at(0.0);
        let mut furthest = 0.0_f64;
        for step in 0..=192 {
            let at = turn.length() * f64::from(step) / 192.0;
            for corner in [(-1.0, -1.0), (-1.0, 1.0), (1.0, -1.0), (1.0, 1.0)] {
                let share = Vec2::new(corner.0, corner.1);
                let place = turn.point_at(at) + streets.car.place_in_it(turn.heading_at(at), share);
                furthest = furthest.max((place - begins).dot(forward));
            }
        }
        let says = streets
            .lays()
            .about_face_reach(entry.runs_up, turn.is_in_the_street());
        assert!((furthest - says).abs() < 0.1, "{furthest}, it says {says}");
        let exit = turn.exit().runs_up;
        let nose_gap = streets.car.least_gap(exit) - streets.car.half_length(exit);
        let keeps = turn.room_behind_landing();
        assert!(furthest <= nose_gap + keeps + 0.1, "{furthest}, {keeps}");
        assert!(keeps <= (furthest - nose_gap).max(0.0) + 0.1, "{keeps}");
    }
}

/// `test_turns.gd`: from the middle of the road there is no half turn to drive.
#[test]
fn a_half_turn_from_the_middle_of_the_road_is_none() {
    let streets = streets();
    for runs_up in [false, true] {
        let entry = lane(&streets, runs_up, 1.0);
        let street = streets.lattice.streets(runs_up);
        let middle = street.middle_px(entry.corridor);
        for (off, is_one) in [(0.0, false), (1.0, true)] {
            let turn = streets.lays().about_face(entry, middle + off, 300.0, None);
            assert_eq!(turn.has_a_circle(), is_one, "{off} px off the middle");
        }
    }
}

/// `test_turns.gd`: the numbers of a turn keep to each other. Its pace is one a car can take and can still strike at,
/// and the tightest circle it may be is wider than half the car and asks no more grip of it than its brake does.
#[test]
fn the_pace_of_a_turn_is_one_a_car_can_take() {
    use base::tuning::{CAR_BRAKE, CAR_SPEED, CAR_STRIKE_MIN_SPEED, CAR_TURN_SPEED};
    const { assert!(CAR_TURN_SPEED > CAR_STRIKE_MIN_SPEED) };
    assert!(CAR_TURN_SPEED < CAR_SPEED.x());
    let streets = streets();
    let tightest = every_turn(&streets)
        .iter()
        .filter(|turn| turn.is_about_face() && !turn.is_in_the_street())
        .map(|turn| turn.length() / std::f64::consts::PI)
        .fold(f64::INFINITY, f64::min);
    assert!(tightest > streets.car.half_width(true), "{tightest}");
    assert!(
        CAR_TURN_SPEED * CAR_TURN_SPEED / tightest <= CAR_BRAKE,
        "{tightest}"
    );
}
