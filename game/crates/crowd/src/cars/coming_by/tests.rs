//! `test_cars_coming_by.gd`, and what the crowd keeps count of: a car brought to a crosswalk is put down in the lane that
//! comes down the crosswalk's own street to it, out of her sight, with nothing shut before it. What is open on the lane is
//! a fake's answer.

use super::*;
use crate::cars::tests::bare_streets;
use base::StreetId;
use facts::{CityMap, Today};
use std::cell::RefCell;

const SIGHT: f64 = 500.0;
const REACH: f64 = 900.0;

/// Every lane is open but for one stretch, and what was asked about is written down.
#[derive(Default)]
struct Open {
    shut: Option<(f64, f64)>,
    asked: RefCell<Vec<(f64, f64)>>,
}

impl LanePlaces for Open {
    fn stretches_within(&self, _: CityNow<'_>, _: LaneRun, bounds: (f64, f64)) -> Vec<(f64, f64)> {
        self.asked.borrow_mut().push(bounds);
        match self.shut {
            None => vec![bounds],
            Some((from, to)) => [(bounds.0, bounds.1.min(from)), (bounds.0.max(to), bounds.1)]
                .into_iter()
                .filter(|stretch| stretch.0 < stretch.1)
                .collect(),
        }
    }
    fn place_within(&self, _: CityNow<'_>, _: LaneRun, _: (f64, f64), _: f64) -> Option<f64> {
        panic!("a car brought to a crosswalk is rolled no place")
    }
}

/// The street that runs from junction (3, 3), up or across the picture, and the crosswalk over it at one of its ends.
struct Crosswalk {
    map: CityMap,
    way: CarsComingBy,
    /// The crosswalk's place along the street, on the screen.
    at: f64,
    /// Which way a car drives to it, along the street.
    direction: f64,
    runs_up: bool,
    /// The middle of the street across.
    middle: f64,
}

impl Crosswalk {
    fn at(runs_up: bool, at_the_far_end: bool) -> Self {
        let map = bare_streets();
        let lattice = map.lattice();
        let from = Cell::new(3, 3);
        let street = Segment::new(lattice, from, !runs_up);
        let junction = if at_the_far_end {
            street.other_end(from)
        } else {
            from
        };
        let way = CarsComingBy::new(lattice, &street, junction).expect("a road has both ways");
        let ground = lattice.grid().rect_of(street.tile_rect());
        let (low, high) = if runs_up {
            (ground.position.y(), ground.end().y())
        } else {
            (ground.position.x(), ground.end().x())
        };
        let across = if runs_up {
            ground.center().x()
        } else {
            ground.center().y()
        };
        Self {
            way,
            at: if at_the_far_end { high } else { low },
            direction: if at_the_far_end { 1.0 } else { -1.0 },
            runs_up,
            middle: across,
            map,
        }
    }

    fn every() -> [Self; 4] {
        [(true, false), (true, true), (false, false), (false, true)]
            .map(|(runs_up, far)| Self::at(runs_up, far))
    }

    /// A place on the street's middle, `off` px past the crosswalk, on the side she comes from: below 0 on the cars'.
    fn her(&self, off: f64) -> Vec2 {
        let along = self.at + self.direction * off;
        if self.runs_up {
            Vec2::new(self.middle, along)
        } else {
            Vec2::new(along, self.middle)
        }
    }

    fn place(&self, open: &Open, seen_from: Vec2) -> Option<Vec2> {
        let today = Today::new(&self.map);
        let city = CityNow {
            map: &self.map,
            today: &today,
        };
        self.way.place_for_one(city, open, seen_from, SIGHT, REACH)
    }

    fn nose(&self) -> f64 {
        VehicleFootprint::of(CROWD_CAR).half_length(self.runs_up)
    }
}

#[test]
fn it_comes_down_the_street_to_the_crosswalk() {
    for crosswalk in Crosswalk::every() {
        let lane = crosswalk.way.lane();
        assert_eq!(lane.vertical, crosswalk.runs_up);
        assert_eq!(lane.direction, crosswalk.direction);
        let at = crosswalk.place(&Open::default(), crosswalk.her(600.0));
        let at = at.expect("she is far off");
        let along = if crosswalk.runs_up { at.y() } else { at.x() };
        let before = crosswalk.way.before_the_crosswalk(at);
        assert_eq!(before, (crosswalk.at - along) * crosswalk.direction);
        // Nearer by one try it could not stop before the box.
        let brakes = braking_distance(tuning::CAR_SPEED.x());
        let tries = (brakes / CarsComingBy::STEP).ceil();
        let whole = crosswalk.nose() + tries * 16.0;
        assert!(
            (before - whole).abs() < 1e-3,
            "{before} and not {whole} px before it"
        );
    }
}

#[test]
fn it_is_put_down_out_of_her_sight_and_within_reach() {
    for crosswalk in Crosswalk::every() {
        let mut nearest = f64::INFINITY;
        for step in -4..28 {
            let her = crosswalk.her(f64::from(step) * 25.0);
            if let Some(at) = crosswalk.place(&Open::default(), her) {
                nearest = nearest.min(at.distance_to(her));
                let along = if crosswalk.runs_up { her.y() } else { her.x() };
                let there = if crosswalk.runs_up { at.y() } else { at.x() };
                assert!((along - there) * crosswalk.direction <= REACH, "{at:?}");
                assert!(crosswalk.way.before_the_crosswalk(at) > 0.0, "{at:?}");
                // It is outside every junction, its tail too, or it would stand on the crossing street.
                let tail = at - crosswalk.way.lane().heading() * crosswalk.nose();
                let lattice = crosswalk.map.lattice();
                for corner in (0..8).flat_map(|x| (0..8).map(move |y| Cell::new(x, y))) {
                    let held = lattice.grid().rect_of(lattice.box_rect(corner));
                    assert!(!held.has_point(tail), "{at:?} in the box at {corner:?}");
                }
            }
        }
        assert!(nearest > SIGHT, "{nearest}");
        assert!(nearest < SIGHT + 200.0, "and it is tried near: {nearest}");
        let far = crosswalk.her(REACH + 100.0);
        assert_eq!(crosswalk.place(&Open::default(), far), None);
    }
}

/// Her sight is a circle: one who stands beside the street sees less of it, and one far beside it none.
#[test]
fn beside_the_street_her_sight_reaches_less_far_along_it() {
    let crosswalk = Crosswalk::at(true, false);
    let aside = |off: f64, beside: f64| crosswalk.her(off) + Vec2::new(beside, 0.0);
    let straight = crosswalk.place(&Open::default(), aside(300.0, 0.0));
    let beside = crosswalk.place(&Open::default(), aside(300.0, 400.0));
    let before = |at: Option<Vec2>| crosswalk.way.before_the_crosswalk(at.expect("a place"));
    assert!(before(beside) < before(straight));
    let none_of_it = crosswalk.place(&Open::default(), aside(0.0, SIGHT + 100.0));
    let far_off = crosswalk.place(&Open::default(), crosswalk.her(600.0));
    assert_eq!(before(none_of_it), before(far_off));
}

#[test]
fn it_stands_behind_no_shut_ground() {
    for crosswalk in Crosswalk::every() {
        let her = crosswalk.her(100.0);
        let open = Open::default();
        let place = crosswalk.place(&open, her).expect("an open street");
        // Ground half way between the place and the crosswalk, in the numbers of the screen.
        let along = if crosswalk.runs_up {
            place.y()
        } else {
            place.x()
        };
        let half = (along + crosswalk.at) * 0.5;
        let shut = Open {
            shut: Some((half - 16.0, half + 16.0)),
            ..Open::default()
        };
        assert_eq!(crosswalk.place(&shut, her), None);
        // The first thing asked about is from the crosswalk to the first place tried, and a px to each side.
        let asked = open.asked.borrow();
        let line = crosswalk.at - crosswalk.direction * crosswalk.nose();
        let (low, high) = asked[0];
        assert!(low < high);
        let near = if crosswalk.direction > 0.0 {
            high - 1.0
        } else {
            low + 1.0
        };
        assert!((near - line).abs() < 1e-3, "{near} and not {line}");
    }
}

fn brought() -> BroughtCars {
    let mut brought = BroughtCars::default();
    let lattice = bare_streets().lattice().clone();
    let street = Segment::new(&lattice, Cell::new(3, 3), false);
    brought.wait_at(CarsComingBy::new(&lattice, &street, Cell::new(3, 3)));
    brought
}

#[test]
fn the_first_car_waits_and_those_that_follow_do_not() {
    let mut cars = brought();
    assert!(cars.wanted().is_some());
    cars.put_down(CarId(4));
    assert!(cars.holds_back(CarId(4)) && !cars.holds_back(CarId(5)));
    cars.send_by(true);
    assert!(!cars.holds_back(CarId(4)));
    cars.put_down(CarId(5));
    assert!(!cars.holds_back(CarId(5)), "the next drives at once");
    assert!(cars.wanted().is_some());
    cars.send_by(false);
    assert!(cars.wanted().is_none(), "the one on its way is the last");
}

#[test]
fn a_car_taken_off_the_street_waits_no_more_and_an_end_brings_none() {
    let mut cars = brought();
    cars.put_down(CarId(4));
    cars.is_gone(CarId(5));
    assert!(cars.holds_back(CarId(4)));
    cars.is_gone(CarId(4));
    assert!(!cars.holds_back(CarId(4)));
    cars.put_down(CarId(6));
    cars.end();
    assert!(!cars.holds_back(CarId(6)));
    assert!(cars.wanted().is_none());
    assert!(BroughtCars::default().wanted().is_none());
}

#[test]
fn a_refused_place_is_asked_again_after_a_quarter_second_and_no_sooner() {
    let mut cars = brought();
    assert!(cars.is_due(0.1), "the first is looked for at once");
    assert!(!cars.is_due(0.125));
    assert!(cars.is_due(0.125));
    assert!(!cars.is_due(0.2));
    cars.put_down(CarId(0));
    assert!(cars.is_due(0.01), "after one was put down, at once");
    assert!(!cars.is_due(0.2));
    let lattice = bare_streets().lattice().clone();
    let street = StreetId {
        junction: Cell::new(3, 3),
        runs_up: false,
    };
    let street = Segment::new(&lattice, street.junction, !street.runs_up);
    cars.wait_at(CarsComingBy::new(&lattice, &street, Cell::new(3, 3)));
    assert!(cars.is_due(0.01), "and for a new wait");
}

/// Each car's own draws begin from the engine's hash of its lane and of how many were brought before it.
#[test]
fn each_car_brought_draws_from_its_lane_and_its_turn() {
    let mut cars = brought();
    assert_eq!(cars.seed(LaneKey(7)), hash_cell(Cell::new(7, 0)));
    cars.put_down(CarId(0));
    assert_eq!(cars.seed(LaneKey(7)), hash_cell(Cell::new(7, 1)));
    cars.send_by(true);
    let lattice = bare_streets().lattice().clone();
    let street = Segment::new(&lattice, Cell::new(3, 3), false);
    cars.wait_at(CarsComingBy::new(&lattice, &street, Cell::new(3, 3)));
    assert_eq!(cars.seed(LaneKey(7)), hash_cell(Cell::new(7, 0)));
}
