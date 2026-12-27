//! A day as it is made: how many walkers and cars and where, what of the day before is cleared away, the huts of its
//! doors, and a body a recipe names.

use super::*;
use crate::walkers::Field;
use facts::{DayStreets, DayWalk, EscapeWalk, EventPlan, FireStreets, RegionPlan, WorldMap};

impl Street {
    pub(super) fn day(&self) -> crate::DayOfTheCrowd {
        crate::DayOfTheCrowd {
            day: 1,
            focus: None,
            is_empty: false,
            is_city_view: false,
            walkers_uniformly: false,
            walkers_by: 1.0,
            cars_by: 1.0,
        }
    }
    pub(super) fn starts(&mut self, day: &crate::DayOfTheCrowd, streets: Option<&DayStreets>) {
        let keeper = &mut self.keeper;
        keeper.start_day(&mut around!(self), streets, day, &mut base::Random::new(7));
    }
    fn middle(&self) -> Vec2 {
        self.city().world_size() * 0.5
    }
    /// The walkers and the cars there are.
    fn numbers(&self) -> (usize, usize) {
        let bodies = self.keeper.bodies.iter().map(|body| body.now().id);
        let walkers = bodies.filter(|id| matches!(id, CrowdId::Walker(_))).count();
        (walkers, self.keeper.bodies.len() - walkers)
    }
    fn moves_listed(&self) -> i64 {
        self.moves.proposed.size()
    }
}

#[test]
fn a_day_has_the_walkers_and_cars_of_its_act() {
    for day in [1, 4, 8, 12] {
        let mut street = Street::new();
        let mut of = street.day();
        of.day = day;
        street.starts(&of, None);
        let act = tuning::act_for_day(day);
        let cars = tuning::crowd_cars(act) as usize;
        assert_eq!(
            street.numbers(),
            (tuning::crowd_pedestrians(act) as usize, cars),
            "day {day}"
        );
    }
    assert_ne!(
        tuning::crowd_pedestrians(1),
        tuning::crowd_pedestrians(tuning::act_for_day(12))
    );
}

/// So many times the day's numbers, to the nearest whole body.
#[test]
fn a_share_of_the_days_numbers_is_rounded_to_the_nearest_body() {
    let (walkers, cars) = (
        tuning::crowd_pedestrians(1) as f64,
        tuning::crowd_cars(1) as f64,
    );
    for (off, more) in [(0.6, 1), (0.4, 0)] {
        let mut street = Street::new();
        let mut of = street.day();
        of.walkers_by = (walkers + off) / walkers;
        of.cars_by = (cars * 0.5 + off) / cars;
        street.starts(&of, None);
        let half = (cars * 0.5 + off).round() as usize;
        assert_eq!(street.numbers(), (walkers as usize + more, half), "{off}");
    }
}

/// Seen whole, the city has as many to the area of a field as a field has.
#[test]
fn a_view_of_the_whole_city_has_as_many_more_as_it_is_larger_than_a_field() {
    let mut street = Street::new();
    let mut of = street.day();
    of.is_city_view = true;
    of.walkers_by = 0.5;
    of.cars_by = 0.25;
    street.starts(&of, None);
    let size = street.city().world_size();
    assert_ne!(size.x(), size.y(), "width and height are told apart");
    let across = tuning::CROWD_FIELD_RADIUS * 2.0;
    let by_area = size.x() * size.y() / (across * across);
    let of_them = |number: i64, share: f64| (number as f64 * by_area * share).round() as usize;
    let want = (
        of_them(tuning::crowd_pedestrians(1), 0.5),
        of_them(tuning::crowd_cars(1), 0.25),
    );
    assert_eq!(street.numbers(), want);
}

#[test]
fn an_empty_day_makes_nobody() {
    let mut street = Street::new();
    let mut of = street.day();
    of.is_empty = true;
    street.starts(&of, None);
    assert_eq!(street.numbers(), (0, 0));
}

/// The field lies where the day says, or in the middle of the city, and takes what the day says of the view and of how
/// its walkers are weighed.
#[test]
fn the_field_is_told_what_the_day_says_of_it() {
    for (focus, is_city_view, uniformly) in [
        (None, false, false),
        (Some(Vec2::new(700.0, 900.0)), false, true),
        (Some(Vec2::new(700.0, 900.0)), true, false),
    ] {
        let mut street = Street::new();
        let mut of = street.day();
        (of.focus, of.is_city_view, of.walkers_uniformly) = (focus, is_city_view, uniformly);
        of.is_empty = true;
        street.starts(&of, None);
        let mut field = Field::new(&street.map);
        field.use_city_view(is_city_view);
        field.use_uniform_walkers(uniformly);
        let at = focus.unwrap_or(street.middle());
        field.center_on(street.city(), at);
        let got = format!("{:?}", street.keeper.grounds.field);
        assert_eq!(
            got,
            format!("{field:?}"),
            "{focus:?} {is_city_view} {uniformly}"
        );
    }
}

/// The huts of the doors that hold somebody are numbered from 0 in the doors' order, each where its door is, and a gate
/// between them takes no number.
#[test]
fn each_hut_of_a_day_has_its_line() {
    let mut street = Street::new();
    let lattice = Rc::new(street.map.lattice().clone());
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let stands = [
        ("checkpoint_hut", Vec2::new(100.0, 200.0)),
        ("checkpoint_gate", Vec2::new(150.0, 200.0)),
        ("checkpoint_hut", Vec2::new(200.0, 250.0)),
    ];
    let mut plan = RegionPlan::new();
    for (row, at) in stands {
        let row = rows.by_id(row).expect("the door's rows");
        plan.add_door_plan(EventPlan::new(&row, at, &[]));
    }
    let walk = DayWalk::Escape(Box::new(EscapeWalk {
        streets: Default::default(),
        tiles: Default::default(),
        street_tiles: Default::default(),
        end_tiles: Default::default(),
        starts_in: None,
        start: Vec2::ZERO,
        ends: Vec::new(),
        corridor: None,
    }));
    let fires = FireStreets::default();
    let day = DayStreets::new(street.city(), walk, None, plan, Vec::new(), fires);
    let of = street.day();
    street.starts(&of, Some(&day));
    assert_eq!(street.huts.huts, [GateId(0), GateId(1)]);
    assert_eq!(street.huts.huts_stand_at, [stands[0].1, stands[2].1]);
    // Cleared, the lines at the huts are closed.
    street.keeper.clear(&mut around!(street));
    assert_eq!(street.huts.huts, []);
}

/// Every street round a junction is held: its box is a pocket, and the keeper knows it as the morning is made.
#[test]
fn the_morning_knows_what_is_shut_that_day() {
    let mut street = Street::new();
    let junction = Cell::new(2, 2);
    for (from, runs_up) in [
        (junction, false),
        (junction, true),
        (junction + Cell::LEFT, false),
        (junction + Cell::UP, true),
    ] {
        let arm = StreetId {
            junction: from,
            runs_up,
        };
        street.today.hold_segment(arm, facts::HeldFor::Wall);
    }
    let of = street.day();
    street.starts(&of, None);
    let lattice = street.map.lattice();
    let whole = CellRect::at(Cell::ZERO, lattice.map_tiles());
    let middle = whole
        .cells()
        .find(|tile| lattice.junction_at(*tile) == junction)
        .expect("a box has tiles");
    assert!(street.keeper.grounds.pockets.holds(middle));
    let mut clear = ClearGround::default();
    clear.refresh(street.city());
    assert_eq!(
        format!("{:?}", street.keeper.grounds.clear),
        format!("{clear:?}")
    );
}

/// Under a hold on the whole city the morning's cars are taken aside before anybody sees them.
#[test]
fn a_morning_under_a_hold_has_no_cars() {
    let mut street = Street::new();
    street.keeper.hold_new_cars(&mut around!(street), None);
    let of = street.day();
    street.starts(&of, None);
    let cars = tuning::crowd_cars(1) as usize;
    assert_eq!(street.numbers(), (tuning::crowd_pedestrians(1) as usize, 0));
    assert_eq!(street.keeper.parked.len(), cars);
}

/// Before its first picture the morning is unpacked: no car stands nearer the one ahead than the least gap, each knows
/// who is ahead of it, the road knows them by lane, and nobody is drawn coming from anywhere.
#[test]
fn a_morning_is_unpacked_and_indexed_before_it_is_seen() {
    let mut street = Street::new();
    let mut of = street.day();
    of.cars_by = 6.0;
    street.starts(&of, None);
    let cars: Vec<LaneBodyNow> = street
        .keeper
        .bodies
        .iter()
        .map(|body| body.now().clone())
        .filter(|now| matches!(now.id, CrowdId::Car(_)))
        .collect();
    let least = street
        .keeper
        .car
        .least_gap(false)
        .min(street.keeper.car.least_gap(true));
    let mut followers = 0;
    for car in &cars {
        let ahead = cars
            .iter()
            .filter(|other| other.lane == car.lane && other.along > car.along)
            .map(|other| other.along - car.along)
            .fold(f64::INFINITY, f64::min);
        assert!(ahead >= least - 0.01, "{:?} {ahead}", car.id);
        assert!(
            (car.gap_ahead - ahead).abs() < 0.01 || car.gap_ahead == ahead,
            "{:?}",
            car.id
        );
        if ahead < f64::INFINITY {
            followers += 1;
            let room = street.keeper.grounds.road.room_ahead(car.lane, car.along);
            assert_eq!(room, Some(car.along + ahead - car.along), "{:?}", car.id);
        }
    }
    assert!(followers > 5, "{followers}");
    for body in &street.keeper.bodies {
        assert_eq!(body.seen().place_before, body.seen().place);
    }
}

/// A new day begins with nothing of the old one.
#[test]
fn a_day_cleared_leaves_nothing_behind() {
    let mut street = Street::new();
    let of = street.day();
    street.starts(&of, None);
    let area = Rect::at(Vec2::ZERO, Vec2::new(500.0, 500.0));
    let all = Rect::at(Vec2::ZERO, street.city().world_size());
    street.keeper.park_cars_in(&mut around!(street), area);
    street.keeper.park_cars_in(&mut around!(street), all);
    assert!(!street.keeper.parked.is_empty());
    let spot = street.in_a_lane(true);
    street.stands(true, spot, Vec2::RIGHT, 130.0);
    let car = street.now(street.keeper.bodies.len() - 1).clone();
    let junction = Cell::new(2, 2);
    street
        .keeper
        .grounds
        .road
        .hold_box(junction, Keeper::BOTH_ARMS);
    street.keeper.index_the_queues();
    street.keeper.shot_cars.insert(CarId(5), 1.0);
    street.keeper.given_up.push(WalkerId(0));
    street.keeper.car_that_struck_her = Some(CarId(0));
    street.keeper.streets_coming_in = Some(StreetsComingIn::new(1, Random::new(1)));
    street.keeper.seats_owed.push_back(Seat {
        runs_up: false,
        corridor: 1,
        along: (0.0, 100.0),
        is_under_a_cut: false,
    });
    street.keeper.grounds.field.outrun_the_walkers(true);
    street.keeper.clear(&mut around!(street));
    let keeper = &street.keeper;
    assert_eq!(street.numbers(), (0, 0));
    assert_eq!(
        street.moves_listed(),
        0,
        "everybody is out of the list of moves"
    );
    assert!(keeper.parked.is_empty() && keeper.given_up.is_empty() && keeper.shot_cars.is_empty());
    assert!(keeper.streets_coming_in.is_none() && keeper.seats_owed.is_empty());
    assert_eq!(
        keeper.grounds.road.room_ahead(car.lane, car.along - 1.0),
        None
    );
    assert!(!keeper.grounds.road.is_held_across(junction, 1));
    let mut field = keeper.grounds.field.clone();
    field.outrun_the_walkers(false);
    assert_eq!(format!("{:?}", keeper.grounds.field), format!("{field:?}"));
    // Numbers are counted from 0 again, and a day without a title forgets the strike.
    let spot = street.in_a_lane(true);
    let id = street
        .keeper
        .add_an_actor(&mut around!(street), true, spot, Vec2::RIGHT, None, 1);
    assert_eq!(id, Ok(CrowdId::Car(CarId(0))));
    let at = street.in_a_lane(false);
    let id = street
        .keeper
        .add_an_actor(&mut around!(street), false, at, Vec2::RIGHT, None, 1);
    assert_eq!(id, Ok(CrowdId::Walker(WalkerId(0))));
    let mut of = street.day();
    of.is_empty = true;
    street.starts(&of, None);
    assert_eq!(street.keeper.car_that_struck_her(), None);
    assert_eq!(street.numbers(), (0, 0));
}

/// What the curbs and the road hold of walkers is given back with the day.
#[test]
fn a_day_cleared_empties_the_curbs_and_the_road() {
    let mut street = Street::new();
    let is_nobodys = |street: &Street| {
        let curbs = format!("{:?}", street.keeper.grounds.curbs);
        curbs.ends_with("taken: OrderedMap { entries: {} }, holds: OrderedMap { entries: {} } }")
    };
    let at = street.in_a_lane(false);
    let mut of = street.day();
    of.walkers_by = 3.0;
    street.starts(&of, None);
    street.focus = Some(street.middle());
    for _ in 0..900 {
        street.step_of(None, 1.0 / 30.0);
    }
    assert!(
        !is_nobodys(&street),
        "somebody waits at a curb after half a minute, {at:?}"
    );
    assert!(!street.keeper.grounds.road.walked_over().is_empty());
    street.keeper.clear(&mut around!(street));
    assert!(is_nobodys(&street));
    assert!(street.keeper.grounds.road.walked_over().is_empty());
}

/// A recipe's body goes the way and at the speed it is given, and is somebody by its seed.
#[test]
fn an_actor_is_put_down_as_it_is_named() {
    // A car's way is that of its lane: the other is refused.
    for (is_a_car, way, speed) in [(false, Vec2::LEFT, 60.0), (true, Vec2::RIGHT, 130.0)] {
        let put = |seed: i64| {
            let mut street = Street::new();
            let at = street.in_a_lane(is_a_car);
            let keeper = &mut street.keeper;
            let around = &mut around!(street);
            keeper
                .add_an_actor(around, is_a_car, at, way, Some(speed), seed)
                .expect("a lane takes it");
            assert_eq!(street.now(0).heading, way);
            assert_eq!(street.now(0).cruise, speed);
            format!("{:?}", street.keeper.bodies[0].seen())
        };
        let mut street = Street::new();
        let down = SetDown::Here {
            place: street.in_a_lane(is_a_car),
            heading: way,
            speed: Some(speed),
        };
        let made = street.keeper.make(&mut around!(street), is_a_car, 3, down);
        let made = made.expect("a lane takes it");
        assert_eq!(put(3), format!("{:?}", made.seen()));
        assert_ne!(put(3), put(4), "a seed makes a difference");
    }
}

/// One put down in another is refused, and leaves nothing of itself behind.
#[test]
fn an_actor_is_refused_where_another_stands_in_its_room() {
    let mut street = Street::new();
    let walker = |street: &mut Street, place: Vec2| {
        street.keeper.add_an_actor(
            &mut around!(street),
            false,
            place,
            Vec2::RIGHT,
            Some(60.0),
            1,
        )
    };
    let at = street.in_a_lane(false);
    walker(&mut street, at).expect("nobody is there");
    let both = street.keeper.bodies[0].shape().rounding_radius() * 2.0;
    let refused = Err("walker placement overlaps an existing walker");
    assert_eq!(
        walker(&mut street, at + Vec2::new(both - 0.5, 0.0)),
        refused
    );
    assert_eq!((street.numbers(), street.moves_listed()), ((1, 0), 1));
    walker(&mut street, at + Vec2::new(both, 0.0)).expect("they only touch");
    let car = |street: &mut Street, place: Vec2, heading: Vec2| {
        street
            .keeper
            .add_an_actor(&mut around!(street), true, place, heading, Some(130.0), 1)
    };
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let refused = Err("car placement overlaps an existing traffic queue");
    let least = street.keeper.car.least_gap(false);
    assert_ne!(least, street.keeper.car.least_gap(true));
    car(&mut street, at, Vec2::RIGHT).expect("nobody is there");
    for off in [1.0 - least, least - 1.0] {
        assert_eq!(
            car(&mut street, at + Vec2::new(off, 0.0), Vec2::RIGHT),
            refused,
            "{off}"
        );
    }
    assert_eq!((street.numbers(), street.moves_listed()), ((0, 1), 1));
    car(&mut street, at + Vec2::new(-least, 0.0), Vec2::RIGHT).expect("the least gap");
    assert_eq!(street.now(1).gap_ahead, least, "its queue is known at once");
    // Another lane's car is in nobody's way, and nor is a walker in a car's.
    let lanes = street.map.lattice().across();
    let other = CrowdLanes::lane_center(lanes, 4, CrowdLanes::road_lane(lanes, -1.0));
    car(&mut street, Vec2::new(at.x(), other), Vec2::LEFT).expect("another lane");
    let beside = street.in_a_lane(false);
    walker(&mut street, Vec2::new(at.x(), beside.y())).expect("on the sidewalk");
}

/// A morning's bodies go onto the streets up the screen and across it in turn, each rolled from a number of the
/// day's own draws.
#[test]
fn a_mornings_bodies_alternate_between_the_streets_and_are_rolled_from_the_days_draws() {
    let made = |seed: i64| {
        let mut street = Street::new();
        let of = street.day();
        let keeper = &mut street.keeper;
        keeper.start_day(
            &mut around!(street),
            None,
            &of,
            &mut base::Random::new(seed),
        );
        let nows = street.keeper.bodies.iter().map(|body| body.now());
        nows.map(|now| (now.id, now.runs_up, now.place))
            .collect::<Vec<_>>()
    };
    let morning = made(7);
    let walkers = morning
        .iter()
        .filter(|one| matches!(one.0, CrowdId::Walker(_)));
    for (number, one) in walkers.enumerate().take(8) {
        assert_eq!(one.1, number % 2 == 0, "{number}");
    }
    assert_ne!(morning, made(8));
}

/// Clearing ends a shot's seating, and takes off the road whoever is on it, somebody who is no body of the crowd's too.
#[test]
fn a_day_cleared_ends_the_shot_and_the_walks_over_the_road() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let off = super::a_shot::car(&street, at.x() - 330.0, 1.0, 130.0);
    street.seats(&[off]);
    let line = street.map.lattice().up().middle_px(2) - 60.0;
    street.keeper.grounds.road.sets_out(&ports::WalkOver {
        who: WalkerId(0),
        junction: Cell::new(2, 2),
        road: 2,
        road_runs_up: false,
        line,
        place: Vec2::new(line, 0.0),
        going: Vec2::DOWN,
        pace: 60.0,
        goes: 60.0,
        has_waited: 0.0,
    });
    assert!(street.keeper.shot_draws.is_some());
    street.keeper.clear(&mut around!(street));
    assert!(street.keeper.shot_draws.is_none() && street.keeper.shot_timetable.is_none());
    assert!(street.keeper.grounds.road.walked_over().is_empty());
}
