use super::{Carried, DOG_ASIDE, dog_barks, dog_place};
use crate::{EventNow, EventPhase, EventSeen, FigurePose};
use base::{CitySizes, Color, StreetLattice, Vec2, eight_direction, tuning};
use rows::{DaySpec, EventCatalogue, event_pictures};
use std::rc::Rc;

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

fn seen(id: &str) -> EventSeen {
    let row = catalogue().by_id(id).expect("a row");
    EventSeen::of(&EventNow::standing(&row, Vec2::new(100.0, 100.0)))
}

/// The man the unmarked van lets out to take a passer-by.
fn the_taker() -> EventSeen {
    let rows = catalogue();
    let van = rows.by_id("abduction").expect("a row");
    let man = rows.man_out_of(&van, &DaySpec::for_day(10, tuning::DAY_LENGTH_SECONDS));
    EventSeen::of(&EventNow::standing(&man, Vec2::new(100.0, 100.0)))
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
    let (mut carried, mut seen) = (Carried::default(), the_taker());
    seen.holds = Some((seen.place + Vec2::new(20.0, 4.0), Color::WHITE));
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
fn whoever_is_held_stands_beside_the_man_whichever_way_he_goes_and_never_jumps() {
    for way in 0..8_u8 {
        let (mut carried, mut seen) = (Carried::default(), the_taker());
        // Far from the city's corner, so that a place in the city and a place from him are told apart.
        seen.place = Vec2::new(3000.0, 2000.0);
        seen.way = way;
        let stood = seen.place + Vec2::new(18.0, -9.0);
        seen.holds = Some((stood, Color::WHITE));
        step(&mut carried, &mut seen, 0.0, 0.0);
        let mut drawn = seen.place + carried.held_at;
        assert_eq!(drawn, stood, "way {way}: they stay as he takes hold");
        let walk = eight_direction::way(i64::from(way)) * 2.0;
        for k in 1..=80 {
            seen.place += walk;
            let (clock, gone) = (0.1 * f64::from(k), 2.0 * f64::from(k));
            step(&mut carried, &mut seen, clock, gone);
            let now = seen.place + carried.held_at;
            // His 2 px, the 0.6 they come to their place by, and the rounding to whole px.
            assert!(
                now.distance_to(drawn) <= 3.5,
                "way {way}: a jump from {drawn:?} to {now:?}"
            );
            drawn = now;
        }
        let view = event_pictures::EIGHT_VIEW_BY_SECTOR[usize::from(way)];
        let mirrored = eight_direction::is_mirrored(i64::from(way));
        let beside = event_pictures::held_feet(view, mirrored).round();
        assert_eq!(carried.held_at, beside, "way {way}");
    }
}

#[test]
fn whoever_is_handed_to_a_man_who_has_walked_on_is_drawn_within_his_reach() {
    let (mut carried, mut seen) = (Carried::default(), the_taker());
    let reach = seen.row.pursuit().and_then(|chase| chase.take());
    let reach = reach.expect("he takes a passer-by").contact();
    // A man put back with whom he holds, who has walked on from where they stood.
    seen.holds = Some((seen.place - Vec2::new(200.0, 0.0), Color::WHITE));
    step(&mut carried, &mut seen, 0.0, 0.0);
    assert_eq!(carried.held_at, Vec2::new(-reach, 0.0));
}

#[test]
fn a_walked_dog_keeps_where_it_was_the_step_before_and_the_ground_of_the_last_step() {
    let (mut carried, mut seen) = (Carried::default(), seen("dog_walker"));
    step(&mut carried, &mut seen, 0.0, 0.0);
    assert_eq!(
        (carried.dog_at_before, carried.dog_covered_last_step),
        (carried.dog_at, 0.0)
    );
    // Round a corner, and asked again in the step, which takes it no further.
    let was = carried.dog_at;
    seen.way = 2;
    seen.facing = Vec2::DOWN;
    step(&mut carried, &mut seen, 0.1, 4.0);
    assert_eq!(carried.dog_at_before, was);
    assert!(carried.dog_at != was && carried.dog_covered_last_step > 4.0);
    let kept = carried.clone();
    step(&mut carried, &mut seen, 0.1, 4.0);
    assert_eq!(carried, kept);
    // Asked before the step's ground is covered and again once it is, as an event may.
    let (was, ground) = (carried.dog_at, carried.dog_ground);
    step(&mut carried, &mut seen, 0.2, 4.0);
    step(&mut carried, &mut seen, 0.2, 5.0);
    assert_eq!(carried.dog_at_before, was);
    let covered = carried.dog_covered_last_step;
    assert!((carried.dog_ground - ground - covered).abs() < 1e-9 && covered > 1.0);
    // He stands: so does the dog, where it is.
    step(&mut carried, &mut seen, 0.3, 5.0);
    assert_eq!(
        (carried.dog_at_before, carried.dog_covered_last_step),
        (carried.dog_at, 0.0)
    );
}

#[test]
fn whoever_is_held_eases_by_the_ground_of_each_step_once_however_often_it_is_asked() {
    let (mut carried, mut seen) = (Carried::default(), the_taker());
    seen.holds = Some((seen.place + Vec2::new(22.0, 0.0), Color::WHITE));
    step(&mut carried, &mut seen, 0.0, 0.0);
    let mut held = vec![carried.held_at];
    for k in 1..=3 {
        seen.place += Vec2::new(10.0, 0.0);
        step(
            &mut carried,
            &mut seen,
            0.1 * f64::from(k),
            10.0 * f64::from(k),
        );
        let kept = carried.clone();
        step(
            &mut carried,
            &mut seen,
            0.1 * f64::from(k),
            10.0 * f64::from(k),
        );
        assert_eq!(carried, kept, "asked again");
        held.push(carried.held_at);
    }
    // 0.3 px for each of his 10, in whole px.
    for pair in held.windows(2) {
        let went = pair[0].distance_to(pair[1]);
        assert!((2.0..=4.0).contains(&went), "{held:?}");
    }
}

#[test]
fn each_bird_keeps_its_way_until_it_has_turned_well_past_it() {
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
}

#[test]
fn a_dog_barks_at_the_top_of_its_swell() {
    assert!(!dog_barks(0.88) && dog_barks(0.89) && dog_barks(0.97) && !dog_barks(0.978));
}

/// The ticks of a shouter walking at `pace` from `sets_out_at` into its life: the share of the beat and what is carried.
fn walked(pace: f64, seconds: f64, sets_out_at: f64) -> Vec<(f64, f64, Carried)> {
    let (mut carried, mut seen) = (Carried::default(), seen("homeless_yeller"));
    let ticks = (seconds * 60.0) as i64;
    let tick = |at: i64| {
        let time = at as f64 / 60.0;
        seen.age = sets_out_at + time;
        step(&mut carried, &mut seen, time, time * pace);
        (
            seen.row.field().into_a_beat(seen.age),
            seen.travelled,
            carried.clone(),
        )
    };
    (0..ticks).map(tick).collect()
}

#[test]
fn at_his_own_pace_the_top_of_every_beat_finds_him_ranting_whenever_he_set_out() {
    let row = seen("homeless_yeller").row;
    let pace = row.route().speed();
    for sets_out_at in [0.0, 0.3, 0.7, 1.4, 2.6, 4.1] {
        let told = walked(pace, 6.0 * row.pulses_every(), sets_out_at);
        let tops: Vec<bool> = told
            .iter()
            .filter(|(beat, ..)| (beat - 0.5).abs() < 0.002)
            .map(|(.., carried)| carried.is_ranting)
            .collect();
        assert!(
            !tops.is_empty() && tops.iter().all(|rants| *rants),
            "{sets_out_at}: {tops:?}"
        );
    }
}

#[test]
fn a_rant_is_whole_and_begins_and_ends_where_a_walk_ends() {
    let walk = crate::ModelledFigure::SHUFFLE_CYCLE;
    let rant = f64::from(crate::ModelledFigure::RANT_WALKS) * walk;
    for pace in [20.0, 30.0, 60.0] {
        let told = walked(pace, 40.0, 0.0);
        let a_step = pace / 60.0 + 0.001;
        let mut rants = 0;
        for pair in told.windows(2) {
            let ((_, _, was), (_, covered, is)) = (&pair[0], &pair[1]);
            assert!(
                !is.is_ranting || (0.0..rant).contains(&is.rant_ground),
                "{pace}"
            );
            if was.is_ranting == is.is_ranting {
                continue;
            }
            assert!(covered % walk <= a_step, "{pace}: at {covered}");
            if is.is_ranting {
                rants += 1;
                assert!(is.rant_ground <= a_step, "{pace}");
            } else {
                assert!(was.rant_ground >= rant - a_step, "{pace}: cut short");
            }
        }
        assert!(rants > 2, "{pace}: {rants}");
    }
}

#[test]
fn a_dog_sent_at_her_runs_from_its_first_step_and_one_that_has_given_up_never_barks() {
    let (mut carried, mut seen) = (Carried::default(), seen("charging_dog"));
    step(&mut carried, &mut seen, 0.0, 0.0);
    assert_eq!(carried.charge_pose, Some(FigurePose::Running));
    seen.phase = EventPhase::Leaving;
    for at in 1..200 {
        seen.covered_last_step = 0.0;
        seen.clock = f64::from(at) * 0.02;
        carried.go_on(&seen, true);
        if seen.clock > 0.05 {
            assert_eq!(
                carried.charge_pose,
                Some(FigurePose::Alert),
                "{}",
                seen.clock
            );
        }
    }
}

#[test]
fn the_walked_dog_belongs_ahead_of_its_walker_whichever_way_he_goes() {
    for way in 0..8 {
        let ahead = base::eight_direction::way(i64::from(way));
        assert!(
            dog_place(way).dot(ahead) > 14.0,
            "{way}: {:?}",
            dog_place(way)
        );
    }
}

/// The words of the steps at a van over `seconds` of its own clock, asked every tenth, each with when it began.
fn at_the_van(carried: &mut Carried, seen: &mut EventSeen, seconds: f64) -> Vec<(String, f64)> {
    let mut steps = Vec::new();
    let mut begun = 0;
    let tenths = (seconds * 10.0) as i64;
    for tenth in 0..tenths {
        seen.clock = tenth as f64 * 0.1;
        carried.go_on(seen, false);
        let crew = carried.crew.as_ref().expect("somebody at a van");
        if crew.begun() != begun {
            begun = crew.begun();
            steps.push((crew.step().to_owned(), seen.clock));
        }
    }
    steps
}

fn words_at_the_van(id: &str, variant: u32) -> Vec<String> {
    let (mut carried, mut seen) = (Carried::default(), seen(id));
    seen.variant = variant;
    let steps = at_the_van(&mut carried, &mut seen, 90.0);
    steps.into_iter().map(|(word, _)| word).collect()
}

#[test]
fn the_ice_cream_van_has_its_seller_and_a_repair_van_the_crew_of_the_vehicle_that_stands_there() {
    let has = |words: &[String], word: &str| words.iter().any(|its| its == word);
    let sells = words_at_the_van("ice_cream_van", 0);
    assert!(has(&sells, "holds_out") && !has(&sells, "top") && !has(&sells, ""));
    // The first of the repair vans is the sewer's: its man climbs out and is gone below.
    let sewer = words_at_the_van("repair_van", 0);
    assert!(has(&sewer, "top") && has(&sewer, ""), "{sewer:?}");
    for (variant, name) in [(1, "repair_van_cable"), (2, "repair_van_power")] {
        let round = rows::VehicleKit::of(name).expect("a kit").worker_round();
        let words = words_at_the_van("repair_van", variant);
        let its_own = |word: &String| round.iter().any(|beat| beat.step() == word);
        assert!(!round.is_empty() && words.iter().all(its_own), "{words:?}");
    }
}

#[test]
fn each_van_is_at_its_own_moment_of_its_round_by_its_own_clock() {
    let steps = |offset: f64| {
        let (mut carried, mut seen) = (Carried::default(), seen("ice_cream_van"));
        carried.idle_offset = offset;
        at_the_van(&mut carried, &mut seen, 20.0)
    };
    assert_eq!(steps(0.2), steps(0.2));
    assert_ne!(steps(0.2), steps(0.7));
    // The age of the event is not the van's clock: a van that came back grown old stands where it was.
    let (mut carried, mut seen) = (Carried::default(), seen("ice_cream_van"));
    let begun = |carried: &Carried| carried.crew.as_ref().expect("a seller").begun();
    for age in [500.0, 900.0] {
        seen.age = age;
        carried.go_on(&seen, false);
        assert_eq!(begun(&carried), 1, "at {age}");
    }
    seen.clock = 30.0;
    carried.go_on(&seen, false);
    assert!(begun(&carried) > 1);
}
