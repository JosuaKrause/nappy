use super::*;
use crate::Event;
use crate::that_chase::testing::*;
use base::CellRect;
use facts::{EventId, WorldMap};
use ports::{EventNow, LiveEvent, PathAsk, Told, VehicleNow};
use rows::pursuit_spec::Start;
use rows::{EventDef, FieldSpec, LethalSpec, PursuitSpec, WarningSpec};
use std::rc::Rc;

/// He comes at once at 100 px a second and stops her within 15 px, for 20 points.
fn officer() -> Rc<EventDef> {
    row_of(|d| {
        d.warning = WarningSpec::lasting(0.0);
        d.pursuit = Some(
            PursuitSpec::at(100.0)
                .starting_by(Start::ArrivesChasing)
                .stopping_her_for(20.0),
        );
        d.field = FieldSpec::of(10.0, 15.0, 150.0);
        d.departs_at = 60.0;
    })
}
fn stops_her(event: &Event) -> bool {
    event.now().phase == EventPhase::Stopped
}
/// The vehicle he and `with` got out of, right behind him.
fn gets_out(street: &mut Street, event: &mut Event, with: &[EventId]) {
    let vehicle = street
        .others
        .stand(EventNow::standing(&officer(), down(-30.0)));
    let now = street.others.live.get_mut(vehicle).expect("it stands");
    now.vehicle = Some(VehicleNow {
        has_parked: true,
        officers_owed: 0,
        lets_out: None,
        officers: std::iter::once(event.now().id)
            .chain(with.iter().copied())
            .collect(),
        doors: Vec::new(),
    });
    street.tell(
        event,
        &EventWord::GotOutOf {
            vehicle,
            at: down(-30.0),
        },
    );
}

#[test]
fn he_stops_her_within_his_reach_along_a_clear_line_and_never_inside_a_hut() {
    let mut street = Street::new();
    let near = || down(14.0 + 100.0 * STEP);
    for (at, wall, held, stops) in [
        (near(), false, false, true),
        (near() + Vec2::new(0.0, 1.5), false, false, false),
        (near(), true, false, false),
        (near(), false, true, false),
    ] {
        street.put_her(at);
        street.her.is_held_at_a_door = held;
        street.ways.shut = Vec::new();
        if wall {
            // Her own tile alone: he sees no way to her from beside it.
            street.ways.tile = 4.0;
            let cell = |of: f64| base::floats::floori(of / 4.0) as i32;
            street.ways.shut = vec![base::Cell::new(cell(at.x()), cell(at.y()))];
        }
        let mut event = made(&mut street, &officer());
        street.step(&mut event, STEP);
        assert_eq!(stops_her(&event), stops, "{at:?} {wall} {held}");
        street.ways.tile = 32.0;
    }
    street.her.is_held_at_a_door = false;
    street.ways.shut.clear();
    street.put_her(near());
    let harmless = row_of(|d| {
        d.warning = WarningSpec::lasting(0.0);
        d.pursuit = Some(PursuitSpec::at(100.0).starting_by(Start::ArrivesChasing));
        d.lethal = LethalSpec::within(15.0);
    });
    let mut event = made(&mut street, &harmless);
    street.step(&mut event, STEP);
    assert!(!stops_her(&event), "his catch is no stop");
}

#[test]
fn the_stop_lands_its_points_in_a_second_and_then_he_is_over() {
    let mut street = Street::new();
    street.put_her(down(15.0));
    let mut event = made(&mut street, &officer());
    street.step(&mut event, STEP);
    assert!(stops_her(&event));
    let gives = |street: &Street, event: &Event| {
        ports::Gives::gives_at(event, &street.ground, event.now().place, 0.0)
    };
    assert_eq!(gives(&street, &event), 40.0, "twice the mean at once");
    let mut landed = 0.0;
    let at = event.now().place;
    let mut steps = 0;
    while stops_her(&event) {
        landed += gives(&street, &event) * STEP;
        street.step(&mut event, STEP);
        steps += 1;
        assert_eq!(event.now().place, at, "he stands with her");
    }
    assert!((59..=61).contains(&steps), "{steps}");
    assert!((landed - 20.0).abs() < 0.5, "{landed}");
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert_eq!(gives(&street, &event), 0.0);
    let caught = told(&street, |line| matches!(line, Told::PursuitCaught(_)));
    assert_eq!(caught, 1);
}

#[test]
fn the_others_of_his_vehicle_are_called_off_and_he_is_not() {
    let mut street = Street::new();
    street.put_her(down(40.0));
    // The first number of the list is the event's own.
    let itself = EventNow::standing(&officer(), here());
    street.others.stand(itself);
    let brother = street
        .others
        .stand(EventNow::standing(&officer(), down(300.0)));
    let mut event = made(&mut street, &officer());
    gets_out(&mut street, &mut event, &[brother]);
    street.step(&mut event, 0.1);
    assert!(street.to_others.is_empty());
    street.step(&mut event, 0.5);
    assert!(stops_her(&event));
    assert!(
        matches!(street.to_others[..], [(who, EventWord::Retire)] if who == brother),
        "{:?}",
        street.to_others
    );
}

/// Walks him back by `px` in one go.
fn walks_back(
    street: &mut Street,
    officer: &mut Officer,
    core: &mut ports::FakeCore,
    px: f64,
) -> bool {
    street.around(|around| officer.walk_back(core, around, px))
}

#[test]
fn he_goes_back_by_the_way_he_came_and_is_gone_at_the_door() {
    let mut street = Street::new();
    street.put_her(here() + Vec2::new(400.0, 0.0));
    let mut event = made(&mut street, &officer());
    gets_out(&mut street, &mut event, &[]);
    street.step(&mut event, 0.5);
    street.put_her(event.now().place + Vec2::new(0.0, 400.0));
    street.step(&mut event, 0.5);
    let saved = event.save();
    let state = saved.state_of("EventOfficer").expect("his trail");
    let mut core = ports::FakeCore::of(&officer(), event.now().place);
    let mut man = Officer::default();
    street.around(|around| man.restore(state, &mut core, &mut around.on));
    assert!(man.says(AbilityAsk::WalksBack));
    let far = man.trail.windows(2).map(|leg| leg[0].distance_to(leg[1]));
    assert!(far.clone().all(|leg| (10.0..12.0).contains(&leg)));
    // The corner, not the straight line: fifty across, fifty down.
    assert!(walks_back(&mut street, &mut man, &mut core, 50.0));
    let corner = here() + Vec2::new(50.0, 0.0);
    assert!(core.place.distance_to(corner) < 3.0, "{:?}", core.place);
    assert!((core.travelled - 50.0).abs() < 0.1);
    assert!(walks_back(&mut street, &mut man, &mut core, 40.0));
    assert_eq!(core.heading, Vec2::LEFT);
    assert!(!walks_back(&mut street, &mut man, &mut core, 40.0));
    assert_eq!((core.place, core.phase), (here(), EventPhase::Gone));
}

#[test]
fn his_door_is_opened_for_him_as_he_comes_to_it_and_not_before() {
    let mut street = Street::new();
    let mut core = ports::FakeCore::of(&officer(), down(100.0));
    let door = core.id;
    let mut man = Officer {
        trail: (0..10).map(|at| down(10.0 * f64::from(at))).collect(),
        vehicle: Some(door),
        ..Officer::default()
    };
    let mut opened = Vec::new();
    while core.phase != EventPhase::Gone {
        assert!(core.travelled < 150.0, "{:?}", core.place);
        street.to_others.clear();
        walks_back(&mut street, &mut man, &mut core, 5.0);
        let told = &street.to_others[..];
        opened.push(matches!(told, [(to, EventWord::OpenTheDoor)] if *to == door));
    }
    let first = opened.iter().position(|is| *is).expect("it was opened");
    assert!(first > opened.len() / 2, "{first} of {}", opened.len());
    assert!(opened[first..].iter().all(|is| *is), "until he is in");
}

#[test]
fn where_nothing_goes_round_what_shut_his_way_he_has_no_way_back_and_is_not_gone() {
    let mut street = Street::new();
    let mut core = ports::FakeCore::of(&officer(), down(100.0));
    let mut man = Officer {
        trail: vec![here(), down(10.0)],
        ..Officer::default()
    };
    wall_across(&mut street, 26..27);
    // The first walk ends at the wall. A walk may count as stopped only where nothing of it was taken, so he is given
    // a second one.
    walks_back(&mut street, &mut man, &mut core, 200.0);
    assert!(!walks_back(&mut street, &mut man, &mut core, 200.0));
    assert_ne!(core.phase, EventPhase::Gone);
    assert!(!man.says(AbilityAsk::WalksBack));
    assert!(core.place.y() >= 27.0 * 32.0);
}

#[test]
fn a_stop_goes_on_where_it_was_after_he_was_out_of_the_world() {
    let mut street = Street::new();
    street.put_her(down(15.0));
    let mut event = made(&mut street, &officer());
    street.step(&mut event, 0.5);
    let mut again = brought_back(&mut street, &event, &asked(&officer()));
    assert_eq!(again.save(), event.save());
    street.step(&mut again, 0.4);
    assert!(again.now().is.stopping_her);
    assert!(again.now().phase < EventPhase::Leaving);
    street.step(&mut again, 0.2);
    assert_eq!(again.now().phase, EventPhase::Leaving);
}

#[test]
fn a_man_within_his_reach_does_not_stop_her_until_his_hand_has_been_up() {
    let row = row_of(|d| {
        d.warning = WarningSpec::lasting(1.0);
        d.pursuit = Some(
            PursuitSpec::at(100.0)
                .starting_by(Start::SetsOffBesideHer)
                .standing()
                .stopping_her_for(20.0),
        );
        d.field = FieldSpec::of(10.0, 15.0, 150.0);
        d.departs_at = 60.0;
    });
    let mut street = Street::new();
    street.put_her(down(14.0));
    let mut event = made(&mut street, &row);
    street.step(&mut event, 0.9);
    assert!(!stops_her(&event) && event.now().is.telegraphing);
    street.step(&mut event, 0.2);
    assert!(stops_her(&event));
}

#[test]
fn he_turns_to_her_as_he_stops_her() {
    let mut street = Street::new();
    let row = officer();
    street.put_her(here() + Vec2::new(14.0, 0.0));
    let mut core = ports::FakeCore::of(&row, here());
    core.heading = Vec2::UP;
    let mut man = Officer::default();
    street.around(|around| man.step(&mut core, around, STEP));
    assert!(man.stopped_her_at.is_some());
    assert_eq!(core.heading, Vec2::RIGHT);
}

/// What shut his way is walked round by two places; nothing is walked here.
struct Round;

impl ports::WayFinder for Round {
    fn path(&self, _world: &dyn WorldMap, asked: &PathAsk) -> Vec<Vec2> {
        vec![down(1.0), down(2.0), asked.to]
    }
    fn walk(
        &self,
        _world: &dyn WorldMap,
        from: Vec2,
        points: &[Vec2],
        _distance: f64,
        _mover: facts::Mover,
    ) -> ports::Walked {
        ports::Walked {
            at: from,
            left: points.to_vec(),
            heading: Vec2::ZERO,
            travelled: 0.0,
            stopped: true,
            toward: Vec2::ZERO,
            unwalked: 0.0,
        }
    }
    fn passable_at(&self, _: &dyn WorldMap, _: Vec2, _: facts::Mover) -> bool {
        unimplemented!("a man on his way back asks for the walk and the way alone")
    }
    fn step(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: facts::Mover) -> Vec2 {
        unimplemented!()
    }
    fn move_to(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: facts::Mover) -> Vec2 {
        unimplemented!()
    }
    fn clear_line(
        &self,
        _: &dyn WorldMap,
        _: Vec2,
        _: Vec2,
        _: facts::Mover,
        _: &[base::Cell],
    ) -> bool {
        unimplemented!()
    }
    fn is_open_way(&self, _: &dyn WorldMap, _: Vec2, _: Vec2, _: facts::Mover) -> bool {
        unimplemented!()
    }
    fn reaches(
        &self,
        _: &dyn WorldMap,
        _: Vec2,
        _: Vec2,
        _: facts::Mover,
        _: f64,
        _: &[base::Cell],
    ) -> bool {
        unimplemented!()
    }
    fn way_out(
        &self,
        _: &dyn WorldMap,
        _: Vec2,
        _: Vec2,
        _: f64,
        _: facts::Mover,
        _: CellRect,
    ) -> Vec<Vec2> {
        unimplemented!()
    }
    fn trim(&self, _: &dyn WorldMap, _: &[Vec2], _: facts::Mover) -> Vec<Vec2> {
        unimplemented!()
    }
}

#[test]
fn the_places_of_a_way_round_come_before_the_trail_it_leads_back_to() {
    let mut street = Street::new();
    let mut core = ports::FakeCore::of(&officer(), down(100.0));
    let mut man = Officer {
        trail: vec![here(), down(10.0)],
        ..Officer::default()
    };
    street.around(|around| {
        around.ways = &Round;
        assert!(man.walk_back(&mut core, around, 10.0));
    });
    // Back to front, as a trail is walked from its end: the door, the place he wanted, and the way to it.
    assert_eq!(man.trail, [here(), down(10.0), down(2.0), down(1.0)]);
}
