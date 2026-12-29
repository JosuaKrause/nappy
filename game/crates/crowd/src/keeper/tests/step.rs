//! One step of the crowd: what of the keeper's happens in it.

use super::a_shot::{Camera, car};
use super::spy::said;
use super::*;
use facts::MoveProposal;

const STEP: f64 = 0.25;

#[test]
fn a_walker_given_up_is_set_down_at_the_next_step_and_only_then() {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    let spy = street.spy(CrowdId::Walker(WalkerId(0)), at, Vec2::DOWN);
    let log = street.add(spy);
    let city = CityNow {
        map: &street.map,
        today: &street.today,
    };
    street
        .keeper
        .give_up_the_walker(city, WalkerId(0), &mut street.huts);
    assert_eq!(said(&log, "given_up"), [""; 0]);
    for _ in 0..2 {
        street.step_of(None, STEP);
    }
    assert_eq!(said(&log, "given_up"), ["given_up"]);
}

/// The field goes to where she or the camera is, and a shot's walkers are seated as it goes, with no cut.
#[test]
fn a_step_takes_the_field_along_and_seats_the_walkers_coming_in() {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    let spy = street.spy(CrowdId::Walker(WalkerId(0)), at, Vec2::DOWN);
    let log = street.add(spy);
    let far = street.city().world_size() * 0.75;
    street.focus = Some(far);
    street.keeper.streets_coming_in = Some(StreetsComingIn::new(50, Random::new(1)));
    street.step_of(None, STEP);
    assert_eq!(street.keeper.grounds.field.center(), far);
    assert_eq!(said(&log, "seated"), ["seated false"]);
}

#[test]
fn the_events_figures_the_curbs_and_the_road_each_take_note_of_a_step() {
    let mut street = Street::new();
    let at = street.in_a_lane(false);
    let mut figure = MoveProposal::new(false);
    figure.use_body_radius(10.0);
    let figure = street.moves.proposed.join(figure, at);
    assert!(!street.moves.keepers.has_any());
    let mut lights = street.lights.clone();
    street.step_of(None, STEP);
    // A figure that has moved since it was last gathered is in somebody's way.
    let moved = street
        .moves
        .proposed
        .the_move_mut(figure)
        .expect("it is listed");
    moved.place(at + Vec2::new(8.0, 0.0));
    let mut curbs = street.keeper.grounds.curbs.clone();
    let mut road = street.keeper.grounds.road.clone();
    street.step_of(None, STEP);
    assert!(street.moves.keepers.has_any());
    lights.advance(STEP);
    lights.advance(STEP);
    curbs.a_step_goes_by(street.city(), &lights);
    assert_eq!(
        format!("{:?}", street.keeper.grounds.curbs),
        format!("{curbs:?}")
    );
    road.a_step_goes_by();
    road.rebuild(&[]);
    road.rebuild_boxes(&[]);
    assert_eq!(
        format!("{:?}", street.keeper.grounds.road),
        format!("{road:?}")
    );
}

/// What the day shuts after its morning is shut at the next step.
#[test]
fn a_step_knows_what_has_been_shut_since_the_last() {
    let mut street = Street::new();
    street.step_of(None, STEP);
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
    street.step_of(None, STEP);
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

/// A step looks to her, to the cars' queues and turns, to who is on the road, to the junctions and to the booms.
#[test]
fn a_step_orders_the_traffic_before_the_bodies_move() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let junction = Cell::new(2, 2);
    let mut turner = street.spy(
        CrowdId::Car(CarId(0)),
        at + Vec2::new(0.0, 500.0),
        Vec2::RIGHT,
    );
    let landing = at.x() + 300.0;
    let lane = LaneKey(9);
    turner.body.now.lane = LaneKey(10);
    turner.body.now.box_held = Some((junction, 1));
    turner.body.now.turn = Some(ports::TurnNow {
        junction,
        entry: Vec2::ZERO,
        entry_heading: Vec2::DOWN,
        exit: Vec2::new(landing, at.y()),
        exit_heading: Vec2::RIGHT,
        exit_lane: lane,
        exit_corridor: 4,
        length: 100.0,
        covered: 0.0,
        radius: 60.0,
        room_behind: 30.0,
    });
    street.add(turner);
    let mut follower = street.spy(CrowdId::Car(CarId(1)), at, Vec2::RIGHT);
    follower.body.now.lane = lane;
    follower.body.now.along = at.x();
    follower.body.now.junction_ahead = Some((Cell::new(3, 3), 60.0));
    let log = street.add(follower);
    let gate = street
        .gates
        .add(GateState::new(at + Vec2::new(2000.0, 0.0), true));
    street.gates.gate_to_move(gate).set_boom_up(true);
    let reach = street.keeper.under_the_boom(at + Vec2::new(2000.0, 0.0));
    let her = HerNow::standing(at + Vec2::new(2000.0, reach - 2.0), Vec2::UP);
    for _ in 0..3 {
        street.step_of(Some(&her), STEP);
    }
    assert!(street.gates.gate(gate).is_boom_up(), "she is under it");
    assert_eq!(street.now(1).gap_ahead, landing - 30.0 - at.x());
    let road = &street.keeper.grounds.road;
    assert_eq!(road.room_ahead(lane, landing - 10.0), Some(10.0));
    assert!(!said(&log, "told_of_nobody").is_empty(), "she is far off");
    assert!(!said(&log, "told_of_people").is_empty());
    assert!(!said(&log, "junction").is_empty());
}

#[test]
fn a_step_seats_the_shots_next_car() {
    let mut street = Street::new();
    let at = street.in_a_lane(true);
    let off = car(&street, at.x() - 330.0, 1.0, 130.0);
    street.seats(&[off]);
    assert_eq!(street.keeper.shot_cars.len(), 0);
    street.camera = Some(Camera { at, now: 1.0 });
    street.step_of(None, STEP);
    assert_eq!(street.keeper.shot_cars.len(), 1);
}

/// Who waits at a hut hears of its line once everybody has stepped, whoever of them left it.
#[test]
fn the_line_at_a_hut_is_heard_of_behind_every_step() {
    let mut street = Street::new();
    let logs: Vec<_> = (0..2)
        .map(|number| {
            let who = CrowdId::Walker(WalkerId(number));
            let at = Vec2::new(100.0 + 200.0 * f64::from(number), 100.0);
            let spy = street.spy(who, at, Vec2::RIGHT);
            street.add(spy)
        })
        .collect();
    street.step_of(None, STEP);
    for log in logs {
        let said = log.borrow();
        let last = |word: &str| said.iter().rposition(|line| line.starts_with(word));
        assert!(last("hear_of_the_line") > last("step"), "{said:?}");
        assert!(last("step").is_some());
    }
}
