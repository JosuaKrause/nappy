//! The table of places beside and in front of a car that is let go, on three widths of road, straight on and committed
//! to turns: the car's half of `tests/way_table_rig.gd`. What it hands the question about her is read with the way's
//! own `touches()`, a value of a contract, and held against the box the car itself drives along its turn; whether that
//! question answers by it is `finding-the-way`'s.

use super::super::super::turn::CarTurn;
use super::lent::Round;
use super::*;
use base::{CitySizes, HerGround, StreetSizes, VehicleFootprint};
use ports::{HerOnTheStreet, PastHerAnswer};

/// px beside the car's line, toward the road's middle, and toward its own curb below 0.
const BESIDE: [f64; 13] = [
    0.0, 10.0, 18.0, 28.0, 29.5, 32.0, 40.0, -10.0, -18.0, -28.0, -29.5, -32.0, -40.0,
];
/// px in front of its nose.
const AHEAD: [f64; 5] = [0.0, 10.0, 40.0, 60.0, 90.0];
/// Her body and her stroller are touched by a car whose line passes closer than this to where she stands, and are clear
/// of one that passes this far off; between the two it is one side of her and not the other.
const TOUCHED_WITHIN: f64 = 30.0;
const CLEAR_FROM: f64 = 40.0;
/// Short of the reach by this much a place is inside it however the way along an arc is stepped.
const EDGE: f64 = 6.0;

#[derive(Clone, Copy, Debug, PartialEq)]
enum Way {
    Straight,
    RoundSoon,
    RoundLater,
    InItsArc,
    IntoASideStreet,
}

/// Roads of 64 px, narrower than any of the game's, and the game's of 96 across the screen and 128 up it.
fn roads() -> [(StreetLattice, bool, f64); 3] {
    let game = CitySizes::of_the_game();
    let street = StreetSizes::new(64, 64, 2, 2);
    let rows = game
        .house_rows()
        .min((8 - tuning::ALLEY_WIDTH_TILES) / 4 * 2);
    let narrow = CitySizes::new(
        Cell::ONE * 8,
        Cell::ONE * 32,
        &street,
        &street,
        rows,
        game.archways(),
        game.roof_reach(),
    );
    let players = StreetLattice::new(&game, None);
    [
        (StreetLattice::new(&narrow, None), true, 64.0),
        (players.clone(), false, 96.0),
        (players, true, 128.0),
    ]
}

/// A road a car is let go on: its lattice, what a car keeps of it, and the streets a car is lent.
struct Road {
    lattice: StreetLattice,
    sizes: Rc<CarSizes>,
    round: Round,
}

impl Road {
    fn new(lattice: &StreetLattice) -> Self {
        Self {
            lattice: lattice.clone(),
            sizes: Rc::new(CarSizes::new(lattice, &PictureSizes::default())),
            round: Round::new(bare_streets()),
        }
    }
}

/// A car standing in a lane of the third street, committed to the turn `way` names, its middle so that `ahead` px
/// before its nose is the middle of a block.
fn let_go(road: &Road, runs_up: bool, direction: f64, way: Way, ahead: f64) -> (Car, LaneNow) {
    let lattice = &road.lattice;
    let mut car = Car::new(Rc::clone(&road.sizes));
    car.run_along(runs_up);
    let street = lattice.streets(runs_up).clone();
    let crossing = lattice.cross_streets(runs_up);
    let offset = CrowdLanes::road_lane(&street, direction);
    let center = CrowdLanes::lane_center(&street, 3, offset);
    let toward_the_middle = base::floats::signf(street.middle_px(3) - center);
    let mid_block = crossing.end_px(3) + crossing.block() as f64 * 32.0 * 0.5;
    let mut along = mid_block - direction * (car.nose() + ahead);
    let lays = car.sizes.streets.lays();
    let entry = |lane: &LaneNow| LaneOfATurn {
        runs_up: lane.runs_up,
        corridor: lane.corridor,
        lane: lane.lane,
        direction: lane.direction,
    };
    let mut its = LaneNow {
        place: world(runs_up, along, center),
        heading: world(runs_up, direction, 0.0),
        lane: offset,
        center,
        speed: 0.0,
        cruise: tuning::CAR_SPEED.x(),
        ..super::lane(runs_up, along, direction)
    };
    let into_the_side_street = |its: &LaneNow| {
        let band = if direction > 0.0 { 4 } else { 3 };
        lays.into_an_arm(entry(its), center, band, -toward_the_middle)
    };
    if way == Way::IntoASideStreet {
        // 10 px short of where its arc begins.
        along = into_the_side_street(&its).entry_along() - direction * 10.0;
        its.place = world(runs_up, along, center);
    }
    let turn: Option<CarTurn> = match way {
        Way::Straight => None,
        Way::IntoASideStreet => Some(into_the_side_street(&its)),
        _ => {
            let run_up = match way {
                Way::RoundSoon => 10.0,
                Way::RoundLater => 70.0,
                _ => 0.0,
            };
            let at = along + direction * run_up;
            Some(lays.about_face(entry(&its), center, at, None))
        }
    };
    if let Some(turn) = turn {
        its.turn = Some(turn.now());
        its.run_up = base::floats::maxf(0.0, (turn.entry_along() - along) * direction);
        car.turn = Some(turn);
    }
    (car, its)
}

/// Whether the car asks about a way that touches somebody who stands at `at`, and whether its own box, along its run-up,
/// its arc and the lane it lands in, comes over her within the reach it asks for.
fn asks_and_comes_over(road: &mut Road, mut car: Car, its: &LaneNow, at: Vec2) -> (bool, bool) {
    let horn_seconds = tuning::car_horn_time(road.lattice.streets(its.runs_up).road_px());
    let offset = at - its.place;
    let forward = its.heading;
    let ahead = offset.dot(forward);
    let across = offset.dot(Vec2::new(-forward.y(), forward.x()));
    let within = travel_speeding_up(horn_seconds, 0.0, its.cruise) - EDGE;
    let comes_over = car.way_to(its, ahead, across, within, 1.0) < f64::INFINITY;
    let her = HerGround::new(at);
    let on_the_street = HerOnTheStreet {
        ground: her,
        going: Vec2::ZERO,
        crossings: Vec::new(),
        horn_seconds,
    };
    let round = &mut road.round;
    round.says.may_set_off = false;
    round.says.of = PastHerAnswer {
        pace: 40.0,
        ..PastHerAnswer::NOTHING
    };
    round.says.reaches.borrow_mut().clear();
    round.says.set_off_ways.borrow_mut().clear();
    round.with(|streets| car.way_past(its, streets, &on_the_street));
    let asked = round.says.set_off_ways.borrow();
    let reaches = round.says.reaches.borrow();
    let asks = asked
        .iter()
        .zip(reaches.iter())
        .any(|(way, reach)| way.touches(&her, *reach, her.middle(), her.stroller()));
    (asks, comes_over)
}

/// The place of the table `beside` the car's line, toward the road's middle, and `ahead` px before its nose.
fn of_the_table(road: &Road, car: &Car, its: &LaneNow, beside: f64, ahead: f64) -> Vec2 {
    let street = road.lattice.streets(its.runs_up);
    let toward_the_middle = base::floats::signf(street.middle_px(3) - its.center);
    let along = its.along() + its.direction * (car.nose() + ahead);
    world(its.runs_up, along, its.center + toward_the_middle * beside)
}

/// Places on and beside what a turning car drives over, `every` px apart: its run-up, its arc and the lane it lands in.
fn along_its_turn(car: &Car, its: &LaneNow, every: f64) -> Vec<Vec2> {
    let turn = car.turn.as_ref().expect("it turns");
    let steps = |length: f64| {
        (0..)
            .map(move |step| f64::from(step) * every)
            .take_while(move |on| *on <= length)
    };
    let mut drives: Vec<(Vec2, Vec2)> = Vec::new();
    drives.extend(steps(its.run_up).map(|on| (its.place + its.heading * on, its.heading)));
    drives.extend(steps(turn.length()).map(|on| (turn.point_at(on), turn.heading_at(on))));
    let lands = (turn.lands_at(), turn.landing_heading());
    drives.extend(steps(tuning::CAR_ZEBRA_SIGHT).map(|on| (lands.0 + lands.1 * on, lands.1)));
    let beside = |(place, heading): (Vec2, Vec2)| {
        [-24.0, 0.0, 24.0].map(|off| place + heading.orthogonal() * off)
    };
    drives.into_iter().flat_map(beside).collect()
}

/// The table's places, those of `beside` by those of `ahead`, on each road, way and lane.
fn the_table(beside_at: &[f64], ahead_at: &[f64]) {
    for (lattice, runs_up, road) in roads() {
        assert_eq!(lattice.streets(runs_up).road_px(), road);
        let mut its = Road::new(&lattice);
        for direction in [1.0, -1.0] {
            for way in [
                Way::Straight,
                Way::RoundSoon,
                Way::RoundLater,
                Way::InItsArc,
                Way::IntoASideStreet,
            ] {
                let mut counts = [0, 0];
                for &beside in beside_at {
                    for &ahead in ahead_at {
                        let (car, lane) = let_go(&its, runs_up, direction, way, ahead);
                        let at = of_the_table(&its, &car, &lane, beside, ahead);
                        let (meets, comes_over) = asks_and_comes_over(&mut its, car, &lane, at);
                        assert!(
                            meets || !comes_over,
                            "a road of {road}, {direction}, {way:?}: its box comes over her at {beside} beside, {ahead} ahead"
                        );
                        counts[usize::from(meets)] += 1;
                        let is_one_side_only = (TOUCHED_WITHIN..CLEAR_FROM).contains(&beside.abs());
                        if way == Way::Straight && !is_one_side_only {
                            assert_eq!(
                                meets,
                                beside.abs() < TOUCHED_WITHIN,
                                "a road of {road}, {direction}: {beside} beside, {ahead} ahead"
                            );
                        }
                    }
                }
                assert!(
                    counts[0] > 0 && counts[1] > 0,
                    "a road of {road}, {direction}, {way:?}: {counts:?}"
                );
            }
        }
    }
}

#[test]
fn a_car_let_go_asks_about_a_way_that_covers_her_wherever_it_would_touch_her() {
    the_table(&[0.0, 28.0, 29.5, 40.0, -29.5, -40.0], &[0.0, 40.0, 90.0]);
}

#[test]
#[ignore = "the large set, asked for by `-- --ignored large`"]
fn large_every_place_of_the_table_of_a_car_let_go() {
    the_table(&BESIDE, &AHEAD);
}

/// Wherever a turning car's box comes over somebody within the reach of a car pulling off, along its run-up, round its
/// arc and down the lane it lands in, the way it asks about touches her.
fn all_along_its_turn(every: f64) {
    for (lattice, runs_up, road) in roads() {
        let mut its = Road::new(&lattice);
        for direction in [1.0, -1.0] {
            for way in [
                Way::RoundSoon,
                Way::RoundLater,
                Way::InItsArc,
                Way::IntoASideStreet,
            ] {
                let (car, lane) = let_go(&its, runs_up, direction, way, 0.0);
                let mut came_over = 0;
                for at in along_its_turn(&car, &lane, every) {
                    let (car, lane) = let_go(&its, runs_up, direction, way, 0.0);
                    let (meets, comes_over) = asks_and_comes_over(&mut its, car, &lane, at);
                    assert!(
                        meets || !comes_over,
                        "a road of {road}, {direction}, {way:?}: its box comes over her at {at:?} from {:?}",
                        lane.place
                    );
                    came_over += u32::from(comes_over);
                }
                assert!(
                    came_over > 20,
                    "a road of {road}, {direction}, {way:?}: {came_over}"
                );
            }
        }
    }
}

#[test]
fn a_turning_car_asks_about_every_place_its_box_comes_over() {
    all_along_its_turn(12.0);
}

#[test]
#[ignore = "the large set, asked for by `-- --ignored large`"]
fn large_a_turning_car_asks_about_every_place_its_box_comes_over() {
    all_along_its_turn(3.0);
}

/// A half turn that comes back at her: she stands behind it on the line of the lane it lands in.
#[test]
fn a_car_turning_round_back_at_her_asks_about_a_way_that_comes_to_her() {
    for (lattice, runs_up, road) in roads() {
        // A road of 64 px has no half turn a car stays on the road in.
        if road == 64.0 {
            continue;
        }
        let mut its = Road::new(&lattice);
        for direction in [1.0, -1.0] {
            let street = lattice.streets(runs_up);
            let own = CrowdLanes::lane_center(street, 3, CrowdLanes::road_lane(street, direction));
            let back =
                CrowdLanes::lane_center(street, 3, CrowdLanes::road_lane(street, -direction));
            let beside = (back - own).abs();
            let nose = VehicleFootprint::of("crowd_car").half_length(runs_up);
            let behind = -nose - 60.0;
            let [straight, round] = [Way::Straight, Way::RoundSoon].map(|way| {
                let (car, lane) = let_go(&its, runs_up, direction, way, behind);
                let at = of_the_table(&its, &car, &lane, beside, behind);
                asks_and_comes_over(&mut its, car, &lane, at).0
            });
            assert!(round && !straight, "{road} {direction}: {round} {straight}");
        }
    }
}

/// Speeding up toward a half turn that begins short of her, it sounds no horn: its way turns off before her.
#[test]
fn a_car_speeding_up_toward_a_turn_short_of_her_is_silent() {
    for (lattice, runs_up, road) in roads() {
        let sizes = CarSizes::new(&lattice, &PictureSizes::default());
        let mut car = Car::new(Rc::new(sizes));
        car.run_along(runs_up);
        car.speeding_up = true;
        let street = lattice.streets(runs_up);
        let offset = CrowdLanes::road_lane(street, 1.0);
        let center = CrowdLanes::lane_center(street, 3, offset);
        let its = LaneNow {
            place: world(runs_up, 700.0, center),
            lane: offset,
            center,
            speed: 0.0,
            cruise: tuning::CAR_SPEED.x(),
            ..super::lane(runs_up, 700.0, 1.0)
        };
        let seconds = tuning::car_horn_time(road);
        let reach = travel_speeding_up(seconds, 0.0, its.cruise);
        let her = world(runs_up, 700.0 + car.nose() + reach - 10.0, center);
        assert!(car.sounds_it(&its, her, seconds), "{road}: straight at her");
        let lays = car.sizes.streets.lays();
        let entry = LaneOfATurn {
            runs_up,
            corridor: its.corridor,
            lane: offset,
            direction: 1.0,
        };
        let turn = lays.about_face(entry, center, 710.0, None);
        let mut turning = its.clone();
        turning.turn = Some(turn.now());
        turning.run_up = turn.entry_along() - 700.0;
        car.turn = Some(turn);
        assert!(!car.sounds_it(&turning, her, seconds), "{road}: turning");
    }
}
