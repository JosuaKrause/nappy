use super::*;
use crate::Event;
use crate::that_chase::testing::*;
use ports::{EventPhase, EventWord, LiveEvent};
use rows::{EventDef, FieldSpec, FlockSpec, NoticeSpec, WarningSpec};
use std::rc::Rc;

const SPREAD: f64 = 60.0;

/// Eleven that wait for her within 100 px, warn for a second and are up for three.
fn flock(on_the_ground: bool) -> Rc<EventDef> {
    row_of(|d| {
        let birds = FlockSpec::of(11, SPREAD);
        d.flock = if on_the_ground {
            birds.on_the_ground()
        } else {
            birds
        };
        d.notice = Some(NoticeSpec::at(100.0));
        d.warning = WarningSpec::lasting(1.0);
        d.field = FieldSpec::of(20.0, 20.0, 150.0);
        d.duration = 3.0;
        d.departs_at = 60.0;
    })
}
fn birds(event: &Event) -> Vec<BirdSeen> {
    event.seen().flock.clone()
}
fn farthest(event: &Event) -> f64 {
    let far = event.seen().flock.iter().map(|bird| bird.place.length());
    far.fold(0.0, f64::max)
}

#[test]
fn a_flock_is_scattered_round_its_place_and_the_same_one_each_time() {
    let mut street = Street::new();
    street.put_her(down(500.0));
    let event = made(&mut street, &flock(false));
    let first = birds(&event);
    assert_eq!(first.len(), 11);
    assert!(farthest(&event) <= SPREAD + 1e-3);
    assert_eq!(birds(&made(&mut street, &flock(false))), first);
    let mut elsewhere = asked(&flock(false));
    elsewhere.at += Vec2::new(1.0, 0.0);
    let other = street.make_with(&elsewhere, &Chasers);
    assert_ne!(birds(&other), first, "another place, another flock");
    // Round the middle: each third of the circle has some of them.
    for third in 0..3 {
        let from = TAU * f64::from(third) / 3.0;
        let is_there =
            |bird: &&BirdSeen| base::floats::fposmod(bird.place.angle() - from, TAU) < TAU / 3.0;
        assert!(first.iter().filter(is_there).count() >= 2);
    }
    let turns = |bird: &Bird| bird.turn > 0.0;
    let mut one = Flock::default();
    one.is_set_down(&ports::FakeCore::of(&flock(false), here()));
    assert_eq!(one.birds.iter().filter(|bird| turns(bird)).count(), 6);
    assert!(
        one.birds
            .iter()
            .all(|bird| (20.0..=54.0).contains(&bird.ceiling))
    );
}

#[test]
fn birds_peck_on_the_ground_until_the_warning_is_over_and_then_wheel_inside_the_spread() {
    let mut street = Street::new();
    street.put_her(down(500.0));
    let mut event = made(&mut street, &flock(false));
    let before = birds(&event);
    for (her, seconds) in [(500.0, 2.0), (90.0, 0.9)] {
        street.put_her(down(her));
        street.step(&mut event, seconds);
        assert!(event.seen().flock.iter().all(|bird| bird.lift == 0.0));
    }
    assert!(event.now().is.telegraphing);
    for (old, new) in before.iter().zip(birds(&event)) {
        let went = old.place.distance_to(new.place);
        assert!(went > 1.0 && went < GROUND_SPEED * 3.0, "{went}");
        assert!((new.velocity.length() - GROUND_SPEED).abs() < 1e-3);
    }
    let mut most: f64 = 0.0;
    let mut lifts = Vec::new();
    for _ in 0..170 {
        street.step(&mut event, STEP);
        most = most.max(farthest(&event));
        lifts.push(event.seen().flock[0].lift);
    }
    assert!(most <= SPREAD + 1e-3, "{most}");
    assert!(lifts.windows(2).all(|two| two[1] >= two[0]) && lifts[169] >= 20.0);
    let speeds = event.seen().flock.iter().map(|bird| bird.velocity.length());
    assert!(
        speeds
            .clone()
            .all(|speed| (speed - FLIGHT_SPEED).abs() < 1e-2)
    );
}

#[test]
fn a_flock_that_is_over_flies_off_all_one_way_and_faster() {
    let mut street = Street::new();
    street.put_her(down(90.0));
    let mut event = made(&mut street, &flock(false));
    street.step(&mut event, 2.5);
    let lifts: Vec<f64> = birds(&event).iter().map(|bird| bird.lift).collect();
    street.tell(&mut event, &EventWord::Retire);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    street.step(&mut event, 1.0);
    for (bird, lift) in birds(&event).iter().zip(lifts) {
        assert!(bird.heading.dot(event.now().facing) > 0.999);
        assert!((bird.velocity.length() - FLIGHT_SPEED * DEPARTURE_GAIN).abs() < 0.1);
        assert!(bird.lift > lift + 30.0);
    }
    assert!(farthest(&event) > 2.0 * SPREAD, "out of the wheel at last");
}

#[test]
fn a_bird_flying_straight_out_is_turned_round_and_not_blended() {
    let mut heading = Vec2::RIGHT;
    for _ in 0..30 {
        let next = steer(heading, Vec2::LEFT, 0.12);
        assert!((heading.angle_to(next).abs() - 0.12).abs() < 1e-3 || next.x() < -0.98);
        heading = next;
    }
    assert!(heading.x() < -0.999);
}

#[test]
fn squirrels_never_leave_the_ground_stand_for_a_moment_and_run_off_in_a_file() {
    let mut street = Street::new();
    street.put_her(down(90.0));
    let mut event = made(&mut street, &flock(true));
    street.step(&mut event, 0.5);
    assert!(event.seen().flock[0].velocity.length() > 6.9, "foraging");
    street.step(&mut event, 1.0);
    let stands = birds(&event);
    assert!(stands.iter().all(|one| one.velocity == Vec2::ZERO));
    street.step(&mut event, 0.5);
    assert_eq!(birds(&event), stands);
    street.tell(&mut event, &EventWord::Retire);
    street.step(&mut event, 1.5);
    let file = birds(&event);
    assert!(farthest(&event) <= SPREAD + 1e-3 && file.iter().all(|one| one.lift == 0.0));
    let heading = event.now().facing;
    let back = |one: &BirdSeen| -one.place.dot(heading);
    assert!((back(&file[1]) - back(&file[0]) - FILE_GAP * GROUND_SQUASH).abs() < 0.1);
    assert!(back(&file[2]) > back(&file[1]) && back(&file[0]) > 0.0);
    assert!(
        file[0].place.x() * file[1].place.x() < 0.0,
        "to either side"
    );
    assert!(file.iter().all(|one| one.heading == heading));
}

#[test]
fn each_bird_is_heard_as_far_as_the_event_less_its_spread() {
    let mut street = Street::new();
    street.put_her(down(500.0));
    let event = made(&mut street, &flock(false));
    let far = farthest(&event) + 90.0;
    assert!(event.field_reaches(here() + birds(&event)[0].place + Vec2::new(0.0, 1.0)));
    let ways = (0..16).map(|way| Vec2::from_angle(TAU * f64::from(way) / 16.0));
    assert!(
        ways.clone()
            .all(|way| !event.field_reaches(here() + way * (far + 30.0)))
    );
    let mut one = Flock::default();
    one.is_set_down(&ports::FakeCore::of(&flock(false), here()));
    assert_eq!(one.bird_reach(), Some(150.0 - SPREAD));
}

#[test]
fn a_flock_goes_on_as_it_was_after_it_was_out_of_the_world() {
    for on_the_ground in [false, true] {
        let mut street = Street::new();
        street.put_her(down(90.0));
        let row = flock(on_the_ground);
        let mut event = made(&mut street, &row);
        street.step(&mut event, 1.7);
        let mut again = brought_back(&mut street, &event, &asked(&row));
        assert_eq!(birds(&again), birds(&event));
        street.step(&mut event, 0.5);
        street.step(&mut again, 0.5);
        assert_eq!(birds(&again), birds(&event), "each number of it was kept");
    }
}

/// One bird `out` of the spread from the middle, flying straight on and outward at its flight's speed, after a step up.
fn one_bird_after_a_step(out: f64) -> Bird {
    let bird = Bird {
        at: Vec2::new(SPREAD * out, 0.0),
        heading: Vec2::RIGHT,
        speed: FLIGHT_SPEED,
        beat: 7.0,
        phase: 1.0,
        ..Bird::default()
    };
    let mut up = Flock {
        birds: vec![bird],
        ..Flock::default()
    };
    let mut core = ports::FakeCore::of(&flock(false), here());
    core.phase = EventPhase::Running;
    up.fly(&core, STEP);
    up.birds[0]
}

#[test]
fn a_bird_begins_to_turn_back_half_way_out() {
    assert_eq!(one_bird_after_a_step(0.45).heading, Vec2::RIGHT);
    let back = one_bird_after_a_step(0.55);
    assert!((Vec2::RIGHT.angle_to(back.heading).abs() - TURN_IN * STEP).abs() < 1e-3);
}

#[test]
fn its_wings_beat_as_often_a_second_as_its_own_beat() {
    let bird = one_bird_after_a_step(0.0);
    assert!((bird.phase - (1.0 + 7.0 * TAU * STEP)).abs() < 1e-9);
}

#[test]
fn the_ground_is_seen_at_a_slant_so_a_bird_goes_less_far_down_the_screen_than_across() {
    let went = |heading| {
        let mut bird = Bird {
            heading,
            speed: 100.0,
            ..Bird::default()
        };
        bird.go(0.5);
        bird.at.length()
    };
    assert!((went(Vec2::RIGHT) - 50.0).abs() < 1e-3);
    assert!((went(Vec2::DOWN) - 50.0 * GROUND_SQUASH).abs() < 1e-3 && GROUND_SQUASH < 1.0);
}

#[test]
fn where_a_bird_stands_round_the_middle_and_how_far_out_are_rolled_apart() {
    let mut one = Flock::default();
    one.is_set_down(&ports::FakeCore::of(&flock(false), here()));
    let apart = one.birds.iter().enumerate().any(|(index, bird)| {
        let at = Vec2::new(bird.at.x(), bird.at.y() / GROUND_SQUASH);
        let slot = TAU * index as f64 / 11.0;
        let along = base::floats::fposmod(at.angle() - slot, TAU) * 11.0 / TAU / 0.35;
        let out = (at.length() / SPREAD - 0.3) / 0.7;
        (along - out).abs() > 0.05
    });
    assert!(apart);
}

#[test]
fn what_is_shown_of_each_bird_is_its_own() {
    let mut street = Street::new();
    street.put_her(down(90.0));
    let mut one = Flock::default();
    let core = ports::FakeCore::of(&flock(false), here());
    one.is_set_down(&core);
    for (index, bird) in one.birds.iter_mut().enumerate() {
        bird.lift = index as f64;
    }
    let event = made(&mut street, &flock(false));
    let mut now = event.now().clone();
    let mut seen = event.seen().clone();
    one.shows(&mut now, &mut seen);
    assert_eq!(seen.flock.len(), one.birds.len());
    for (bird, shown) in one.birds.iter().zip(&seen.flock) {
        let own = BirdSeen {
            place: bird.at,
            lift: bird.lift,
            heading: bird.heading,
            velocity: bird.heading * bird.speed,
            wingbeat: bird.phase,
        };
        assert_eq!(*shown, own);
    }
}

#[test]
fn squirrels_stay_down_and_inside_their_spread_as_they_wait_and_warn() {
    let mut street = Street::new();
    street.put_her(down(500.0));
    let mut event = made(&mut street, &flock(true));
    let built = birds(&event);
    for (her, seconds) in [(500.0, 4.0), (90.0, 0.9)] {
        street.put_her(down(her));
        for _ in 0..(seconds / STEP) as u32 {
            street.step(&mut event, STEP);
            assert!(event.seen().flock.iter().all(|one| one.lift == 0.0));
            assert!(farthest(&event) <= SPREAD + 1e-3);
        }
    }
    assert_ne!(birds(&event), built, "they shuffle about");
}

/// The middle turns as a way out goes round a corner.
#[test]
fn the_file_turns_when_the_middle_turns() {
    let mut core = ports::FakeCore::of(&flock(true), here());
    core.phase = EventPhase::Leaving;
    let mut one = Flock::default();
    one.is_set_down(&core);
    for way in [Vec2::RIGHT, Vec2::DOWN] {
        core.heading = way;
        for _ in 0..120 {
            one.fly(&core, STEP);
        }
        // The first three, as many as there are squirrels: farther back than that the spread holds them.
        let file = one.birds.iter().take(3);
        let behind: Vec<f64> = file.map(|bird| -bird.at.dot(way)).collect();
        assert!(behind[0] > 0.0 && behind.windows(2).all(|two| two[1] > two[0]));
        assert!(one.birds.iter().all(|bird| bird.heading == way));
    }
}
