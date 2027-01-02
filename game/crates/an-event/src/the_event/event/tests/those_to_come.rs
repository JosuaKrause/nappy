//! Whether what chases, drives and leaves can stand on the core: a dog, a vehicle that lets a man out, the man who walks
//! back to it and a guard who leaves his barrier, each through its life and saved and restored in its middle.
//!
//! All of them are the crate's own. What is held here is the core's side: what it lends them, when it asks them, what it
//! keeps for them. The rules of each module stand beside it. Why they stand together: each such life needs an ability of
//! either module.

use super::*;
use rows::{HuntSpec, LethalSpec, NoticeSpec, PursuitSpec, RouteSpec, VehicleSpec};

const STANDS_WITH_HER: f64 = tuning::OFFICER_STOP_SECONDS;

/// The event as its plan brings it back: made anew, then given what the first one saved.
fn brought_back(street: &mut Street, event: &Event, asked: &Spawn) -> Event {
    let saved = event.save();
    let mut again = street.make_with(asked, &crate::EveryAbility);
    street.around(|around| again.restore(&saved, &mut around.on));
    again
}
/// The same, for one that is in the middle of what it does and not on its way out: nothing of its save is lost.
fn goes_on(street: &mut Street, event: &Event, asked: &Spawn) -> Event {
    let again = brought_back(street, event, asked);
    assert_eq!(again.save(), event.save());
    again
}
fn down(px: f64) -> Vec2 {
    here() + Vec2::new(0.0, px)
}
fn ends_her_day(street: &Street, event: &Event) -> bool {
    event.ends_her_day_at(&street.ground, &street.ways, &street.her)
}
/// What was told of its charge.
fn of_the_chase(street: &Street) -> Vec<Told> {
    let lines = street.told.iter().filter(|line| {
        matches!(
            line,
            Told::PursuitWarned(_)
                | Told::PursuitBegan(_)
                | Told::PursuitCaught(_)
                | Told::PursuitEnded { .. }
        )
    });
    lines.cloned().collect()
}
const WARNED: Told = Told::PursuitWarned("a_row");
const BEGAN: Told = Told::PursuitBegan("a_row");
const SHAKEN_OFF: Told = Told::PursuitEnded {
    row: "a_row",
    shaken_off: true,
};

/// It notices her at 200 px, warns for a second while she is that near, and comes at 90 px a second.
fn dog() -> Rc<EventDef> {
    row_of(|d| {
        d.notice = Some(NoticeSpec::at(200.0));
        d.pursuit = Some(PursuitSpec::at(90.0).warning_for(1.0).standing());
        d.lethal = LethalSpec::within(20.0);
        d.departs_at = 80.0;
    })
}

#[test]
fn a_dog_warns_her_out_and_ends_her_day_by_touch_and_goes_on_where_it_was() {
    let (mut street, row) = (Street::new(), dog());
    street.put_her(down(150.0));
    let mut stayed = street.make_with(&asked(&row), &crate::EveryAbility);
    street.step(&mut stayed, 0.5);
    let came_back = goes_on(&mut street, &stayed, &asked(&row));
    for mut event in [stayed, came_back] {
        assert!(event.now().is.telegraphing);
        assert_eq!(event.now().velocity, Vec2::ZERO);
        street.step(&mut event, 0.4);
        assert!(event.now().is.telegraphing, "its second is not over");
        assert_eq!(event.now().place, here());
        street.step(&mut event, 0.2);
        assert!(event.now().is.chasing && event.now().is.past_its_warning);
        assert!(event.now().velocity.y() > 0.0 && !ends_her_day(&street, &event));
        street.step(&mut event, 1.5);
        assert!(ends_her_day(&street, &event), "{:?}", event.now().place);
    }
    assert_eq!(of_the_chase(&street), [WARNED, BEGAN], "once in its life");
}

#[test]
fn a_dog_she_outruns_goes_away_from_her_and_is_gone_out_of_her_sight_alone() {
    let (mut street, row) = (Street::new(), dog());
    street.put_her(down(150.0));
    let mut event = street.make_with(&asked(&row), &crate::EveryAbility);
    street.step(&mut event, 1.2);
    street.her.run_excess = 1.0;
    street.step(&mut event, tuning::PURSUIT_SHAKEN_OFF * 0.5);
    let mut event = goes_on(&mut street, &event, &asked(&row));
    street.step(&mut event, tuning::PURSUIT_SHAKEN_OFF * 0.5 + 2.0 * STEP);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(event.now().is.given_up && !event.now().is.chasing);
    assert_eq!(event.now().facing, Vec2::new(0.0, -1.0));
    assert_eq!(of_the_chase(&street), [WARNED, BEGAN, SHAKEN_OFF]);
    let from = event.now().place;
    street.step(&mut event, 1.0);
    assert!((from.y() - event.now().place.y() - 80.0).abs() < 3.0);
    assert_eq!(event.now().phase, EventPhase::Leaving, "she sees it");
    street.put_her(event.now().place + Vec2::new(0.0, row.out_of_sight_beyond() + 1.0));
    street.step(&mut event, STEP);
    assert_eq!(event.now().phase, EventPhase::Gone);
}

/// A car that drives down the picture at 60 px a second, stops for her within 150 px and lets one man out.
fn patrol() -> Rc<EventDef> {
    row_of(|d| {
        d.look = rows::LookSpec::of(rows::event_def::Look::PoliceCar);
        let ground = base::VehicleFootprint::of("police_car").shape(false);
        d.body = rows::BodySpec::footprint(ground).walked_round().going_on();
        d.vehicle = Some(VehicleSpec::driving().on_the_ground_of("police_car"));
        d.route = RouteSpec::at(60.0, Kind::AlongStreet);
        d.notice = Some(NoticeSpec::at(150.0));
        d.hunting = Some(HuntSpec::letting_out(1));
        d.duration = 1.0;
    })
}
/// He warns for half a second as he is put down, runs at 100 px a second and stops her within 15 px.
fn officer() -> Rc<EventDef> {
    row_of(|d| {
        d.warning = rows::WarningSpec::lasting(0.5);
        d.pursuit = Some(
            PursuitSpec::at(100.0)
                .starting_by(rows::pursuit_spec::Start::SetsOffBesideHer)
                .stopping_her_for(20.0),
        );
        d.field = rows::FieldSpec::of(10.0, 15.0, 150.0);
        d.departs_at = 80.0;
    })
}
fn on_its_way(row: &Rc<EventDef>, length: f64) -> Spawn {
    let mut spawn = asked(row);
    spawn.route = vec![here(), down(length)];
    spawn
}

#[test]
fn a_car_is_solid_the_way_it_drives_and_never_comes_down_round_her() {
    let mut street = Street::new();
    let row = patrol();
    street.put_her(here() + Vec2::new(20.0, 0.0));
    let mut round_her = street.make_with(&on_its_way(&row, 400.0), &crate::EveryAbility);
    assert_eq!(round_her.now().solid, None, "she stands where it would be");
    street.put_her(down(1000.0));
    street.step(&mut round_her, STEP);
    assert!(round_her.now().solid.is_some(), "clear of her now");

    let mut event = street.make_with(&on_its_way(&row, 400.0), &crate::EveryAbility);
    let (shape, at) = event.now().solid.expect("from its first moment");
    assert_eq!(
        (at, Some(shape)),
        (here(), row.ground_shape_along(Vec2::DOWN))
    );
    street.step(&mut event, 1.0);
    let (_, at) = event.now().solid.expect("as it drives");
    assert_eq!(at, event.now().place);
    assert!((at.y() - here().y() - 60.0).abs() < 2.0 && event.now().is.driving);
    // It turns a corner, and its body with it.
    let mut spawn = asked(&row);
    spawn.route = vec![here(), down(30.0), down(30.0) + Vec2::new(400.0, 0.0)];
    let mut event = street.make_with(&spawn, &crate::EveryAbility);
    street.step(&mut event, 1.0);
    assert_eq!(event.seen().axis, Vec2::RIGHT);
    let (shape, _) = event.now().solid.expect("still");
    assert_eq!(Some(shape), row.ground_shape_along(Vec2::RIGHT));
    street.tell(&mut event, &EventWord::Retire);
    assert!(
        event.now().solid.is_some(),
        "she cannot walk through one that leaves"
    );
}

#[test]
fn a_car_stops_for_her_owes_its_man_and_waits_for_him_before_it_is_over() {
    let (mut street, row) = (Street::new(), patrol());
    street.view = SeenGround::around(down(5000.0));
    street.put_her(down(250.0));
    let mut event = street.make_with(&on_its_way(&row, 2000.0), &crate::EveryAbility);
    street.tell(&mut event, &EventWord::LetsOutAs(officer()));
    // Its tail was in a junction's box, where it would not stop either.
    street.step(&mut event, 2.0);
    assert!(event.now().is.waiting, "she would not see him get out");
    street.view = SeenGround::around(event.now().place);
    street.step(&mut event, STEP);
    assert!(!event.now().is.waiting);
    let vehicle = event.now().vehicle.clone().expect("a vehicle");
    assert_eq!((vehicle.officers_owed, vehicle.doors.len()), (1, 1));

    let mut event = goes_on(&mut street, &event, &on_its_way(&row, 2000.0));
    street.tell(&mut event, &EventWord::LetsOutAs(officer()));
    let owed = |event: &Event| event.now().vehicle.as_ref().map(|van| van.officers_owed);
    assert_eq!(owed(&event), Some(1), "he is owed after a save too");
    let man = street
        .others
        .stand(EventNow::standing(&officer(), vehicle.doors[0][0]));
    street.tell(&mut event, &EventWord::LetOut(man));
    assert_eq!(owed(&event), Some(0));
    street.step(&mut event, row.telegraphs_for() + row.lasts_for() + 1.0);
    assert!(event.now().phase < EventPhase::Leaving, "its man is out");
    street.others.live.take(man);
    street.step(&mut event, 2.0 * STEP);
    assert_eq!(event.now().phase, EventPhase::Leaving);
}

#[test]
fn a_car_that_may_not_go_on_takes_its_step_and_the_end_of_its_route_back() {
    let (mut street, row) = (
        Street::new(),
        row_of(|d| {
            d.body = rows::BodySpec::footprint(base::GroundShape::point(10.0));
            d.vehicle = Some(VehicleSpec::driving());
            d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives();
        }),
    );
    let keeps = 10.0 + tuning::PLAYER_BODY_RADIUS;
    street.put_her(down(30.5 + keeps - 0.25));
    let mut event = street.make_with(&on_its_way(&row, 30.5), &crate::EveryAbility);
    street.step(&mut event, 2.0);
    let stands = event.now().place;
    // A step of a px more would leave it nearer her than it may come.
    assert!((stands.y() - down(29.0).y()).abs() < 0.1, "{stands:?}");
    assert!(event.now().phase < EventPhase::Parked);
    assert_eq!(event.seen().covered_last_step, 0.0);
    street.put_her(down(400.0));
    street.step(&mut event, 0.2);
    assert_eq!(
        (event.now().phase, event.now().place),
        (EventPhase::Parked, down(30.5))
    );
    assert_eq!(event.seen().travelled, 30.5);
    // Set on the last px of its route it has not run past its end yet: it parks in its first step, as the old game's did.
    let mut again = goes_on(&mut street, &event, &on_its_way(&row, 30.5));
    street.step(&mut again, STEP);
    assert_eq!(
        (again.now().phase, again.now().place),
        (EventPhase::Parked, down(30.5))
    );
}

/// An officer who got out of a vehicle that stands 40 px above him.
fn out_of_a_vehicle(street: &mut Street) -> (Event, Vec2) {
    let mut event = street.make_with(&asked(&officer()), &crate::EveryAbility);
    let door = event.now().place;
    let vehicle = street
        .others
        .stand(EventNow::standing(&patrol(), door - Vec2::new(0.0, 40.0)));
    let brother = street.others.stand(EventNow::standing(&officer(), door));
    let now = street.others.live.get_mut(vehicle).expect("it stands");
    now.vehicle = Some(VehicleNow {
        has_parked: false,
        officers_owed: 0,
        lets_out: None,
        officers: vec![event.now().id, brother],
        doors: Vec::new(),
    });
    let at = now.place;
    street.tell(&mut event, &EventWord::GotOutOf { vehicle, at });
    (event, door)
}

#[test]
fn a_man_looks_at_her_as_he_gets_out_and_away_from_his_vehicle_where_nobody_is() {
    let mut street = Street::new();
    // A little nearer to the slant than to straight down, where one who turned there would be drawn straight down still.
    street.put_her(here() + Vec2::new(100.0, 200.0));
    let (event, door) = out_of_a_vehicle(&mut street);
    let to_her = door.direction_to(street.her.place);
    assert_eq!(event.now().facing, to_her);
    let nearest = base::eight_direction::nearest(to_her);
    assert_eq!(i64::from(event.seen().way), nearest, "drawn so at once");
    let straight_down = base::eight_direction::nearest(Vec2::DOWN);
    assert_eq!(
        base::eight_direction::update(straight_down, to_her, 0.0),
        straight_down
    );

    let mut spawn = asked(&officer());
    spawn.facing = Vec2::RIGHT;
    let word = |at| EventWord::GotOutOf {
        vehicle: EventId {
            seat: 3,
            filling: 1,
        },
        at,
    };
    for (vehicle, faces) in [(-40.0, Vec2::DOWN), (0.0, Vec2::RIGHT)] {
        let mut event = street.make_with(&spawn, &crate::EveryAbility);
        street.around(|around| event.hear(&word(down(vehicle)), None, &mut around.on));
        assert_eq!(event.now().facing, faces, "{vehicle}");
    }
    let mut thing = street.spawned(&asked(&row_of(|_| {})), Vec::new());
    street.tell(&mut thing, &word(here() - Vec2::new(40.0, 0.0)));
    assert_eq!(thing.now().facing, Vec2::DOWN, "it is no man on foot");
}

#[test]
fn a_man_stops_her_calls_the_others_off_and_walks_back_in_her_sight_to_his_door() {
    let mut street = Street::new();
    street.put_her(down(250.0));
    let (mut event, door) = out_of_a_vehicle(&mut street);
    street.step(&mut event, 0.5 + 1.0);
    goes_on(&mut street, &event, &asked(&officer()));
    street.step(&mut event, 1.0);
    assert_eq!(event.now().phase, EventPhase::Stopped);
    assert!(event.now().is.stopping_her);
    let (stands, stopped) = (event.now().place, of_the_chase(&street));
    assert_eq!(stopped.last(), Some(&Told::PursuitCaught("a_row")));
    // He ends it himself, and she stands there: he may not vanish, however long he takes.
    street.step(&mut event, STANDS_WITH_HER - 0.3);
    assert_eq!(event.now().phase, EventPhase::Stopped);
    goes_on(&mut street, &event, &asked(&officer()));
    street.step(&mut event, 0.4);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(event.now().place.y() < stands.y(), "back the way he came");
    street.step(&mut event, 1.0);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    street.step(&mut event, stands.distance_to(door) / 80.0);
    assert_eq!(
        (event.now().phase, event.now().place),
        (EventPhase::Gone, door)
    );
    assert_eq!(of_the_chase(&street), stopped, "a catch ends a charge once");
}

#[test]
fn whoever_ends_the_event_in_his_own_turn_is_asked_by_what_takes_it_away() {
    let mut street = Street::new();
    street.put_her(down(100.0));
    let (mut event, _) = out_of_a_vehicle(&mut street);
    street.step(&mut event, 1.5 + STANDS_WITH_HER + 0.2);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    let words = street.to_others.iter().map(|(_, word)| word);
    let brothers: Vec<&EventWord> = words
        .filter(|word| !matches!(word, EventWord::OpenTheDoor))
        .collect();
    assert!(matches!(brothers[..], [EventWord::Retire]), "{brothers:?}");
    let from = event.now().place;
    street.step(&mut event, 0.5);
    let back = event.now().place.distance_to(here());
    assert!(back < from.distance_to(here()), "he walks back to it");
}

/// A barrier across the street whose guard comes for her at 120 px a second once she is within 150 px.
fn roadblock() -> Rc<EventDef> {
    row_of(|d| {
        d.body = rows::BodySpec::solid(base::GroundShape::point(40.0));
        d.notice = Some(NoticeSpec::at(150.0));
        d.pursuit = Some(
            PursuitSpec::at(120.0)
                .standing()
                .warning_for(1.0)
                .leaving_its_body(),
        );
        d.lethal = LethalSpec::within(20.0);
        d.field = rows::FieldSpec::of(0.0, 40.0, 150.0);
    })
}
fn is_a_barrier_alone(event: &Event) -> bool {
    let now = event.now();
    now.phase == EventPhase::BarrierAlone && now.is.waiting && !now.is.chasing
}

#[test]
fn a_guard_leaves_his_barrier_standing_and_once_he_is_gone_it_is_a_barrier_alone() {
    let (mut street, row) = (Street::new(), roadblock());
    street.put_her(down(120.0));
    let mut event = street.make_with(&asked(&row), &crate::EveryAbility);
    let solid = event.now().solid_box;
    assert_eq!(solid.map(|solid| solid.size), Some(Vec2::new(80.0, 80.0)));
    assert_eq!(
        event.seen().posts.as_ref().map(|posts| posts.posted.len()),
        Some(2)
    );
    street.step(&mut event, 0.5);
    assert!(event.now().place.distance_to(here()) > 20.0, "at his post");
    assert_eq!(
        (event.now().body_place, event.seen().body_place),
        (here(), here())
    );
    let armed = goes_on(&mut street, &event, &asked(&row));
    assert!(
        armed.now().is.telegraphing,
        "he is still there after a save"
    );
    street.step(&mut event, 1.0);
    assert!(event.now().is.chasing);
    assert_eq!(event.now().solid_box, solid);
    assert!(!event.now().guard.expect("a guard's barrier").is_gone);

    // The row of a barrier has no speed to leave at: he goes at the one he came at.
    assert_eq!(row.departure_speed(), 0.0);
    street.tell(&mut event, &EventWord::GiveUpTheChase);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(event.now().guard.expect("still").is_gone);
    let from = event.now().place;
    street.step(&mut event, 0.5);
    assert!((event.now().place.distance_to(from) - 60.0).abs() < 3.0);
    assert_eq!(event.now().solid_box, solid);

    let told = street.told.len();
    let back = brought_back(&mut street, &event, &asked(&row));
    street.put_her(event.now().place + Vec2::new(0.0, row.out_of_sight_beyond() + 9.0));
    street.step(&mut event, STEP);
    for (mut event, name) in [(event, "he went"), (back, "came back")] {
        assert!(is_a_barrier_alone(&event), "{name}");
        assert!(event.now().guard.expect("still").is_gone, "{name}");
        assert_eq!(
            (event.now().place, event.now().solid_box),
            (here(), solid),
            "{name}"
        );
        street.put_her(down(100.0));
        street.step(&mut event, 3.0);
        assert!(is_a_barrier_alone(&event), "{name}: he does not come again");
        let mut ended = Vec::new();
        event.charge_ends(ChargeEnd::CutShort, &mut ended);
        assert_eq!(ended, [], "{name}: his charge was over before");
        let again = brought_back(&mut street, &event, &asked(&row));
        assert!(is_a_barrier_alone(&again), "{name}, and once more");
    }
    assert!(
        street.told[told..]
            .iter()
            .all(|line| matches!(line, Told::EventTelegraphed(..) | Told::EventActivated(..)))
    );
}

#[test]
fn a_guard_who_left_keeps_his_own_way_out() {
    let (mut street, row) = (Street::new(), roadblock());
    street.put_her(down(120.0));
    let mut event = street.make_with(&asked(&row), &crate::EveryAbility);
    street.step(&mut event, 1.2);
    let along = EventWord::LeaveAlong {
        way: vec![down(-300.0)],
        speed: None,
        keep_off: base::CellRect::default(),
    };
    street.tell(&mut event, &along);
    assert!(event.now().is.chasing && event.now().way_left.is_empty());
}

#[test]
fn a_way_chosen_for_it_takes_it_out_in_front_of_her_and_ends_its_charge() {
    let way = vec![down(-40.0), down(-300.0)];
    let along = |speed| EventWord::LeaveAlong {
        way: way.clone(),
        speed,
        keep_off: base::CellRect::default(),
    };
    let mut street = Street::new();
    street.put_her(down(150.0));
    let mut event = street.make_with(&asked(&dog()), &crate::EveryAbility);
    street.step(&mut event, 1.2);
    let from = event.now().place;
    street.tell(&mut event, &along(None));
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert_eq!(event.now().way_left, way);
    let ended = Told::PursuitEnded {
        row: "a_row",
        shaken_off: false,
    };
    assert_eq!(of_the_chase(&street), [WARNED, BEGAN, ended]);
    street.step(&mut event, 1.0);
    assert!((from.y() - event.now().place.y() - 80.0).abs() < 3.0);
    street.tell(&mut event, &along(Some(30.0)));
    let from = event.now().place;
    street.step(&mut event, 0.5);
    assert!(
        (from.distance_to(event.now().place) - 15.0).abs() < 1.0,
        "another way on"
    );

    street.tell(&mut event, &along(Some(0.0)));
    street.step(&mut event, STEP);
    let covered = event.seen().covered_last_step;
    assert!((covered - 80.0 * STEP).abs() < 1e-3, "at its own again");
    let parks = row_of(|d| {
        d.route = RouteSpec::at(60.0, Kind::AlongStreet).parking_where_it_arrives();
    });
    let mut event = street.make(&asked(&parks));
    street.tell(&mut event, &along(None));
    assert_eq!(event.now().phase, EventPhase::Leaving, "it does not park");

    // Who has no speed of its own goes at the one it is given, and without one is gone.
    for (speed, phase) in [
        (Some(50.0), EventPhase::Leaving),
        (Some(0.0), EventPhase::Gone),
        (None, EventPhase::Gone),
    ] {
        let mut event = street.make_with(&asked(&row_of(|_| {})), &crate::EveryAbility);
        street.tell(&mut event, &along(speed));
        assert_eq!(event.now().phase, phase, "{speed:?}");
        street.tell(&mut event, &EventWord::TakeAway);
        street.tell(&mut event, &along(Some(50.0)));
        assert_eq!(event.now().phase, EventPhase::Gone);
    }
}
