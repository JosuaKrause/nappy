//! What an event does to the baby's meter: how loud it is before, during and after, where it reaches, and what its
//! stop will cost.

use crate::the_event::event::Event;
use crate::the_event::testing::*;
use base::Vec2;
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, BirdSeen, EventCore, EventNow, EventSeen,
    EventWord, Gives, LiveEvent,
};
use rows::route_spec::Kind;
use rows::{EventDef, FieldSpec, NoticeSpec, PursuitSpec, RouteSpec};
use std::rc::Rc;

fn made(row: &Rc<EventDef>) -> (Street, Event) {
    let mut street = Street::new();
    let event = street.with(row, Vec::new());
    (street, event)
}

/// What it gives at its middle, now and in a second.
fn at_its_middle(street: &Street, event: &Event) -> (f64, f64) {
    let at = event.now().place;
    (
        event.gives_at(&street.ground, at, 0.0),
        event.gives_at(&street.ground, at, 1.0),
    )
}

#[test]
fn a_warning_is_quiet_and_what_it_is_on_its_way_to_is_not() {
    let (mut street, mut event) = made(&row_of(|_| {}));
    assert_eq!(at_its_middle(&street, &event), (1.5, 10.0));
    assert!(
        event.loudest_at(event.now().place) == 10.0 && event.mean_at(event.now().place) == 10.0
    );
    street.step(&mut event, 2.1);
    assert_eq!(at_its_middle(&street, &event), (10.0, 10.0));
    assert_eq!(event.seen().intensity, 1.0);

    let waits = row_of(|d| d.notice = Some(NoticeSpec::at(50.0)));
    let (street, event) = made(&waits);
    assert_eq!(
        at_its_middle(&street, &event).0,
        10.0,
        "the man stands there"
    );
    let quietly = row_of(|d| d.notice = Some(NoticeSpec::at(50.0).quietly()));
    let (street, event) = made(&quietly);
    assert_eq!(at_its_middle(&street, &event).0, 1.5);
    assert!((event.seen().intensity - 0.15).abs() < 1e-12);
}

#[test]
fn its_noise_ends_with_its_reach_and_what_has_no_noise_is_marked_at_full() {
    let (street, event) = made(&row_of(|_| {}));
    let at = event.now().place;
    let beside = |px: f64| at + Vec2::new(px, 0.0);
    assert!(event.field_reaches(beside(149.5)) && !event.field_reaches(beside(150.5)));
    assert!(event.gives_at(&street.ground, beside(149.0), 0.0) > 0.0);
    assert_eq!(event.gives_at(&street.ground, beside(151.0), 0.0), 0.0);
    assert!(event.loudest_at(beside(39.0)) == 10.0 && event.loudest_at(beside(100.0)) < 10.0);
    let (_, silent) = made(&row_of(|d| d.field = FieldSpec::of(0.0, 40.0, 150.0)));
    assert_eq!(silent.seen().intensity, 1.0);
    assert_eq!(silent.loudest_at(silent.now().place), 0.0);
}

#[test]
fn a_pulse_counts_at_its_average_over_what_lies_ahead() {
    let row = row_of(|d| d.field = d.field.pulsing_every(4.0));
    let (mut street, mut event) = made(&row);
    let at = event.now().place;
    assert!((event.mean_at(at) - 6.25).abs() < 1e-12);
    assert_eq!(event.loudest_at(at), 10.0);
    street.step(&mut event, 2.7);
    let age = event.now().age;
    let average: f64 = (0..5000)
        .map(|n| row.peak_through(age + (f64::from(n) + 0.5) * 0.001, 0.0, -1.0))
        .sum::<f64>()
        / 5000.0;
    let ahead = event.gives_at(&street.ground, at, 1.0);
    assert!((ahead - average).abs() < 1e-3, "{ahead} {average}");
    let now = row.peak_through(age, 0.0, -1.0);
    assert_eq!(event.gives_at(&street.ground, at, 0.0), now);
}

#[test]
fn a_swell_grows_from_the_end_of_the_warning_over_the_time_it_lasts() {
    let row = row_of(|d| {
        d.field = d.field.swelling_by(3.0);
        d.duration = 10.0;
    });
    let (mut street, mut event) = made(&row);
    street.step(&mut event, 7.0);
    let found = at_its_middle(&street, &event).0;
    assert!((found - 20.0).abs() < 0.1, "{found}");
}

#[test]
fn what_lies_ahead_is_heard_from_where_it_will_be() {
    let row = row_of(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet));
    let mut street = Street::new();
    let mut spawn = asked(&row);
    spawn.route = vec![here(), here() + Vec2::new(0.0, 600.0)];
    let mut event = street.spawned(&spawn, Vec::new());
    street.step(&mut event, 2.1);
    let at = event.now().place + Vec2::new(90.0, 0.0);
    let now = event.gives_at(&street.ground, at, 0.0);
    let ahead = event.gives_at(&street.ground, at + Vec2::new(0.0, 120.0), 2.0);
    assert!((now - ahead).abs() < 1e-3 && now > 0.0, "{now} {ahead}");
}

#[test]
fn a_long_body_is_heard_further_along_itself_and_a_thing_that_goes_further_ahead() {
    let heard_to = |event: &Event, way: Vec2| {
        let reaches = |px: &f64| event.field_reaches(event.now().place + way * *px);
        (0..400).map(f64::from).take_while(reaches).count()
    };
    let long = row_of(|d| {
        d.body = rows::BodySpec::solid(base::GroundShape::segment(50.0, 10.0)).as_a_spread();
    });
    let (_, event) = made(&long);
    let along = event.seen().axis;
    assert_eq!(heard_to(&event, along), 201, "150 px from its end");
    assert_eq!(heard_to(&event, along.orthogonal()), 151);

    let goes = row_of(|d| d.route = RouteSpec::at(60.0, Kind::AlongStreet));
    let mut street = Street::new();
    let mut spawn = asked(&goes);
    spawn.route = vec![here(), here() + Vec2::new(0.0, 600.0)];
    let event = street.spawned(&spawn, Vec::new());
    let (ahead, behind) = (heard_to(&event, Vec2::DOWN), heard_to(&event, -Vec2::DOWN));
    assert!(ahead > 151 && behind < 151, "{ahead} {behind}");
}

/// Two birds, 100 px either side of it, each heard within 50 px.
struct Birds;

impl Ability for Birds {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Flock
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {}
    fn bird_reach(&self) -> Option<f64> {
        Some(50.0)
    }
    fn shows(&self, _now: &mut EventNow, seen: &mut EventSeen) {
        seen.flock = [-100.0, 100.0]
            .map(|x| BirdSeen {
                place: Vec2::new(x, 0.0),
                velocity: Vec2::ZERO,
                heading: Vec2::RIGHT,
                lift: 0.0,
                wingbeat: 0.0,
            })
            .to_vec();
    }
}

#[test]
fn a_flock_is_heard_round_its_birds_each_with_its_share() {
    let row = row_of(|d| {
        d.warning = rows::WarningSpec::lasting(0.0);
        d.field = FieldSpec::of(10.0, 20.0, 150.0);
    });
    let mut street = Street::new();
    let mut event = street.with(&row, vec![Box::new(Birds)]);
    street.step(&mut event, STEP);
    let at = event.now().place;
    let beside = |px: f64| at + Vec2::new(px, 0.0);
    assert_eq!(event.gives_at(&street.ground, beside(100.0), 0.0), 5.0);
    assert_eq!(event.gives_at(&street.ground, beside(-100.0), 0.0), 5.0);
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0, "between them");
    assert!(event.field_reaches(beside(145.0)));
    assert!(!event.field_reaches(at) && !event.field_reaches(beside(155.0)));
}

#[test]
fn what_another_ability_says_it_gives_stands_in_place_of_its_own_and_its_extra_counts_only_now() {
    let mut street = Street::new();
    let answers = Answers {
        loudness: Some(4.0),
        adds: 2.0,
        ..Answers::default()
    };
    let mut event = street.with(&row_of(|_| {}), vec![Box::new(answers)]);
    street.step(&mut event, 2.1);
    assert_eq!(at_its_middle(&street, &event), (6.0, 4.0));
}

/// The points the stop of a man at (800, 800) will cost her `px` to his side, after `spoil` has been at it.
fn stop_costs(px: f64, spoil: impl Fn(&mut Street, &mut Event)) -> f64 {
    let row = row_of(|d| {
        d.warning = rows::WarningSpec::lasting(0.1);
        d.pursuit = Some(PursuitSpec::at(90.0).stopping_her_for(20.0));
    });
    let goes = Answers {
        kind: Some(AbilityKind::Departure),
        leaves_at: Some(60.0),
        ..Answers::default()
    };
    let mut street = Street::new();
    let mut event = street.with(&row, vec![Box::new(goes)]);
    street.step(&mut event, 0.2);
    spoil(&mut street, &mut event);
    let at = event.now().place + Vec2::new(px, 0.0);
    event.costs_if_it_catches(at)
}

fn lands(street: &mut Street, event: &mut Event, away: f64, sensitivity: f64) {
    street.lands = Some(ports::AllThatLands {
        her: street.her.ground,
        her_velocity: Vec2::new(away, 0.0),
        decay_rate: 0.0,
        sensitivity,
        total: 0.0,
        decay_taken: 0.0,
    });
    street.step(event, STEP);
}

#[test]
fn a_stop_costs_her_when_it_can_reach_her_in_the_seconds_ahead() {
    let spoil = |_: &mut Street, _: &mut Event| {};
    // It stops her 40 px off, and closes at 90 px a second for 5 seconds.
    assert_eq!(stop_costs(10.0, spoil), 20.0);
    assert_eq!(stop_costs(489.0, spoil), 20.0);
    assert_eq!(stop_costs(491.0, spoil), 0.0);
    assert_eq!(
        stop_costs(300.0, |s, e| lands(s, e, 100.0, 1.0)),
        0.0,
        "she outruns it"
    );
    assert_eq!(stop_costs(39.0, |s, e| lands(s, e, 100.0, 1.0)), 20.0);
    assert_eq!(stop_costs(300.0, |s, e| lands(s, e, 40.0, 1.0)), 0.0);
    assert_eq!(stop_costs(280.0, |s, e| lands(s, e, 40.0, 1.0)), 20.0);
    assert_eq!(stop_costs(10.0, |s, e| lands(s, e, 0.0, 0.5)), 10.0);
}

#[test]
fn a_stop_that_cannot_happen_costs_nothing() {
    assert_eq!(stop_costs(10.0, |_, e| e.be_outranked(true)), 0.0);
    assert_eq!(stop_costs(10.0, |s, e| s.tell(e, &EventWord::Retire)), 0.0);
    assert_eq!(
        stop_costs(10.0, |s, e| s.tell(e, &EventWord::TakeAway)),
        0.0
    );
    let held = |street: &mut Street, event: &mut Event| {
        street.her.is_held_at_a_door = true;
        event.mind_her(&street.her.clone());
    };
    assert_eq!(stop_costs(10.0, held), 0.0);
    let row = row_of(|d| d.pursuit = Some(PursuitSpec::at(90.0).stopping_her_for(20.0)));
    let mut street = Street::new();
    let stopped = Answers {
        says: vec![AbilityAsk::HasStoppedHer],
        ..Answers::default()
    };
    let event = street.with(&row, vec![Box::new(stopped)]);
    assert_eq!(event.costs_if_it_catches(event.now().place), 0.0);
    let waits = row_of(|d| {
        d.notice = Some(NoticeSpec::at(1.0));
        d.pursuit = Some(PursuitSpec::at(90.0).stopping_her_for(20.0));
    });
    let (_, event) = made(&waits);
    assert_eq!(event.costs_if_it_catches(event.now().place), 0.0);
}
