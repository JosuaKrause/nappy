use super::{Carried, DOG_ASIDE, dog_barks, dog_place};
use crate::{EventNow, EventPhase, EventSeen, FigurePose};
use base::{CitySizes, Color, StreetLattice, Vec2};
use rows::EventCatalogue;
use std::rc::Rc;

fn seen(id: &str) -> EventSeen {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id(id).expect("a row");
    EventSeen::of(&EventNow::standing(&row, Vec2::new(100.0, 100.0)))
}

/// `seen` a step of `clock` seconds on, `travelled` px along.
fn step(carried: &mut Carried, seen: &mut EventSeen, clock: f64, travelled: f64) {
    seen.covered_last_step = travelled - seen.travelled;
    (seen.clock, seen.travelled) = (clock, travelled);
    carried.go_on(seen, false);
}

#[test]
fn the_walked_dog_starts_in_its_place_half_a_step_off_and_comes_round_twice_as_fast_as_he_walks() {
    let (mut carried, mut seen) = (Carried::default(), seen("dog_walker"));
    step(&mut carried, &mut seen, 0.0, 0.0);
    assert_eq!((carried.dog_at, carried.dog_way), (dog_place(0), 0));
    assert_eq!(dog_place(0), Vec2::new(27.0, DOG_ASIDE[0]));
    assert_eq!((carried.ground, carried.dog_ground), (0.0, 2.5));
    seen.way = 2;
    seen.facing = Vec2::DOWN;
    step(&mut carried, &mut seen, 0.1, 1.0);
    assert!((carried.dog_at.distance_to(dog_place(0)) - 2.0).abs() < 0.001);
    assert!(carried.dog_ground > 3.5, "its own legs cover what it moves");
    let still = carried.clone();
    step(&mut carried, &mut seen, 0.2, 1.0);
    assert_eq!(carried.dog_at, still.dog_at, "it stands while he stands");
}

#[test]
fn a_walk_that_begins_as_the_noise_comes_up_is_a_rant_for_two_walks() {
    let (mut carried, mut seen) = (Carried::default(), seen("homeless_yeller"));
    let beat = |seen: &EventSeen| seen.row.field().into_a_beat(seen.age);
    seen.age = (0..400)
        .map(|at| f64::from(at) * 0.01)
        .find(|&age| (0.2..0.5).contains(&seen.row.field().into_a_beat(age)))
        .expect("the noise comes up");
    assert!(beat(&seen) >= 0.2);
    step(&mut carried, &mut seen, 0.0, 0.0);
    assert!(carried.is_ranting);
    seen.age = 0.0;
    step(&mut carried, &mut seen, 0.1, 45.0);
    assert!(carried.is_ranting, "the second walk of the rant");
    assert_eq!(carried.rant_ground, 45.0);
    step(&mut carried, &mut seen, 0.2, 61.0);
    assert!(!carried.is_ranting);
    assert_eq!(carried.rant_ground, 61.0);
}

#[test]
fn the_charging_dog_sits_rises_stands_barking_and_runs() {
    let (mut carried, mut seen) = (Carried::default(), seen("charging_dog"));
    seen.is_waiting = true;
    step(&mut carried, &mut seen, 1.0, 0.0);
    assert_eq!(carried.charge_pose, Some(FigurePose::Sitting));
    seen.is_waiting = false;
    seen.is_standing_for_its_notice = true;
    seen.way = 4;
    step(&mut carried, &mut seen, 1.125, 0.0);
    assert_eq!(carried.charge_pose, Some(FigurePose::Rising));
    assert_eq!(carried.charge_into, 0.125);
    assert_eq!(carried.charge_way, 6, "halfway round from east to west");
    step(&mut carried, &mut seen, 1.3, 0.0);
    assert_eq!(carried.charge_pose, Some(FigurePose::AlertBarking));
    step(&mut carried, &mut seen, 1.45, 0.0);
    assert_eq!(carried.charge_pose, Some(FigurePose::Alert));
    seen.is_standing_for_its_notice = false;
    step(&mut carried, &mut seen, 1.55, 30.0);
    assert_eq!(carried.charge_pose, Some(FigurePose::Running));
    step(&mut carried, &mut seen, 1.58, 30.0);
    assert_eq!(
        carried.charge_pose,
        Some(FigurePose::Running),
        "it holds 0.05 s"
    );
    step(&mut carried, &mut seen, 1.7, 30.0);
    assert_ne!(carried.charge_pose, Some(FigurePose::Running));
    seen.phase = EventPhase::Leaving;
    step(&mut carried, &mut seen, 1.8, 60.0);
    assert_eq!(carried.charge_pose, Some(FigurePose::Jogging));
}

#[test]
fn whoever_is_held_comes_from_where_they_stood_to_the_mans_side_as_he_goes() {
    let (mut carried, mut seen) = (Carried::default(), seen("abduction"));
    seen.holds = Some((Vec2::new(20.0, 4.0), Color::WHITE));
    step(&mut carried, &mut seen, 0.0, 0.0);
    assert_eq!(carried.held_at, Vec2::new(20.0, 4.0));
    step(&mut carried, &mut seen, 0.1, 0.0);
    assert_eq!(carried.held_at, Vec2::new(20.0, 4.0), "he has not moved");
    seen.place += Vec2::new(10.0, 0.0);
    step(&mut carried, &mut seen, 0.2, 10.0);
    let gone = Vec2::new(20.0, 4.0).distance_to(carried.held_at);
    assert!(
        (2.0..=4.0).contains(&gone),
        "0.3 px for each of his: {gone}"
    );
    seen.holds = None;
    step(&mut carried, &mut seen, 0.3, 10.0);
    assert_eq!(carried.held_at, Vec2::ZERO);
}

#[test]
fn each_bird_keeps_its_way_until_it_has_turned_well_past_it_and_the_stride_wraps() {
    let (mut carried, mut seen) = (Carried::default(), seen("pigeon_flock"));
    seen.flock = vec![crate::BirdSeen {
        heading: Vec2::DOWN,
        ..crate::BirdSeen::default()
    }];
    step(&mut carried, &mut seen, 0.0, 0.0);
    assert_eq!(carried.bird_ways, [2]);
    // A little over half a way on is not enough.
    seen.flock[0].heading = Vec2::new(-0.45, 1.0).normalized();
    step(&mut carried, &mut seen, 0.1, 100.0);
    assert_eq!(carried.bird_ways, [2]);
    assert!((carried.gait_phase - (9.0 - std::f64::consts::TAU)).abs() < 1e-9);
}

#[test]
fn a_dog_barks_at_the_top_of_its_swell() {
    assert!(!dog_barks(0.88) && dog_barks(0.89) && dog_barks(0.97) && !dog_barks(0.978));
}
