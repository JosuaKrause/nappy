//! Cars that drive on drawn streets, a few at a time, through the keeper's whole step: who is ahead in a lane, whose a
//! junction is and what a barrier leaves of the road is decided there, and none of it by a car alone.

mod boxes;
mod figures;
mod turning;

use super::bare_streets;
use crate::cars::Arcs;
use crate::cars::on_the_street::coordinate;
use crate::keeper::Keeper;
use crate::walkers::{Curbs, Huts, Kit};
use base::crowd_numbers::world;
use base::{Cell, Rect, StreetLattice, Vec2, VehicleFootprint, tuning};
use facts::{
    BodyOwner, CityMap, CityNow, CrowdLanes, Gates, Moves, Today, TrafficSignals, WorldMap as _,
};
use ports::{
    AroundTheCrowd, CarId, Crowd, CrowdId, CrowdView, FakePastHer, FakeWays, HerNow, HerOrder,
    LaneBodyNow, PastHerAnswer, Told,
};
use rows::{EventCatalogue, PictureSizes};
use std::rc::Rc;

const STEP: f64 = 1.0 / 30.0;
/// It is to stand where it is.
const STAND: PastHerAnswer = PastHerAnswer {
    room: 0.0,
    pace: 0.0,
    may_set_off: false,
    is_worked_out: true,
    ..PastHerAnswer::NOTHING
};

struct Street {
    map: CityMap,
    today: Today,
    kit: Kit,
    keeper: Keeper,
    huts: Huts,
    moves: Moves,
    lights: TrafficSignals,
    gates: Gates,
    turns: Arcs,
    /// What she means to every car.
    past_her: FakePastHer,
    her: Option<HerNow>,
    /// Where the crowd's field lies: a car that leaves it is set down elsewhere.
    focus: Vec2,
    orders: Vec<HerOrder>,
    told: Vec<Told>,
    /// The picture, where it is not the whole city.
    picture: Option<Rect>,
}

impl Street {
    fn new() -> Self {
        Self::on(bare_streets())
    }
    fn on(map: CityMap) -> Self {
        let kit = Kit::new(&map, &PictureSizes::default());
        let lattice = Rc::new(map.lattice().clone());
        let catalogue = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let boom = catalogue.by_id("checkpoint_gate").expect("a boom");
        Self {
            keeper: Keeper::new(
                &map,
                boom,
                Curbs::new(&map, kit.curb_grounds()),
                Box::new(kit.places_of_cars()),
            ),
            huts: Huts::new(&lattice),
            moves: Moves::default(),
            lights: TrafficSignals::new(&map),
            gates: Gates::default(),
            turns: Arcs::new(&lattice),
            past_her: FakePastHer::default(),
            today: Today::new(&map),
            her: None,
            focus: Vec2::new(lattice.up().middle_px(5), lattice.across().middle_px(5)),
            orders: Vec::new(),
            told: Vec::new(),
            picture: None,
            kit,
            map,
        }
    }
    fn lattice(&self) -> &StreetLattice {
        self.map.lattice()
    }
    fn asked<T>(&mut self, ask: impl FnOnce(&mut Keeper, &mut AroundTheCrowd<'_>) -> T) -> T {
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        let everything = Rect::at(Vec2::ZERO, city.world_size()).grow(1000.0);
        let picture = self.picture.unwrap_or(everything);
        let view = CrowdView {
            drawn: picture,
            shown: picture,
            square: everything,
        };
        let focus = self.focus;
        let mut around = AroundTheCrowd {
            city,
            lights: &mut self.lights,
            gates: &mut self.gates,
            moves: &mut self.moves,
            huts: &mut self.huts,
            ways: &FakeWays::default(),
            turns: &self.turns,
            past_her: &self.past_her,
            view: &view,
            focus: Some(&focus),
            shot: None,
            lands: None,
            makes: &self.kit,
        };
        ask(&mut self.keeper, &mut around)
    }
    /// A car in the street `corridor`, its middle at `along`, that goes `direction`.
    fn car(
        &mut self,
        runs_up: bool,
        corridor: i64,
        along: f64,
        direction: f64,
        speed: f64,
    ) -> CarId {
        let street = self.lattice().streets(runs_up);
        let lane = CrowdLanes::road_lane(street, direction);
        let place = world(
            runs_up,
            along,
            CrowdLanes::lane_center(street, corridor, lane),
        );
        let heading = world(runs_up, direction, 0.0);
        let made = self.asked(|keeper, around| {
            keeper.add_an_actor(around, true, place, heading, Some(speed), 11)
        });
        match made {
            Ok(CrowdId::Car(car)) => car,
            other => panic!("no car: {other:?}"),
        }
    }
    fn step(&mut self) {
        let her = self.her.clone();
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        self.asked(|keeper, around| {
            keeper.step(around, her.as_ref(), STEP, &mut orders, &mut told);
        });
        self.orders = orders;
        self.told = told;
    }
    fn now(&self, car: CarId) -> LaneBodyNow {
        let bodies = self.keeper.bodies();
        let its = bodies.into_iter().find(|now| now.id == CrowdId::Car(car));
        its.expect("the car is on the street").clone()
    }
    /// It comes to a stand for her, who is on the road some way before it.
    fn stops(&mut self, car: CarId) {
        let ahead = self.now(car).place + Vec2::DOWN * 150.0;
        self.her = Some(HerNow::standing(ahead, Vec2::DOWN));
        self.past_her = FakePastHer(STAND);
        for _ in 0..30 {
            self.step();
        }
        assert_eq!(self.now(car).speed, 0.0);
    }
    fn shut_the_road(&mut self, runs_up: bool, corridor: i64, along: f64) {
        let street = self.lattice().streets(runs_up).clone();
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        let tiles: Vec<Cell> = street
            .road_lanes()
            .iter()
            .map(|lane| CrowdLanes::lane_center(&street, corridor, *lane))
            .map(|across| city.world_to_tile(world(runs_up, along, across)))
            .collect();
        // One owner to a row: tiles obstructed again for an owner replace what it had.
        self.today
            .obstruct_tiles(BodyOwner::Garbage(along as _), &tiles, false);
    }
}

#[test]
fn a_car_behind_a_slower_one_keeps_its_gap_and_comes_down_to_its_speed() {
    for runs_up in [false, true] {
        let mut street = Street::new();
        let begins = street.lattice().cross_streets(runs_up).start_px(5) - 300.0;
        let slow = street.car(runs_up, 5, begins + 200.0, 1.0, 130.0);
        let fast = street.car(runs_up, 5, begins, 1.0, 185.0);
        let least = VehicleFootprint::of("crowd_car").least_gap(runs_up);
        for step in 0..150 {
            street.step();
            let gap = street.now(slow).along - street.now(fast).along;
            assert!(gap >= least - 0.01, "{gap} at step {step}");
            // It has not come to the junction yet, where it stands for want of room beyond.
            if step == 45 {
                let speed = street.now(fast).speed;
                assert!(speed < 135.0, "{speed}");
            }
        }
        assert!((street.now(slow).speed - 130.0).abs() < 0.01);
    }
}

/// Two that come to a box from crossing streets go through one after the other, and of two as near the one from the right
/// goes first.
#[test]
fn one_car_at_a_time_goes_through_a_junction_and_the_one_from_the_right_first() {
    for down in [-1.0, 1.0] {
        for right in [-1.0, 1.0] {
            let mut street = Street::new();
            let middle = |runs_up: bool| street.lattice().cross_streets(runs_up).middle_px(5);
            let (up_at, across_at) = (middle(true) - down * 260.0, middle(false) - right * 260.0);
            let one = street.car(true, 5, up_at, down, 140.0);
            let two = street.car(false, 5, across_at, right, 140.0);
            let mut first = None;
            let mut are_through = [false; 2];
            for _ in 0..450 {
                street.step();
                let (one, two) = (street.now(one), street.now(two));
                let is_in = |now: &LaneBodyNow| {
                    let crossing = street.lattice().cross_streets(now.runs_up);
                    let from_the_middle = if now.runs_up {
                        now.place.y()
                    } else {
                        now.place.x()
                    };
                    (from_the_middle - crossing.middle_px(5)).abs() < now.nose + 40.0
                };
                assert!(!(is_in(&one) && is_in(&two)), "both are in the box");
                let is_past = |now: &LaneBodyNow, begun: f64| {
                    let at = coordinate(now.place, now.runs_up);
                    (at - begun).abs() > 340.0
                };
                are_through[0] |= is_past(&one, up_at);
                are_through[1] |= is_past(&two, across_at);
                if first.is_none() && (is_in(&one) || is_in(&two)) {
                    first = Some(is_in(&one));
                }
            }
            // The one that goes down has the one that comes from the west on its right, and so on round.
            assert_eq!(first, Some(down != right), "down {down}, right {right}");
            assert_eq!(are_through, [true; 2]);
        }
    }
}

/// `test_car_before_a_shut_road.gd`: wherever in the block the road is shut, both cars that come to it turn and come away,
/// none stands for long, none turns its heading on the spot, and no corner comes over a curb in the street.
#[test]
fn cars_before_a_shut_road_turn_and_come_away() {
    let its = VehicleFootprint::of("crowd_car");
    for runs_up in [false, true] {
        for rows in 1..9 {
            let mut street = Street::new();
            let crossing = street.lattice().cross_streets(runs_up).clone();
            let past = crossing.end_px(4);
            street.shut_the_road(runs_up, 5, past + (f64::from(rows) + 0.5) * 32.0);
            let begins = crossing.start_px(4) - 200.0;
            let cars = [0.0, 180.0].map(|back| street.car(runs_up, 5, begins - back, 1.0, 140.0));
            let own = street.lattice().streets(runs_up).clone();
            let (middle, half) = (own.middle_px(5), own.road_px() * 0.5);
            let mut stands = [0.0_f64; 2];
            let mut turned = [false; 2];
            let mut is_away = [false; 2];
            let mut was = cars.map(|car| street.now(car));
            for step in 0..900 {
                street.step();
                for (which, car) in cars.into_iter().enumerate() {
                    let now = street.now(car);
                    // It is set down elsewhere as it leaves the crowd's field.
                    is_away[which] |= turned[which] && now.place.distance_to(street.focus) > 600.0;
                    if is_away[which] {
                        continue;
                    }
                    let said = format!("up {runs_up}, {rows} rows, {car:?}, step {step}: {now:?}");
                    stands[which] = if now.speed < 1.0 {
                        stands[which] + STEP
                    } else {
                        0.0
                    };
                    assert!(stands[which] < 8.0, "stands for good, {said}");
                    assert!(
                        now.heading.dot(was[which].heading) > 0.5,
                        "on the spot, {said}"
                    );
                    turned[which] |= now.turn.is_some();
                    let along = if runs_up {
                        now.place.y()
                    } else {
                        now.place.x()
                    };
                    if now.is_in_the_arc && along > past + its.reach() {
                        for corner in [(1.0, 1.0), (1.0, -1.0), (-1.0, 1.0), (-1.0, -1.0)] {
                            let share = Vec2::new(corner.0, corner.1);
                            let at = now.place + its.place_in_it(now.heading, share);
                            let across = if runs_up { at.x() } else { at.y() };
                            assert!((across - middle).abs() <= half, "over the curb, {said}");
                        }
                    }
                    was[which] = now;
                }
            }
            assert_eq!(is_away, [true; 2], "up {runs_up}, {rows} rows");
        }
    }
}

/// She stands on the road before a car: it comes down for her, stands while its way touches her, and drives on after.
#[test]
fn a_car_stands_for_her_as_long_as_it_is_told_to() {
    let mut street = Street::new();
    let begins = street.lattice().across().end_px(4) + 60.0;
    let car = street.car(true, 5, begins, 1.0, 130.0);
    let here = street.now(car).place + Vec2::DOWN * 260.0;
    street.her = Some(HerNow::standing(here, Vec2::DOWN));
    street.past_her = FakePastHer(STAND);
    street.step();
    let slower = street.now(car).speed;
    assert!(
        (slower - (130.0 - tuning::CAR_BRAKE * STEP)).abs() < 0.01,
        "{slower}"
    );
    for _ in 0..60 {
        street.step();
    }
    let stood = street.now(car);
    assert_eq!(stood.speed, 0.0);
    // Nothing but its way over her holds it now.
    street.past_her = FakePastHer(PastHerAnswer {
        may_set_off: false,
        is_worked_out: true,
        ..PastHerAnswer::NOTHING
    });
    for _ in 0..60 {
        street.step();
    }
    assert_eq!(street.now(car).place, stood.place);
    street.her = None;
    street.past_her = FakePastHer::default();
    street.asked(|keeper, around| keeper.forget_her(around));
    for _ in 0..12 {
        street.step();
    }
    let speeds_up = street.now(car).speed;
    let grown = base::crowd_numbers::CAR_ACCELERATE * STEP * 12.0;
    assert!((speeds_up - grown).abs() < 0.01, "{speeds_up}");
    for _ in 0..33 {
        street.step();
    }
    assert!((street.now(car).speed - 130.0).abs() < 0.01);
}

/// `test_car_front.gd`: the front half of a car that drives ends the day, its rear half and one that stands do not; and
/// she hears one that comes at her first.
#[test]
fn a_car_warns_her_and_strikes_with_its_front_half_alone() {
    let is_struck = |street: &Street| {
        let struck = |told: &Told| matches!(told, Told::HardFail(_));
        street.told.iter().any(struck)
    };
    let warns = |street: &Street| {
        let warned = |order: &HerOrder| matches!(order, HerOrder::Warn(..));
        street.orders.iter().any(warned)
    };
    for (ahead, strikes, stands) in [
        (15.0, true, false),
        (-25.0, false, false),
        (15.0, false, true),
    ] {
        let mut street = Street::new();
        let begins = street.lattice().across().end_px(4) + 60.0;
        let car = street.car(true, 5, begins, 1.0, 130.0);
        if stands {
            street.stops(car);
        }
        let here = street.now(car).place + Vec2::DOWN * ahead;
        street.her = Some(HerNow::standing(here, Vec2::DOWN));
        street.step();
        assert_eq!(
            is_struck(&street),
            strikes,
            "{ahead} px ahead, stands: {stands}"
        );
    }
    let mut street = Street::new();
    let begins = street.lattice().across().end_px(4) + 60.0;
    let car = street.car(true, 5, begins, 1.0, 130.0);
    let on_the_road = street.now(car).place;
    let seconds = tuning::car_horn_time(street.lattice().up().road_px());
    let reach = 130.0 * seconds + street.now(car).nose;
    for (ahead, side, is_warned) in [
        (reach - 12.0, 0.0, true),
        (reach + 12.0, 0.0, false),
        (100.0, 40.0, true),
        (100.0, 50.0, false),
        (-60.0, 0.0, false),
    ] {
        street.her = Some(HerNow::standing(
            on_the_road + Vec2::new(side, ahead),
            Vec2::DOWN,
        ));
        let mut once = Street::new();
        once.car(true, 5, begins, 1.0, 130.0);
        once.her.clone_from(&street.her);
        once.step();
        assert_eq!(warns(&once), is_warned, "{ahead} px ahead, {side} beside");
        assert!(!is_struck(&once));
    }
}

/// What a step of `CARS` cars costs, timed from outside: a release build of the tests, run with `STEPS` in the
/// environment, less the same run of no steps. `WALKERS` is the share of the first day's walkers beside them, none
/// without it; with `HER` she stands on the sidewalk in the middle of a picture of the game's size.
#[test]
#[ignore = "a figure and no rule"]
fn what_the_steps_of_the_cars_cost() {
    let read = |name: &str| std::env::var(name).ok().and_then(|word| word.parse().ok());
    let cars: f64 = read("CARS").unwrap_or(34.0);
    let steps = read("STEPS").unwrap_or(9000.0) as u32;
    let mut street = Street::new();
    if std::env::var_os("HER").is_some() {
        let half = Vec2::new(384.0, 244.0);
        street.picture = Some(Rect::at(street.focus - half, half * 2.0));
        let beside = street.lattice().up().road_px() * 0.5 + 16.0;
        let here = street.focus + Vec2::new(beside, 64.0);
        street.her = Some(HerNow::standing(here, Vec2::DOWN));
    }
    let day = crate::keeper::DayOfTheCrowd {
        day: 1,
        focus: Some(street.focus),
        is_empty: false,
        is_city_view: false,
        walkers_uniformly: false,
        walkers_by: read("WALKERS").unwrap_or(0.0),
        cars_by: cars / tuning::crowd_cars(1) as f64,
    };
    let mut draws = base::Random::new(4242);
    street.asked(|keeper, around| keeper.start_day(around, None, &day, &mut draws));
    let bodies = street.keeper.bodies();
    let cars_made = bodies
        .iter()
        .filter(|one| matches!(one.id, CrowdId::Car(_)));
    let (cars_made, all) = (cars_made.count(), bodies.len());
    println!("{cars_made} cars and {} walkers", all - cars_made);
    assert_eq!(cars_made, cars as usize);
    for _ in 0..steps {
        street.step();
    }
}
