//! The traffic as the keeper orders it: queues, the room a turning car keeps, who goes into a junction, the booms, and
//! the lines at the huts. The bodies only stand and write down what they are told.

use super::spy::{Log, Spy, said};
use super::*;
use base::crowd_numbers::{self, has_room_past_a_box};
use facts::{CarOnTheRoad, DrivenWay};
use ports::TurnNow;

/// A lane going east that no other test stands a car in.
const LANE: LaneKey = LaneKey(9);

impl Street {
    /// A car of a queue, `along` the lane going east, as [`Street::car`] makes it.
    fn queued(&mut self, number: u32, along: f64) -> Spy {
        let mut car = self.car(number, along);
        car.now.lane = LANE;
        Spy::new(car)
    }
}

#[test]
fn a_queue_is_made_anew_each_time_and_tells_each_car_of_the_one_ahead() {
    let mut street = Street::new();
    let least = street.keeper.car.least_gap(false);
    for (number, along) in [500.0, 500.0 - least - 20.0, 500.0 - 2.0 * least - 50.0]
        .into_iter()
        .enumerate()
    {
        let mut car = street.queued(number as u32, along);
        car.body.now.speed = 70.0 - 10.0 * number as f64;
        street.add(car);
    }
    let told = |street: &Street| -> Vec<(f64, f64)> {
        let cars = street.keeper.bodies.iter().map(|body| body.now());
        cars.map(|now| (now.gap_ahead, now.leader_speed)).collect()
    };
    let want = [
        (f64::INFINITY, 0.0),
        (least + 20.0, 70.0),
        (least + 30.0, 60.0),
    ];
    for _ in 0..2 {
        street.keeper.resolve_the_queues(&mut around!(street));
        let got = told(&street);
        for (got, want) in got.iter().zip(want) {
            assert!(
                got.0 == want.0 || (got.0 - want.0).abs() < 0.001,
                "{got:?} {want:?}"
            );
            assert_eq!(got.1, want.1);
        }
    }
    // The one ahead is gone to another lane: who followed it follows nobody.
    street.keeper.bodies.remove(0);
    let mut other = street.queued(0, 500.0);
    other.body.now.lane = LaneKey(10);
    street.add(other);
    street.keeper.resolve_the_queues(&mut around!(street));
    assert_eq!(street.now(0).gap_ahead, f64::INFINITY);
}

/// Three in a heap are pulled apart from the front backwards, each moved by what it lacks of the least gap, which is
/// that of the way its lane runs.
#[test]
fn a_heap_of_cars_is_pulled_apart_from_the_front_backwards() {
    let mut street = Street::new();
    let least = street.keeper.car.least_gap(true);
    assert_ne!(least, street.keeper.car.least_gap(false));
    let logs: Vec<Log> = [500.0, 499.0, 498.0]
        .into_iter()
        .enumerate()
        .map(|(number, along)| {
            let mut car = street.queued(number as u32, along);
            car.body.now.street_runs_up = true;
            street.add(car)
        })
        .collect();
    street.keeper.resolve_the_queues(&mut around!(street));
    assert_eq!(said(&logs[0], "nudge_back"), [""; 0]);
    for (car, log) in logs.iter().enumerate().skip(1) {
        // Each is pushed as far behind the one before it as it was moved, plus its own px.
        let by = car as f64 * (least - 1.0);
        let moved: Vec<f64> = said(log, "nudge_back")
            .iter()
            .map(|line| line["nudge_back ".len()..].parse().expect("px"))
            .collect();
        assert_eq!(moved.len(), 1);
        assert!((moved[0] - by).abs() < 0.001, "{moved:?} {by}");
    }
}

/// How far the second of three was moved back that lacks `lacks` px of its gap, with 10 px to spare behind it, and the gap
/// it was told, in a picture from `from` to `to` along the lane.
fn moved_in_sight(lacks: f64, from: f64, to: f64) -> (f64, f64) {
    let mut street = Street::new();
    let least = street.keeper.car.least_gap(false);
    let second = 1000.0 - least + lacks;
    for (number, along) in [1000.0, second, second - least - 10.0]
        .into_iter()
        .enumerate()
    {
        let mut car = street.queued(number as u32, along);
        car.body.now.direction = 1.0;
        street.add(car);
    }
    street.view.drawn = Rect::at(Vec2::new(from, 900.0), Vec2::new(to - from, 200.0));
    street.keeper.resolve_the_queues(&mut around!(street));
    (second - street.now(1).along, street.now(1).gap_ahead)
}

/// "I don't want any pop in" (olive-hedgehog #598): a car she sees waits until the one ahead has driven on, and one out of
/// the picture goes back no farther than to its edge, itself and whoever would have to make room behind it.
#[test]
fn a_car_of_a_queue_is_moved_back_only_as_far_as_she_does_not_see_it() {
    let street = Street::new();
    let (least, half) = (
        street.keeper.car.least_gap(false),
        street.keeper.car.half_length(false),
    );
    let second = 1000.0 - least + 40.0;
    let is = |got: (f64, f64), by: f64| {
        let gap = least - 40.0 + by;
        assert!(
            (got.0 - by).abs() < 0.01 && (got.1 - gap).abs() < 0.01,
            "{got:?} {by}"
        );
    };
    is(moved_in_sight(40.0, 2000.0, 2600.0), 40.0);
    is(moved_in_sight(40.0, second, 2000.0), 0.0);
    // The picture ends 15 px behind its back; behind that stands the third, which nobody sees.
    is(
        moved_in_sight(40.0, second - half - 20.0, second - half - 15.0),
        15.0,
    );
    // The third alone is in the picture, and has 10 px to spare.
    let third = second - least - 10.0;
    is(moved_in_sight(40.0, third - 20.0, third + 20.0), 10.0);
    // What no eye tells from braking is made anywhere.
    let (by, _) = moved_in_sight(SHOWS_AS_NO_JUMP, 0.0, 2000.0);
    assert!((by - SHOWS_AS_NO_JUMP).abs() < 0.01, "{by}");
}

/// Before the first picture everything is moved, wherever the camera will stand.
#[test]
fn a_mornings_heap_is_pulled_apart_where_she_will_see_it() {
    let mut street = Street::new();
    let least = street.keeper.car.least_gap(false);
    for number in 0..2 {
        let car = street.queued(number, 1000.0 - f64::from(number));
        street.add(car);
    }
    street.view.drawn = Rect::at(Vec2::ZERO, Vec2::new(4000.0, 4000.0));
    street.keeper.resolve_and_settle(&mut around!(street));
    assert!((street.now(0).along - street.now(1).along - least).abs() < 0.01);
}

/// A turn that lands going east at `landing` in [`LANE`].
fn turn_to(junction: Cell, landing: f64, room_behind: f64) -> TurnNow {
    TurnNow {
        junction,
        entry: Vec2::ZERO,
        entry_heading: Vec2::DOWN,
        exit: Vec2::new(landing, 1000.0),
        exit_heading: Vec2::RIGHT,
        exit_lane: LANE,
        exit_corridor: 4,
        length: 100.0,
        covered: 0.0,
        radius: 60.0,
        room_behind,
    }
}

/// A turning car with `turn` that holds `held`, and cars of the lane it lands in at `others`, their own gaps as given.
fn lands(turn: TurnNow, held: Option<Cell>, others: &[(f64, f64)]) -> Vec<(f64, f64)> {
    let mut street = Street::new();
    let mut turner = street.queued(0, 0.0);
    turner.body.now.lane = LaneKey(10);
    turner.body.now.turn = Some(turn);
    turner.body.now.box_held = held.map(|junction| (junction, 1));
    street.add(turner);
    for (number, &(along, gap)) in others.iter().enumerate() {
        let mut car = street.queued(1 + number as u32, along);
        car.body.now.gap_ahead = gap;
        car.body.now.leader_speed = 40.0;
        street.add(car);
    }
    street.keeper.sort_by_kind();
    let lines = 1..=others.len();
    for line in lines.clone() {
        street
            .keeper
            .queues
            .get_or_insert_with(LANE, Vec::new)
            .push(line);
    }
    street.keeper.keep_room_for_the_turning();
    lines
        .map(|line| (street.now(line).gap_ahead, street.now(line).leader_speed))
        .collect()
}

#[test]
fn a_car_that_turns_keeps_the_room_it_lands_in_from_the_nearest_behind() {
    let (junction, elsewhere) = (Cell::new(2, 2), Cell::new(3, 2));
    let turn = turn_to(junction, 700.0, 30.0);
    let free = (f64::INFINITY, 40.0);
    let others = [
        (400.0, f64::INFINITY),
        (600.0, f64::INFINITY),
        (800.0, f64::INFINITY),
    ];
    // The one nearest behind where it lands, less the room it needs behind itself, follows it as one that stands.
    assert_eq!(
        lands(turn, Some(junction), &others),
        [free, (70.0, 0.0), free]
    );
    let others = [(600.0, f64::INFINITY), (400.0, f64::INFINITY)];
    assert_eq!(lands(turn, Some(junction), &others), [(70.0, 0.0), free]);
    // Without the box of its turn it keeps no room, and a half turn in the street needs none.
    for held in [None, Some(elsewhere)] {
        assert_eq!(lands(turn, held, &others), [free, free]);
    }
    let half = turn_to(Cell::new(-1, 0), 700.0, 30.0);
    assert_eq!(lands(half, None, &others), [(70.0, 0.0), free]);
    // One that has somebody nearer already, or as near, keeps him.
    for gap in [50.0, 70.0] {
        assert_eq!(lands(turn, Some(junction), &[(600.0, gap)]), [(gap, 40.0)]);
    }
    // One at the very landing is not behind it.
    assert_eq!(
        lands(turn, Some(junction), &[(670.0, 500.0)]),
        [(500.0, 40.0)]
    );
}

#[test]
fn the_cars_are_indexed_by_lane_and_a_landing_is_claimed() {
    let mut street = Street::new();
    let mut turner = street.queued(0, 100.0);
    turner.body.now.turn = Some(turn_to(Cell::new(2, 2), 700.0, 30.0));
    turner.body.now.turn.as_mut().expect("a turn").exit_lane = LaneKey(11);
    street.add(turner);
    street.keeper.resolve_the_queues(&mut around!(street));
    street.keeper.index_the_queues();
    street.keeper.book_the_turns();
    let road = &street.keeper.grounds.road;
    assert_eq!(road.rearmost(LANE), Some(100.0));
    assert_eq!(road.rearmost(LaneKey(11)), Some(700.0));
}

/// Whether a car that runs across has any of itself in the box of junction (2, 2), with its middle `along` its street.
fn is_in_the_box(along: f64, turn: Option<TurnNow>, is_in_the_arc: bool) -> bool {
    let mut street = Street::new();
    let mut car = street.car(0, 0.0);
    car.is_at(Vec2::new(along, 1000.0));
    car.lane.direction = 1.0;
    car.now.nose = 40.0;
    car.now.turn = turn;
    car.now.is_in_the_arc = is_in_the_arc;
    street.push(car);
    let lattice = street.map.lattice();
    street.keeper.stands_in_the_box(lattice, 0)
}

#[test]
fn a_car_stands_in_a_box_while_any_of_it_does() {
    let street = bare_streets().0;
    let crossing = street.cross_streets(false);
    let (start, end) = (
        crossing.start_px(2),
        crossing.start_px(2) + crossing.width_px(),
    );
    // Its nose in the box's first tile, its tail in its last.
    for along in [start - 40.0 + 0.5, start, end, end + 40.0 - 0.5] {
        assert!(is_in_the_box(along, None, false), "{along}");
    }
    for along in [start - 40.0 - 0.5, end + 40.0 + 0.5] {
        assert!(!is_in_the_box(along, None, false), "{along}");
    }
    // On the arc of a junction's turn it is in it wherever it is; a half turn in the street holds no box.
    let turn = |x: i32| Some(turn_to(Cell::new(x, 2), 700.0, 30.0));
    assert!(is_in_the_box(end + 100.0, turn(2), true));
    assert!(!is_in_the_box(end + 100.0, turn(2), false));
    assert!(!is_in_the_box(end + 100.0, turn(-1), true));
    assert!(!is_in_the_box(end + 100.0, None, true));
}

const JUNCTION: Cell = Cell { x: 2, y: 2 };

/// A car `distance` before the junction, running up where `runs_up` and heading so.
fn coming(street: &mut Street, number: u32, distance: f64, runs_up: bool) -> Spy {
    let mut car = street.queued(number, 100.0 + 300.0 * f64::from(number));
    car.body.now.junction_ahead = Some((JUNCTION, distance));
    car.body.now.runs_up = runs_up;
    car.body.now.street_runs_up = runs_up;
    if runs_up {
        car.body.now.heading = Vec2::DOWN;
    }
    car
}

fn gives_way(street: &mut Street) {
    street.keeper.sort_by_kind();
    street.keeper.give_way_at_junctions(&mut around!(street));
}

/// Where each car is told to stand before the junction.
fn holds(street: &Street) -> Vec<f64> {
    let cars = street.keeper.bodies.iter();
    cars.map(|body| body.now().junction_hold).collect()
}

#[test]
fn a_free_car_takes_the_box_for_its_own_arm_and_stands_short_of_it_otherwise() {
    for runs_up in [false, true] {
        let mut street = Street::new();
        let mut car = coming(&mut street, 0, 100.0, runs_up);
        car.body.now.junction_hold = 5.0;
        let log = street.add(car);
        gives_way(&mut street);
        assert_eq!(holds(&street), [f64::INFINITY]);
        assert_eq!(said(&log, "junction"), ["junction true false"]);
        let road = &street.keeper.grounds.road;
        let (own, crossing) = if runs_up { (1, 2) } else { (2, 1) };
        assert!(
            road.is_held_across(JUNCTION, crossing),
            "its own arm is held"
        );
        assert!(!road.is_held_across(JUNCTION, own), "the other is not");
    }
}

/// What a car that may not go is told: to stand short of the line, and never behind where it is.
#[test]
fn nobody_goes_into_a_box_the_arm_across_his_way_holds() {
    let spare = tuning::CAR_STOP_LINE_SPARE;
    for (holds_arm, runs_up, goes) in [
        (1, false, false),
        (1, true, true),
        (2, false, true),
        (2, true, false),
    ] {
        for distance in [100.0, spare - 3.0] {
            let mut street = Street::new();
            let mut holder = street.queued(0, 2000.0);
            holder.body.now.box_held = Some((JUNCTION, holds_arm));
            // It asks for nothing: it has its box.
            holder.body.now.junction_ahead = Some((JUNCTION, 30.0));
            holder.body.now.junction_hold = 5.0;
            let holder = street.add(holder);
            let car = coming(&mut street, 1, distance, runs_up);
            street.add(car);
            gives_way(&mut street);
            let stands = if goes {
                f64::INFINITY
            } else {
                maxf(0.0, distance - spare)
            };
            assert_eq!(
                holds(&street),
                [f64::INFINITY, stands],
                "{holds_arm} {runs_up}"
            );
            assert_eq!(said(&holder, "junction"), [""; 0]);
            // And the road knows the box held: nobody across that arm may take it.
            let road = &street.keeper.grounds.road;
            assert!(road.is_held_across(JUNCTION, 3 - holds_arm));
        }
    }
}

/// A car asks for the junction from within its sight of it, and one that turns round in the street never.
#[test]
fn a_car_asks_for_a_junction_from_within_its_sight() {
    let sight = tuning::CAR_JUNCTION_SIGHT;
    let turns_round = turn_to(Cell::new(-1, 0), 700.0, 30.0);
    for (distance, turn, asks) in [
        (sight, None, 1),
        (sight + 1.0, None, 0),
        (100.0, Some(turns_round), 0),
        (100.0, Some(turn_to(JUNCTION, 700.0, 30.0)), 1),
    ] {
        let mut street = Street::new();
        let mut car = coming(&mut street, 0, distance, false);
        car.body.now.turn = turn;
        let log = street.add(car);
        gives_way(&mut street);
        assert_eq!(said(&log, "junction").len(), asks, "{distance} {turn:?}");
    }
}

/// A car that waits for people, holds for her or whose light is red is told so and stays; one that has stood its time
/// for people waits no more, and one that finds somebody as it is told does not go after all.
#[test]
fn who_waits_stays_before_the_junction() {
    let stands = crowd_numbers::STANDS_FOR_PEOPLE;
    let case = |waits: bool, stood: f64, holds_for_her: bool, then_waits: bool| {
        let mut street = Street::new();
        let mut car = coming(&mut street, 0, 100.0, false);
        car.body.now.waits_for_people = waits;
        car.body.now.has_stood = stood;
        car.body.now.holds_for_her = holds_for_her;
        car.then_waits = then_waits;
        let log = street.add(car);
        gives_way(&mut street);
        (said(&log, "junction"), holds(&street)[0] == f64::INFINITY)
    };
    let told = |free: bool| vec![format!("junction {free} false")];
    assert_eq!(case(false, 0.0, false, false), (told(true), true));
    assert_eq!(case(true, stands - 0.1, false, false), (told(false), false));
    assert_eq!(case(true, stands, false, false), (told(true), false));
    assert_eq!(case(false, 0.0, true, false), (told(false), false));
    assert_eq!(case(false, 0.0, false, true), (told(true), false));
}

/// At a junction with lights the light decides, and every car that has green goes; a car is told its light is red. The
/// two arms are never both green, so a light leaves nothing for the right of way to decide.
#[test]
fn a_light_decides_where_there_is_one() {
    let mut street = Street::on_a_main_road(3);
    let junction = Cell::new(3, 2);
    assert!(street.lights.is_signalled(junction));
    let mut both_red = 0;
    for _ in 0..600 {
        street.lights.advance(0.25);
        let red = [false, true].map(|runs_up| street.lights.is_red(junction, runs_up));
        assert!(red[0] || red[1]);
        both_red += u32::from(red[0] && red[1]);
        for runs_up in [false, true] {
            street.keeper.bodies.clear();
            let logs: Vec<Log> = [0, 1]
                .map(|number| {
                    let mut car = coming(&mut street, number, 100.0, runs_up);
                    car.body.now.junction_ahead = Some((junction, 20.0 + 80.0 * f64::from(number)));
                    street.add(car)
                })
                .into();
            street.keeper.grounds.road.rebuild_boxes(&[]);
            gives_way(&mut street);
            let is_red = red[usize::from(runs_up)];
            for log in &logs {
                assert_eq!(
                    said(log, "junction"),
                    [format!("junction {} {is_red}", !is_red)]
                );
            }
            let goes = holds(&street).iter().all(|hold| *hold == f64::INFINITY);
            assert_eq!(goes, !is_red);
        }
    }
    assert!(both_red > 0);
}

/// An event's long car ahead has the cars that drive into a box as it will drive clear it, and no other car.
#[test]
fn a_box_a_long_car_clears_is_entered_only_its_way() {
    for (way, goes) in [
        (Vec2::RIGHT, true),
        (Vec2::DOWN, false),
        (Vec2::LEFT, false),
    ] {
        let mut street = Street::new();
        let car = coming(&mut street, 0, 100.0, false);
        street.add(car);
        street.moves.road.clears(JUNCTION, way);
        gives_way(&mut street);
        assert_eq!(holds(&street)[0] == f64::INFINITY, goes, "{way:?}");
    }
}

/// A box a long car takes is held on both arms.
#[test]
fn a_box_a_long_car_takes_lets_nobody_in() {
    for runs_up in [false, true] {
        let mut street = Street::new();
        let car = coming(&mut street, 0, 100.0, runs_up);
        street.add(car);
        street.moves.road.takes(JUNCTION);
        gives_way(&mut street);
        assert!(holds(&street)[0] < f64::INFINITY);
        let road = &street.keeper.grounds.road;
        assert!(road.is_held_across(JUNCTION, 1) && road.is_held_across(JUNCTION, 2));
    }
}

/// A long car that asks where the crowd's cars are is told each, as it stands and turned, and the boxes they hold.
#[test]
fn a_long_car_that_asks_is_told_the_cars_and_their_boxes() {
    let mut street = Street::new();
    let car = VehicleFootprint::of(CROWD_CAR);
    let mut holder = coming(&mut street, 0, 100.0, true);
    holder.body.now.box_held = Some((JUNCTION, 1));
    street.add(holder);
    let other = coming(&mut street, 1, 500.0, false);
    street.add(other);
    let it = CarOnTheRoad::new(Vec2::ZERO, Vec2::RIGHT, Vec2::new(40.0, 20.0));
    let mut way = DrivenWay::new(&car);
    way.goes_straight(Vec2::ZERO, Vec2::RIGHT, 100.0);
    street.moves.road.asks(&it, &way);
    let mut want = street.moves.road.clone();
    let there: Vec<CarOnTheRoad> = street
        .keeper
        .bodies
        .iter()
        .map(|body| {
            let now = body.now();
            CarOnTheRoad::new(now.place, now.heading, car.half_extents(now.heading))
        })
        .collect();
    let mut held = OrderedMap::new();
    held.insert(JUNCTION, 1);
    want.tell(&there, &held);
    gives_way(&mut street);
    assert_eq!(format!("{:?}", street.moves.road), format!("{want:?}"));
}

/// Somebody walking over an arm of a box holds it for both ways.
#[test]
fn a_box_somebody_walks_over_is_held() {
    let mut street = Street::new();
    let line = street.map.lattice().up().middle_px(2) - 60.0;
    street.keeper.grounds.road.sets_out(&ports::WalkOver {
        who: WalkerId(0),
        junction: JUNCTION,
        road: 2,
        road_runs_up: false,
        line,
        place: Vec2::new(line, 0.0),
        going: Vec2::DOWN,
        pace: 60.0,
        goes: 60.0,
        has_waited: 0.0,
    });
    gives_way(&mut street);
    let road = &street.keeper.grounds.road;
    assert!(road.is_held_across(JUNCTION, 1) && road.is_held_across(JUNCTION, 2));
}

/// Cars on crossing arms of one box that touch have run into each other, both of them.
#[test]
fn cars_of_crossing_arms_that_touch_in_a_box_have_crashed() {
    let crossing = bare_streets().0.cross_streets(false).clone();
    let inside = crossing.start_px(2) + crossing.width_px() * 0.5;
    let footprint = VehicleFootprint::of(CROWD_CAR);
    let wide = footprint.half_width(true) + footprint.half_length(false);
    let high = footprint.half_length(true) + footprint.half_width(false);
    // The car that runs up stands so far from the one that runs across.
    let crash = |off: Vec2, arms: (u8, u8), second_runs_up: bool, first_along: f64| {
        let mut street = Street::new();
        let logs: Vec<Log> = [
            (arms.0, Vec2::new(first_along, 1000.0), false),
            (arms.1, Vec2::new(first_along, 1000.0) + off, second_runs_up),
        ]
        .into_iter()
        .enumerate()
        .map(|(number, (arm, place, runs_up))| {
            let mut car = street.queued(number as u32, 0.0);
            car.body.is_at(place);
            car.body.now.runs_up = runs_up;
            car.body.now.nose = 40.0;
            car.body.now.box_held = Some((JUNCTION, arm));
            street.add(car)
        })
        .collect();
        gives_way(&mut street);
        let crashed = logs.iter().map(|log| said(log, "crashed").len());
        crashed.collect::<Vec<usize>>()
    };
    let near = Vec2::new(wide - 0.5, high - 0.5);
    for off in [near, -near, Vec2::new(near.x(), -near.y())] {
        assert_eq!(crash(off, (2, 1), true, inside), [1, 1], "{off:?}");
    }
    for off in [Vec2::new(wide + 0.5, 0.0), Vec2::new(0.0, high + 0.5)] {
        for off in [off, -off] {
            assert_eq!(crash(off, (2, 1), true, inside), [0, 0], "{off:?}");
        }
    }
    // Two of one arm queue there, and one held arm is no crossing.
    assert_eq!(crash(near, (2, 1), false, inside), [0, 0]);
    assert_eq!(crash(near, (2, 2), true, inside), [0, 0]);
    // One that holds the box and has nothing of itself in it yet is in nobody's way there.
    let short = crossing.start_px(2) - 200.0;
    assert_eq!(crash(Vec2::new(0.0, 0.0), (2, 1), true, short), [0, 0]);
}

/// A car takes a box by itself where no light decides: whoever has its turn waits out a busy box, and nobody of the
/// other way slips in before it.
#[test]
fn whoever_has_his_turn_is_not_overtaken_into_a_busy_box() {
    for (has_turn, goes) in [(true, false), (false, true)] {
        let mut street = Street::new();
        let mut holder = street.queued(0, 2000.0);
        holder.body.now.box_held = Some((JUNCTION, 1));
        street.add(holder);
        let mut across = coming(&mut street, 1, 100.0, false);
        across.body.now.has_its_turn = has_turn;
        street.add(across);
        let up = coming(&mut street, 2, 100.0, true);
        street.add(up);
        gives_way(&mut street);
        assert_eq!(holds(&street)[2] == f64::INFINITY, goes, "{has_turn}");
    }
}

/// There is room past a box for a whole car when the road is clear of the events' figures to past it and the car ahead
/// leaves room there, by where it is and how fast it goes.
#[test]
fn a_car_goes_into_a_box_only_if_it_can_leave_it() {
    let lattice = bare_streets().0;
    let distance = 100.0;
    let width = lattice.cross_streets(false).width_px();
    let far_side = distance + width;
    let footprint = VehicleFootprint::of(CROWD_CAR);
    let needed = far_side + footprint.least_gap(false);
    let goes = |room: f64, gap: f64, pace: f64| {
        let mut street = Street::new();
        let mut car = coming(&mut street, 0, distance, false);
        car.room = room;
        car.body.now.nose = 40.0;
        car.body.now.gap_ahead = gap;
        car.body.now.leader_speed = pace;
        let log = street.add(car);
        gives_way(&mut street);
        assert_eq!(
            said(&log, "road_before_a_figure"),
            [format!("road_before_a_figure {}", needed + 40.0)]
        );
        holds(&street)[0] == f64::INFINITY
    };
    assert!(goes(needed, f64::INFINITY, 0.0));
    assert!(!goes(needed - 0.1, f64::INFINITY, 0.0));
    let (mut yes, mut no) = (0, 0);
    for step in 0..40 {
        for pace in [0.0, 40.0, 130.0] {
            let gap = far_side + 10.0 * f64::from(step);
            let room = has_room_past_a_box(false, far_side, gap, pace);
            assert_eq!(goes(f64::INFINITY, gap, pace), room, "{gap} {pace}");
            (yes, no) = (yes + u32::from(room), no + u32::from(!room));
        }
    }
    assert!(yes > 0 && no > 0);
}

/// The first of two comes before the other: by its turn, by being nearer by more than a car's length, else by coming
/// from the right.
#[test]
fn the_right_of_way_is_by_the_turn_the_nearer_and_the_right() {
    let tie = Keeper::CAR_JUNCTION_TIE;
    // The second runs down the screen at x 500; the first runs east, `beside` px of it.
    let first = |one: f64, two: f64, beside: f64| {
        let mut street = Street::new();
        for (number, x, down) in [(0, 500.0 + beside, false), (1, 500.0, true)] {
            let heading = if down { Vec2::DOWN } else { Vec2::RIGHT };
            let id = CrowdId::Car(CarId(number));
            let car = street.body(id, Vec2::new(x, 1000.0), heading);
            street.push(car);
        }
        street.keeper.goes_first((0, one), (1, two))
    };
    // From the second's right is from the west of one that runs down.
    for (beside, from_the_right) in [(-100.0, true), (100.0, false), (0.0, false)] {
        assert_eq!(first(20.0, 20.0, beside), from_the_right, "{beside}");
        assert_eq!(first(20.0 + tie, 20.0, beside), from_the_right, "{beside}");
        assert_eq!(first(20.0, 20.0 + tie, beside), from_the_right, "{beside}");
        assert!(first(20.0, 21.0 + tie, beside), "{beside}");
        assert!(!first(21.0 + tie, 20.0, beside), "{beside}");
    }
}

/// Cars west of a boom that holds cars, each `short` px before the place it would stand at, at its speed.
fn before_a_boom(cars: &[(f64, f64)]) -> (Street, GateId) {
    let mut street = Street::new();
    let at = Vec2::new(600.0, 1000.0);
    let id = street.gates.add(GateState::new(at, true));
    let setback = street.keeper.car.stop_line_setback(false);
    for (number, &(short, speed)) in cars.iter().enumerate() {
        let mut car = street.queued(number as u32, at.x() - setback - short);
        car.body.now.speed = speed;
        car.body.now.nose = 20.0;
        street.add(car);
    }
    (street, id)
}

fn at_the_boom(street: &mut Street, her: Option<&HerNow>) {
    street.keeper.sort_by_kind();
    street.keeper.stop_for_gates(&mut around!(street), her, 0.6);
}

#[test]
fn a_boom_holds_the_nearest_car_before_it_a_setback_short() {
    let setback = Street::new().keeper.car.stop_line_setback(false);
    let (mut street, id) = before_a_boom(&[(100.0, 0.0), (8.0, 0.0)]);
    street.keeper.bodies[0].hold_at_a_gate(5.0);
    at_the_boom(&mut street, None);
    let told: Vec<f64> = street
        .keeper
        .bodies
        .iter()
        .map(|body| body.now().gate_hold)
        .collect();
    assert_eq!(
        told,
        [f64::INFINITY, f64::INFINITY],
        "a standing car brakes over no distance"
    );
    assert_eq!(street.gates.gate(id).held_for(), 0.0);
    // One that stands on its line or past it is held where it is.
    for (short, hold) in [(-0.5, 0.0), (-setback + 1.0, 0.0)] {
        let (mut street, id) = before_a_boom(&[(short, 0.0)]);
        at_the_boom(&mut street, None);
        assert_eq!(street.now(0).gate_hold, hold, "{short}");
        assert_eq!(street.gates.gate(id).held_for(), 0.6);
        at_the_boom(&mut street, None);
        assert!(street.gates.gate(id).is_boom_up(), "1.2 seconds are enough");
    }
    // A car that drives is held a setback before the boom, and counts for nothing until it stands.
    let stopped = tuning::CAR_STOPPED_SPEED;
    for (speed, counts) in [(stopped - 0.1, true), (stopped, false), (100.0, false)] {
        let (mut street, id) = before_a_boom(&[(-1.0, speed)]);
        at_the_boom(&mut street, None);
        assert_eq!(street.gates.gate(id).held_for() > 0.0, counts, "{speed}");
    }
    let (mut street, _) = before_a_boom(&[(8.0, 100.0), (60.0, 100.0)]);
    at_the_boom(&mut street, None);
    let told: Vec<f64> = street
        .keeper
        .bodies
        .iter()
        .map(|body| body.now().gate_hold)
        .collect();
    assert_eq!(told, [8.0, f64::INFINITY], "the nearest alone");
}

/// A car held at a boom that goes from before it is counted no more, whichever way it went: past it, too far, or gone.
#[test]
fn a_boom_counts_anew_for_the_next_car() {
    for short in [None, Some(500.0), Some(-500.0)] {
        let cars: Vec<(f64, f64)> = short.map(|short| (short, 0.0)).into_iter().collect();
        let (mut street, id) = before_a_boom(&cars);
        street.gates.gate_to_move(id).hold_for(0.5);
        at_the_boom(&mut street, None);
        assert_eq!(street.gates.gate(id).held_for(), 0.0, "{short:?}");
    }
    // So does one that has gone down.
    let (mut street, id) = before_a_boom(&[]);
    street.gates.gate_to_move(id).set_boom_up(true);
    street.gates.gate_to_move(id).hold_for(0.5);
    at_the_boom(&mut street, None);
    assert!(!street.gates.gate(id).is_boom_up());
    assert_eq!(street.gates.gate(id).held_for(), 0.0);
}

/// The sight of a junction is the sight of a boom: a car farther off than it is not held, however fast.
#[test]
fn a_boom_is_seen_from_as_far_as_a_junction() {
    let sight = tuning::CAR_JUNCTION_SIGHT;
    let setback = Street::new().keeper.car.stop_line_setback(false);
    for (along, held) in [(sight - 1.0, true), (sight + 1.0, false), (-30.0, false)] {
        let (mut street, _) = before_a_boom(&[(along - setback, 1000.0)]);
        at_the_boom(&mut street, None);
        assert_eq!(street.now(0).gate_hold < f64::INFINITY, held, "{along}");
    }
}

/// A boom the traffic never stops for holds nobody.
#[test]
fn a_boom_that_stays_up_for_the_traffic_holds_nobody() {
    let mut street = Street::new();
    let at = Vec2::new(600.0, 1000.0);
    let id = street.gates.add(GateState::new(at, false));
    let car = street.queued(0, 590.0);
    street.add(car);
    at_the_boom(&mut street, None);
    assert_eq!(street.now(0).gate_hold, f64::INFINITY);
    assert!(street.gates.gate(id).is_boom_up());
}

/// The arm stays up while a car is under it, two noses either way, and while her body or the stroller's could be.
#[test]
fn a_boom_stays_up_over_whoever_is_under_it() {
    let at = Vec2::new(600.0, 1000.0);
    let stays = |car_at: Option<f64>, her: Option<f64>| {
        let mut street = Street::new();
        let id = street.gates.add(GateState::new(at, true));
        street.gates.gate_to_move(id).set_boom_up(true);
        if let Some(off) = car_at {
            let mut car = street.queued(0, at.x() + off);
            car.body.now.nose = 20.0;
            street.add(car);
        }
        let her = her.map(|off| HerNow::standing(at + Vec2::new(0.0, off), Vec2::UP));
        at_the_boom(&mut street, her.as_ref());
        street.gates.gate(id).is_boom_up()
    };
    for (off, up) in [(-40.0, true), (40.0, true), (-41.0, false), (41.0, false)] {
        assert_eq!(stays(Some(off), None), up, "{off}");
    }
    let lattice = bare_streets().0;
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &Rc::new(lattice));
    let gate = rows.by_id("checkpoint_gate").expect("the gate's row");
    let reach = gate.on_the_street_at(at).solid_reach()
        + tuning::PLAYER_BODY_RADIUS
        + base::her_numbers::PRAM_BODY_RADIUS;
    assert!(stays(None, Some(reach)));
    assert!(!stays(None, Some(reach + 0.5)));
}

/// Each walker sees the nearest hut before him, the first of two as near, from as far as a hut is seen.
#[test]
fn a_walker_sees_the_nearest_hut_before_him() {
    let sees = |stands: &[Vec2], from: f64| {
        let mut street = Street::new();
        street.huts.huts = (0..stands.len())
            .map(|number| GateId(number as u32))
            .collect();
        street.huts.huts_stand_at = stands.to_vec();
        street.huts.huts_seen_from = from;
        let spy = street.spy(
            CrowdId::Walker(WalkerId(0)),
            Vec2::new(100.0, 100.0),
            Vec2::RIGHT,
        );
        let log = street.add(spy);
        street
            .keeper
            .hold_walkers_at_doors(&mut around!(street), 0.1);
        (said(&log, "hut_ahead"), said(&log, "keep_in_line"))
    };
    let at = |x: f64| Vec2::new(100.0 + x, 100.0);
    let line = vec!["keep_in_line 0.1".to_owned()];
    let ahead = |hut: u32, far: f64| vec![format!("hut_ahead Some((GateId({hut}), {far}.0))")];
    let none = vec!["hut_ahead None".to_owned()];
    assert_eq!(
        sees(&[at(50.0), at(30.0), at(40.0)], 60.0),
        (ahead(1, 30.0), line.clone())
    );
    assert_eq!(
        sees(&[at(30.0), at(30.0)], 60.0),
        (ahead(0, 30.0), line.clone())
    );
    assert_eq!(sees(&[at(30.0)], 20.0), (none, line));
    assert_eq!(sees(&[], 60.0), (vec![], vec![]));
}
