//! What the keeper tells a body and the road, and with which numbers: the length of a step to whoever counts time, what it
//! worked out of her to the cars and walkers it concerns, and each body to the road again once something of it changed.

use super::spy::{Log, Spy, said};
use super::*;
use facts::WorldMap;

impl Street {
    /// A spy that stands where it is put.
    pub(super) fn spy(&mut self, id: CrowdId, place: Vec2, heading: Vec2) -> Spy {
        Spy::new(self.body(id, place, heading))
    }
    pub(super) fn add(&mut self, spy: Spy) -> Log {
        let log = Rc::clone(&spy.log);
        self.keeper.bodies.push(Box::new(spy));
        self.keeper.sort_by_kind();
        log
    }
    fn walker_at(&mut self, number: u32, place: Vec2) -> Log {
        let spy = self.spy(CrowdId::Walker(WalkerId(number)), place, Vec2::DOWN);
        self.add(spy)
    }
    pub(super) fn step_of(
        &mut self,
        her: Option<&HerNow>,
        delta: f64,
    ) -> (Vec<HerOrder>, Vec<Told>) {
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        let keeper = &mut self.keeper;
        keeper.step(&mut around!(self), her, delta, &mut orders, &mut told);
        (orders, told)
    }
    fn road_on_the_road(&self, at: Vec2) -> f64 {
        let city = self.city();
        city.road_px_at(city.world_to_tile(at))
    }
}

/// The road keeps each body as it was told of it last: telling it of every body as it is now changes nothing where it has
/// been told of each since that body changed.
fn knows_everybody_as_they_are(street: &Street) {
    let kept = format!("{:?}", street.keeper.grounds.road);
    let mut told_again = street.keeper.grounds.road.clone();
    for body in &street.keeper.bodies {
        told_again.sees(body.now());
    }
    assert_eq!(kept, format!("{told_again:?}"));
}

#[test]
fn the_length_of_a_step_reaches_everybody_who_counts_time() {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    let him = street.walker_at(0, at);
    let spot = street.in_a_lane(true);
    let boom = spot + Vec2::new(street.keeper.car.stop_line_setback(false) - 8.0, 0.0);
    let gate = street.gates.add(GateState::new(boom, true));
    let car = street.car(0, spot.x());
    let mut car = Spy::new(car);
    car.body.is_at(spot);
    car.body.now.along = spot.x();
    let car = street.add(car);
    street.huts.huts = vec![GateId(0)];
    street.huts.huts_stand_at = vec![at + Vec2::new(0.0, 30.0)];
    street.huts.huts_seen_from = 100.0;
    let mut lights = street.lights.clone();
    street.step_of(None, 0.25);
    lights.advance(0.25);
    assert_eq!(format!("{:?}", street.lights), format!("{lights:?}"));
    let inside = street.keeper.grounds.field.well_inside();
    for log in [&him, &car] {
        assert_eq!(said(log, "quiet"), [format!("quiet 0.25 {inside:?}")]);
        assert_eq!(said(log, "step"), ["step 0.25"]);
    }
    assert_eq!(said(&him, "keep_in_line"), ["keep_in_line 0.25"]);
    assert_eq!(
        said(&him, "hut_ahead"),
        ["hut_ahead Some((GateId(0), 30.0))"]
    );
    assert_eq!(street.gates.gate(gate).held_for(), 0.25);
}

/// The parked cars wait by the steps' own lengths: the first is in at once, the next after the gap between two.
#[test]
fn the_parked_come_in_by_the_length_of_the_steps() {
    let mut street = Street::new();
    for number in 0..3 {
        let car = street.car(number, 300.0 + 900.0 * f64::from(number));
        street.push(car);
    }
    let area = Rect::at(Vec2::ZERO, Vec2::new(9000.0, 9000.0));
    street.keeper.park_cars_in(&mut around!(street), area);
    street.keeper.let_cars_in();
    let gap = Keeper::LET_IN_OVER / 3.0;
    let in_after = |street: &mut Street, delta: f64| {
        street.step_of(None, delta);
        street.keeper.bodies.len()
    };
    assert_eq!(in_after(&mut street, gap * 0.75), 1, "the first at once");
    assert_eq!(in_after(&mut street, gap * 0.75), 1, "not yet");
    assert_eq!(in_after(&mut street, gap * 0.5), 2);
}

/// A body that goes on by its plan is not stepped, and what lands on her is handed to the cars alone.
#[test]
fn a_quiet_body_is_not_stepped_and_only_cars_are_marked() {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    let mut walker = street.spy(CrowdId::Walker(WalkerId(0)), at, Vec2::DOWN);
    walker.quiet = true;
    let walker = street.add(walker);
    let spot = street.in_a_lane(true);
    let car = street.spy(CrowdId::Car(CarId(0)), spot, Vec2::RIGHT);
    let car = street.add(car);
    street.lands = Some(AllThatLands {
        her: HerGround::new(at),
        her_velocity: Vec2::ZERO,
        decay_rate: 1.0,
        sensitivity: 1.0,
        total: 7.0,
        decay_taken: 0.0,
    });
    street.step_of(None, 0.25);
    assert_eq!(said(&walker, "step"), [""; 0]);
    assert_eq!(said(&walker, "mark"), [""; 0]);
    assert_eq!(said(&car, "mark"), ["mark 7"]);
}

/// Whatever changes a body after the road last heard of it, the road is told of it again before anybody asks: after a
/// step of the bodies, after the booms, and after a car is told of her.
#[test]
fn the_road_hears_of_each_body_again_once_it_changed() {
    let mut street = Street::new();
    let spot = street.in_a_lane(true);
    let boom = spot + Vec2::new(60.0, 0.0);
    street.gates.add(GateState::new(boom, true));
    let mut car = street.spy(CrowdId::Car(CarId(0)), spot, Vec2::RIGHT);
    car.body.now.along = spot.x();
    car.body = car.body.going_at(100.0);
    street.add(car);
    street.keeper.index_the_queues();
    street.step_of(None, 0.25);
    assert!(street.now(0).place.x() > spot.x(), "it has moved");
    knows_everybody_as_they_are(&street);
    street.keeper.index_the_queues();
    street
        .keeper
        .stop_for_gates(&mut around!(street), None, 0.25);
    assert!(street.now(0).gate_hold < f64::INFINITY);
    knows_everybody_as_they_are(&street);
}

/// A walker on the road is heard of after his step too.
#[test]
fn the_road_follows_a_walker_who_crosses_it() {
    let mut street = Street::new();
    let across = street.map.lattice().across();
    let line = street.map.lattice().up().middle_px(4) - 60.0;
    let place = Vec2::new(line, across.middle_px(4));
    let over = ports::WalkOver {
        who: WalkerId(0),
        junction: Cell::new(4, 4),
        road: 4,
        road_runs_up: false,
        line,
        place,
        going: Vec2::DOWN,
        pace: 60.0,
        goes: 60.0,
        has_waited: 0.0,
    };
    street.keeper.grounds.road.sets_out(&over);
    let mut walker = street.spy(CrowdId::Walker(WalkerId(0)), place, Vec2::DOWN);
    walker.body = walker.body.going_at(60.0);
    walker.body.lane.direction = 1.0;
    walker.body.lane.runs_up = true;
    street.add(walker);
    street.step_of(None, 0.25);
    assert!(street.now(0).place.y() > place.y(), "he has moved");
    knows_everybody_as_they_are(&street);
}

/// Somebody at the curb of a crosswalk, so that the crowd knows something of her beyond where she is.
fn at_a_crosswalk() -> (Street, HerNow) {
    let (lattice, map) = streets_of(&CitySizes::of_the_game(), true);
    let street = Street::on(lattice, map);
    let up = street.map.lattice().up();
    let across = street.map.lattice().across();
    // On the sidewalk against the road of an up street, level with the paint over it, walking toward the road.
    let at = Vec2::new(
        up.start_px(4) + up.sidewalk_px() - 4.0,
        across.start_px(4) + 16.0,
    );
    let mut her = HerNow::standing(at, Vec2::RIGHT);
    her.velocity = Vec2::RIGHT * 90.0;
    (street, her)
}

#[test]
fn a_car_is_told_what_the_crowd_knows_of_her_and_the_wish_follows_by_the_step() {
    let (mut street, her) = at_a_crosswalk();
    let spot = street.in_a_lane(true);
    let car = street.spy(
        CrowdId::Car(CarId(0)),
        spot + (her.place - spot) * 0.9,
        Vec2::RIGHT,
    );
    let mut car = car;
    car.body = car.body.going_at(100.0);
    let car = street.add(car);
    let mut wish = CrosswalkWish::default();
    for step in 0..30 {
        car.borrow_mut().clear();
        street
            .keeper
            .tell_the_cars_of_her(&mut around!(street), &her, 0.25);
        wish.follow(0.25, &her, &street.city(), &street.lights);
        assert_eq!(street.keeper.crosswalk_wish(), &wish, "step {step}");
        let told = format!(
            "told_of_her {:?}",
            wish.her_on_the_street(&her, &street.city())
        );
        assert_eq!(said(&car, "told_of_her"), [told]);
    }
    let without = CrosswalkWish::default().her_on_the_street(&her, &street.city());
    assert_ne!(wish.her_on_the_street(&her, &street.city()), without);
}

#[test]
fn she_is_forgotten_by_the_wish_and_by_every_car() {
    let (mut street, her) = at_a_crosswalk();
    let spot = street.in_a_lane(true);
    let car = street.spy(CrowdId::Car(CarId(0)), spot, Vec2::RIGHT);
    let car = street.add(car);
    let walker = street.walker_at(0, her.place + Vec2::new(500.0, 0.0));
    for _ in 0..30 {
        street
            .keeper
            .tell_the_cars_of_her(&mut around!(street), &her, 0.25);
    }
    assert_ne!(street.keeper.crosswalk_wish(), &CrosswalkWish::default());
    car.borrow_mut().clear();
    walker.borrow_mut().clear();
    street.keeper.forget_her(&mut around!(street));
    assert_eq!(street.keeper.crosswalk_wish(), &CrosswalkWish::default());
    assert_eq!(said(&car, "told_of_nobody").len(), 1);
    assert_eq!(said(&walker, "told_of_nobody").len(), 0);
}

/// A car within a junction's sight and a block of her is told of her, and one farther off that there is nobody.
#[test]
fn a_car_is_told_of_her_from_a_junctions_sight_and_a_block() {
    let mut street = Street::new();
    let spot = street.in_a_lane(true);
    let reach = tuning::CAR_JUNCTION_SIGHT + street.map.lattice().longest_period_px();
    for (off, told) in [(reach - 1.0, true), (reach + 1.0, false), (40.0, true)] {
        street.keeper.bodies.clear();
        let mut car = street.spy(CrowdId::Car(CarId(0)), spot, Vec2::RIGHT);
        car.body = car.body.going_at(100.0);
        let car = street.add(car);
        let her = HerNow::standing(spot + Vec2::new(off, 0.0), Vec2::UP);
        street
            .keeper
            .tell_the_cars_of_her(&mut around!(street), &her, 0.25);
        assert_eq!(said(&car, "told_of_her").len() == 1, told, "{off}");
        assert_eq!(said(&car, "told_of_nobody").len() == 1, !told, "{off}");
    }
}

/// The horn's watch is wide enough for the widest road, and a car's horn is timed by the road under her.
#[test]
fn a_car_is_asked_for_its_horn_within_the_watch_and_timed_by_her_road() {
    let mut street = Street::new();
    let spot = street.spot(TileType::Road, 1000.0);
    let watch = tuning::car_horn_watch(street.map.lattice().widest_road_px());
    let seconds = tuning::car_horn_time(street.road_on_the_road(spot));
    for (off, asked) in [(watch - 1.0, true), (watch + 1.0, false)] {
        street.keeper.bodies.clear();
        let car = street.spy(
            CrowdId::Car(CarId(0)),
            spot - Vec2::new(off, 0.0),
            Vec2::RIGHT,
        );
        let car = street.add(car);
        let her = HerNow::standing(spot, Vec2::UP);
        street
            .keeper
            .tell_the_cars_of_her(&mut around!(street), &her, 0.25);
        street.step_her(&her);
        let horn = format!("horn {spot:?} {seconds}");
        assert_eq!(
            said(&car, "horn") == [horn],
            asked,
            "{off}: {:?}",
            car.borrow()
        );
    }
}

/// A horn she hears is told once, where she is, and is a horn's burst each time; one car's horn is enough to warn her.
#[test]
fn a_horn_is_told_once_and_warns_her_whichever_car_sounds_it() {
    let mut street = Street::new();
    let spot = street.spot(TileType::Road, 1000.0);
    let mut sounds = street.spy(
        CrowdId::Car(CarId(0)),
        spot - Vec2::new(150.0, 0.0),
        Vec2::RIGHT,
    );
    sounds.horn = true;
    let sounds = street.add(sounds);
    let quiet = street.spy(
        CrowdId::Car(CarId(1)),
        spot - Vec2::new(250.0, 0.0),
        Vec2::RIGHT,
    );
    street.add(quiet);
    let her = HerNow::standing(spot, Vec2::UP);
    let warned = HerOrder::Warn(Alert::Soon, Keeper::CAR_WARNING_HOLD, AlertSource::Crowd);
    let (orders, told) = street.step_her(&her);
    assert_eq!(
        (orders, told),
        (vec![warned.clone()], vec![Told::CarNearMiss(spot, 0.0)])
    );
    let (orders, told) = street.step_her(&her);
    assert_eq!((orders, told), (vec![warned], vec![]));
    let horn = Burst {
        intensity: tuning::CAR_HORN_INTENSITY,
        seconds: tuning::CAR_HORN_DURATION,
        inner: tuning::CAR_HORN_INNER_RADIUS,
        outer: tuning::CAR_HORN_OUTER_RADIUS,
    };
    assert_eq!(
        said(&sounds, "startle"),
        [format!("startle {horn:?}"), format!("startle {horn:?}")]
    );
}

/// On the road with nobody about she is told nothing: the mark stands until it is let go of on the sidewalk.
#[test]
fn with_nobody_about_she_is_shoved_and_warned_of_nothing() {
    let mut street = Street::new();
    let road = street.spot(TileType::Road, 1000.0);
    assert_eq!(
        street.step_her(&HerNow::standing(road, Vec2::UP)),
        (vec![], vec![])
    );
    let sidewalk = street.spot(TileType::Sidewalk, 1000.0);
    let stood_down = HerOrder::StandDown(AlertSource::Crowd);
    assert_eq!(
        street.step_her(&HerNow::standing(sidewalk, Vec2::UP)),
        (vec![stood_down], vec![])
    );
}

/// The hard fail of a car is told by this name, which the screens and the log read.
#[test]
fn a_car_that_runs_her_over_is_told_by_its_name() {
    let mut street = Street::new();
    let spot = street.spot(TileType::Road, 1000.0);
    let mut car = street.spy(
        CrowdId::Car(CarId(0)),
        spot - Vec2::new(20.0, 0.0),
        Vec2::RIGHT,
    );
    car.body = car.body.going_at(100.0);
    street.add(car);
    let (_, told) = street.step_her(&HerNow::standing(spot, Vec2::UP));
    let ends = [Told::CarStruck(0.0), Told::HardFail("car_strike".into())];
    assert_eq!(told, ends);
}

/// The strike's box is as wide as the car and no wider.
#[test]
fn a_car_passes_her_who_stands_just_beside_its_front() {
    let half = VehicleFootprint::of(CROWD_CAR).half_width(false);
    for (beside, struck) in [(half - 1.0, true), (half * 1.1, false)] {
        let mut street = Street::new();
        let spot = street.spot(TileType::Road, 1000.0);
        let mut car = street.spy(
            CrowdId::Car(CarId(0)),
            spot + Vec2::new(-20.0, -beside),
            Vec2::RIGHT,
        );
        car.body = car.body.going_at(100.0);
        street.add(car);
        street.step_her(&HerNow::standing(spot, Vec2::UP));
        assert_eq!(
            street.keeper.car_that_struck_her().is_some(),
            struck,
            "{beside}"
        );
    }
}

#[test]
fn a_walker_is_told_where_she_goes_only_while_she_goes_and_only_within_reach() {
    let mut street = Street::new();
    let here = Vec2::new(500.0, 1000.0);
    let far = tuning::CROWD_YIELD_DISTANCE + tuning::BUMP_CLEAR_RADIUS + 1.0;
    let near = street.walker_at(0, here + Vec2::new(0.0, far - 0.5));
    let beyond = street.walker_at(1, here + Vec2::new(0.0, far + 0.5));
    for (pace, going) in [
        (tuning::IDLE_SPEED_THRESHOLD, Vec2::ZERO),
        (
            tuning::IDLE_SPEED_THRESHOLD + 0.5,
            Vec2::LEFT * (tuning::IDLE_SPEED_THRESHOLD + 0.5),
        ),
    ] {
        near.borrow_mut().clear();
        let mut her = HerNow::standing(here, Vec2::LEFT);
        her.velocity = Vec2::LEFT * pace;
        street.step_her(&her);
        assert_eq!(
            said(&near, "make_way"),
            [format!("make_way {here:?} {going:?}")]
        );
    }
    assert_eq!(said(&beyond, "make_way").len(), 0);
}

/// Two she walks into shove her together, and each is moved out of her and steps on aside, away from her.
#[test]
fn two_at_once_shove_her_between_them_and_each_steps_aside() {
    let mut street = Street::new();
    let here = Vec2::new(500.0, 1000.0);
    let right = street.walker_at(0, here + Vec2::new(9.0, 0.0));
    let spy = street.spy(
        CrowdId::Walker(WalkerId(1)),
        here + Vec2::new(0.0, 9.0),
        Vec2::RIGHT,
    );
    let below = street.add(spy);
    let (orders, _) = street.step_her(&HerNow::standing(here, Vec2::UP));
    let both: Vec<Vec2> = orders
        .iter()
        .filter_map(|order| match order {
            HerOrder::Shove(by) => Some(*by),
            _ => None,
        })
        .collect();
    let shove = (Vec2::LEFT + Vec2::UP).normalized() * Keeper::BUMP_SHOVE_SPEED;
    assert_eq!(both.len(), 1);
    assert!(both[0].distance_to(shove) < 0.01, "{both:?}");
    for (log, away) in [(right, Vec2::RIGHT), (below, Vec2::DOWN)] {
        let (far, long) = (tuning::BUMP_STEP_ASIDE, tuning::BUMP_STEP_ASIDE_TIME);
        assert_eq!(
            said(&log, "step_aside"),
            [format!("step_aside {away:?} {far} {long}")]
        );
    }
}

/// One who stands where she stands is moved out of her to the side of the way he goes.
#[test]
fn one_on_her_very_place_is_moved_aside_of_his_own_way() {
    let mut street = Street::new();
    let here = Vec2::new(500.0, 1000.0);
    let log = street.walker_at(0, here);
    street.step_her(&HerNow::standing(here, Vec2::UP));
    let away = ports::bump_direction(Vec2::ZERO, Vec2::DOWN);
    let aside = said(&log, "step_aside");
    let want = format!(
        "step_aside {away:?} {} {}",
        tuning::BUMP_STEP_ASIDE,
        tuning::BUMP_STEP_ASIDE_TIME
    );
    assert_eq!(aside, [want]);
    let by = away * tuning::BUMP_CLEAR_RADIUS * (1.0 - Keeper::BUMP_PLAYER_SHARE);
    assert_eq!(said(&log, "pushed"), [format!("pushed {by:?}")]);
}

#[test]
fn every_third_car_a_step_is_told_who_is_on_the_road_before_it() {
    let mut street = Street::new();
    let spot = street.in_a_lane(true);
    let logs: Vec<Log> = (0..6)
        .map(|number| {
            let at = spot + Vec2::new(100.0 * f64::from(number), 0.0);
            let car = street.spy(CrowdId::Car(CarId(number)), at, Vec2::RIGHT);
            street.add(car)
        })
        .collect();
    let told = |logs: &[Log]| -> Vec<usize> {
        let asked = logs.iter().map(|log| said(log, "told_of_people").len());
        asked.collect()
    };
    let mut rounds = Vec::new();
    for _ in 0..3 {
        street
            .keeper
            .tell_the_cars_of_the_people(&mut around!(street));
        rounds.push(told(&logs));
    }
    assert_eq!(rounds[0], [0, 1, 0, 0, 1, 0]);
    assert_eq!(rounds[1], [0, 1, 1, 0, 1, 1]);
    assert_eq!(rounds[2], [1; 6]);
}

/// The old game's city takes steps before its first day, and which cars are asked goes on through them.
#[test]
fn the_steps_with_nobody_out_count_in_whose_turn_it_is() {
    for (steps, first_told) in [(0, 1), (1, 2), (2, 0), (3, 1), (5, 0)] {
        let mut street = Street::new();
        let spot = street.in_a_lane(true);
        let logs: Vec<Log> = (0..3)
            .map(|number| {
                let at = spot + Vec2::new(100.0 * f64::from(number), 0.0);
                let car = street.spy(CrowdId::Car(CarId(number)), at, Vec2::RIGHT);
                street.add(car)
            })
            .collect();
        street.keeper.nobody_was_out_for(steps);
        street
            .keeper
            .tell_the_cars_of_the_people(&mut around!(street));
        let told = logs
            .iter()
            .position(|log| !said(log, "told_of_people").is_empty());
        assert_eq!(told, Some(first_told), "after {steps} steps");
    }
}

/// `driving` cars that go and `standing` ones that stand, each near her and each using up a turn when asked; which of the
/// standing are asked for her in each of `steps` steps.
fn asked_in_turns(driving: u32, standing: u32, steps: usize) -> Vec<Vec<u32>> {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let logs: Vec<_> = (0..driving + standing)
        .map(|number| {
            let mut car = street.spy(CrowdId::Car(CarId(number)), at, Vec2::RIGHT);
            car.body = car
                .body
                .going_at(if number < driving { 100.0 } else { 0.0 });
            car.asks = true;
            street.add(car)
        })
        .collect();
    let her = HerNow::standing(at + Vec2::new(40.0, 0.0), Vec2::UP);
    (0..steps)
        .map(|_| {
            for log in &logs {
                log.borrow_mut().clear();
            }
            street
                .keeper
                .tell_the_cars_of_her(&mut around!(street), &her, 0.25);
            (driving..driving + standing)
                .filter(|number| !said(&logs[*number as usize], "told_of_her").is_empty())
                .map(|number| number - driving)
                .collect()
        })
        .collect()
}

/// Every driving car is asked, and the standing ones take turns with what is left of the most asked in a step, one at
/// least, going on where the last step stopped.
#[test]
fn the_driving_cars_leave_the_standing_ones_what_is_left_one_at_least() {
    let most = Keeper::MOST_ASKED;
    assert_eq!(asked_in_turns(most, 3, 4), [[0], [1], [2], [0]]);
    assert_eq!(asked_in_turns(most + 2, 3, 2), [[0], [1]]);
    assert_eq!(asked_in_turns(most - 2, 3, 3), [[0, 1], [0, 2], [1, 2]]);
}

/// The road knows a car as it is after it has answered to her or to who is on the road.
#[test]
fn the_road_hears_of_a_car_that_answers() {
    for speed in [0.0, 100.0] {
        let mut street = Street::new();
        let at = street.in_a_lane(true);
        let mut car = street.spy(CrowdId::Car(CarId(0)), at, Vec2::RIGHT);
        car.body = car.body.going_at(speed);
        car.then_moves = true;
        street.add(car);
        street.keeper.resolve_the_queues(&mut around!(street));
        street.keeper.index_the_queues();
        let her = HerNow::standing(at + Vec2::new(40.0, 0.0), Vec2::UP);
        street
            .keeper
            .tell_the_cars_of_her(&mut around!(street), &her, 0.25);
        assert_ne!(street.now(0).place, at);
        knows_everybody_as_they_are(&street);
    }
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    for number in 0..3 {
        let mut car = street.spy(CrowdId::Car(CarId(number)), at, Vec2::RIGHT);
        car.then_moves = true;
        street.add(car);
    }
    street.keeper.resolve_the_queues(&mut around!(street));
    street.keeper.index_the_queues();
    street
        .keeper
        .tell_the_cars_of_the_people(&mut around!(street));
    knows_everybody_as_they_are(&street);
}

/// A car's horn is timed by the road she is by, on the streets up the screen and across it alike.
#[test]
fn the_horn_is_timed_by_the_road_she_is_by() {
    let street = Street::new();
    let lattice = street.map.lattice();
    assert_ne!(lattice.up().road_px(), lattice.across().road_px());
    let up = Vec2::new(
        CrowdLanes::lane_center(lattice.up(), 4, CrowdLanes::road_lane(lattice.up(), 1.0)),
        (lattice.across().middle_px(3) + lattice.across().middle_px(4)) * 0.5,
    );
    for (at, road) in [
        (up, lattice.up().road_px()),
        (street.in_a_lane(true), lattice.across().road_px()),
    ] {
        let mut street = Street::new();
        let car = street.spy(CrowdId::Car(CarId(0)), at, Vec2::RIGHT);
        let car = street.add(car);
        let her = HerNow::standing(at, Vec2::UP);
        street
            .keeper
            .tell_the_cars_of_her(&mut around!(street), &her, 0.25);
        street.step_her(&her);
        let horn = format!("horn {at:?} {}", tuning::car_horn_time(road));
        assert_eq!(said(&car, "horn"), [horn]);
    }
}

/// Somebody a car cannot stop for, and who is still short of its way, is told to stand: he ends his plan, and nobody
/// else does. For every car asked from then on he stands, in the same step too, and for one asked in the step he is let go
/// he walks.
#[test]
fn who_is_told_to_stand_before_a_car_ends_his_plan_and_stands_for_the_next() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let line = street.map.lattice().up().middle_px(4) - 60.0;
    let middle = street.map.lattice().across().middle_px(4);
    street.stands(true, Vec2::new(line - 60.0, at.y()), Vec2::RIGHT, 150.0);
    let place = Vec2::new(line, at.y() + 21.0);
    let logs = [0, 1].map(|number| {
        let id = CrowdId::Walker(WalkerId(number));
        let mut him = street.spy(id, place, Vec2::UP);
        him.stands_as_told = true;
        street.add(him)
    });
    // Two cars far aside, so that the next one is asked in the same step as the first.
    for number in [90, 91] {
        let aside = at + Vec2::new(0.0, 4000.0 + 200.0 * f64::from(number));
        let car = street.spy(CrowdId::Car(CarId(number)), aside, Vec2::RIGHT);
        street.add(car);
    }
    // It comes the other way, in the lane beyond the first one's: the real car's state in a spy, which keeps what it
    // hears.
    let from = Vec2::new(line + 190.0, 2.0 * middle - at.y());
    let real = street.stands(true, from, Vec2::LEFT, 150.0);
    let now = street.now(real).clone();
    street.keeper.bodies.pop();
    let id = now.id;
    let mut car = street.spy(id, from, Vec2::LEFT);
    car.body.now = now;
    let hears = street.add(car);
    street.keeper.grounds.road.sets_out(&ports::WalkOver {
        who: WalkerId(0),
        junction: Cell::new(4, 4),
        road: 4,
        road_runs_up: false,
        line,
        place,
        going: Vec2::UP,
        pace: 60.0,
        goes: 60.0,
        has_waited: 0.0,
    });
    street.keeper.resolve_the_queues(&mut around!(street));
    street.keeper.index_the_queues();
    for _ in 0..Keeper::PEOPLE_ASKED_EVERY {
        street
            .keeper
            .tell_the_cars_of_the_people(&mut around!(street));
    }
    assert!(!said(&logs[0], "end_the_plan").is_empty());
    assert_eq!(said(&logs[1], "end_the_plan"), [""; 0]);
    let heard = said(&hears, "told_of_people");
    assert_eq!(heard.len(), 1, "asked once in these steps");
    assert!(
        heard[0].contains("room: inf,"),
        "he stands for it already: {heard:?}"
    );
    let CrowdId::Car(other) = id else {
        panic!("it is a car");
    };
    let waits =
        |street: &mut Street| street.keeper.grounds.road.road_before(other).room < f64::INFINITY;
    assert!(!waits(&mut street), "he stands, short of its way");
    let first = street.keeper.bodies[0].now().id;
    street
        .keeper
        .take_off_the_street(&mut around!(street), first);
    for step in 1..=Keeper::PEOPLE_ASKED_EVERY {
        street
            .keeper
            .advance_the_world(&mut around!(street), None, 0.1);
        let is_let_go = step == Keeper::PEOPLE_ASKED_EVERY;
        assert_eq!(waits(&mut street), is_let_go, "after {step} steps");
    }
}

/// The wish at the crosswalks goes by the length of the step.
#[test]
fn a_step_takes_the_wish_on_by_its_length() {
    let (mut street, her) = at_a_crosswalk();
    let mut wish = CrosswalkWish::default();
    let mut lights = street.lights.clone();
    for step in 0..40 {
        street.step_of(Some(&her), 0.05);
        lights.advance(0.05);
        wish.follow(0.05, &her, &street.city(), &lights);
        assert_eq!(street.keeper.crosswalk_wish(), &wish, "step {step}");
    }
}

/// The road knows the cars as they are once the junctions have told them, and once they have heard who is on it.
#[test]
fn the_road_follows_the_cars_through_a_junction() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let mut car = street.spy(CrowdId::Car(CarId(0)), at, Vec2::RIGHT);
    car.body.now.junction_ahead = Some((Cell::new(4, 4), 60.0));
    car.then_moves = true;
    street.add(car);
    street.keeper.resolve_the_queues(&mut around!(street));
    street.keeper.index_the_queues();
    street.keeper.give_way_at_junctions(&mut around!(street));
    assert_ne!(street.now(0).place, at);
    knows_everybody_as_they_are(&street);
}

/// A car is told who is on the road before it as the road has it.
#[test]
fn a_car_is_told_who_is_on_the_road_before_it() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let line = street.map.lattice().up().middle_px(4) - 60.0;
    let real = street.stands(true, Vec2::new(line - 120.0, at.y()), Vec2::RIGHT, 150.0);
    let now = street.now(real).clone();
    street.keeper.bodies.clear();
    let mut car = street.spy(now.id, now.place, now.heading);
    car.body.now = now.clone();
    let log = street.add(car);
    let place = Vec2::new(line, at.y() - 21.0);
    street.keeper.grounds.road.sets_out(&ports::WalkOver {
        who: WalkerId(0),
        junction: Cell::new(4, 4),
        road: 4,
        road_runs_up: false,
        line,
        place,
        going: Vec2::DOWN,
        pace: 60.0,
        goes: 60.0,
        has_waited: 0.0,
    });
    street.keeper.resolve_the_queues(&mut around!(street));
    street.keeper.index_the_queues();
    let CrowdId::Car(id) = now.id else {
        panic!("a car");
    };
    let mut road = street.keeper.grounds.road.clone();
    let before = format!("told_of_people {:?}", road.road_before(id));
    assert_ne!(
        before,
        format!("told_of_people {:?}", road.road_before(CarId(99)))
    );
    for _ in 0..Keeper::PEOPLE_ASKED_EVERY {
        street
            .keeper
            .tell_the_cars_of_the_people(&mut around!(street));
    }
    assert_eq!(said(&log, "told_of_people").first(), Some(&before));
}
