//! The three dogs: who is drawn before whom, the leads from hand to collar and along the ground, when a dog barks, and
//! the one that sits, stands up and runs at her. With them `tests/test_leash.gd`: the places a lead ends at are on the
//! figures' own pictures.

use super::{ChargingDogLook, DogWalkerLook, LooseDogLook};
use crate::people_and_animals::leash;
use crate::people_and_animals::testing::{Shot, near, place, seen, standing_at};
use base::{Color, Vec2};
use paint::Layer;
use ports::{EventPhase, EventSeen, FigurePose, ModelledFigure};
use rows::city_kit::drawn_art::{self, SOLID};
use rows::event_pictures;
use std::collections::BTreeSet;

/// The share of its loudest at which a dog barks, and one at which it does not.
const BARKING: f64 = 0.93;
const QUIET: f64 = 0.5;

fn walker(way: u8) -> EventSeen {
    let mut one = seen("dog_walker");
    one.way = way;
    one.travelled = 30.0;
    one.intensity = QUIET;
    one.carried.ground = 21.0;
    one.carried.dog_at = Vec2::new(20.0, 6.0);
    one.carried.dog_at_before = one.carried.dog_at;
    one.carried.dog_way = (way + 1) % 8;
    one.carried.dog_ground = 9.0;
    one
}

#[test]
fn the_held_lead_runs_from_the_walkers_hand_to_the_dogs_collar_whichever_way_each_goes() {
    let (man, dog) = (ModelledFigure::DogWalker, ModelledFigure::WalkedDog);
    let walking = FigurePose::Walking;
    for way in 0..8 {
        let one = walker(way);
        let shot = Shot::of(&DogWalkerLook, &one);
        let strokes = shot.strokes();
        assert_eq!(strokes.len(), 1);
        let (points, color, width) = &strokes[0];
        assert_eq!((*color, *width), (Color::hex(0x6e2f2c), 1.0), "a red lead");
        let hand =
            place() + leash::point(&leash::HAND, way) + man.off_his_ground(walking, way, 21.0);
        let its_way = one.carried.dog_way;
        let collar = place()
            + one.carried.dog_at
            + leash::point(&leash::WALKED_COLLAR, its_way)
            + dog.off_his_ground(walking, its_way, 9.0);
        assert!(near(points[0], hand), "{way}: {:?}", points[0]);
        assert!(near(points[8], collar), "{way}: {:?}", points[8]);
        // It hangs below the straight line, most at its middle.
        assert!(
            near(points[4], hand.lerp(collar, 0.5) + Vec2::new(0.0, 1.5)),
            "{way}"
        );
    }
}

#[test]
fn the_walker_and_his_dog_are_drawn_on_their_own_ground_and_the_dog_barks_at_the_top_of_its_noise()
{
    let (man, dog) = (ModelledFigure::DogWalker, ModelledFigure::WalkedDog);
    let walking = FigurePose::Walking;
    let mut one = walker(0);
    one.covered_last_step = 2.0;
    let shot = Shot::between(&DogWalkerLook, &one, 0.0);
    // The walker is drawn as far behind the step's ground as the picture is behind the step.
    let on = base::DrawnStep::between_ticks(30.0, 2.0, 0.0) - 30.0;
    assert!(on < 0.0);
    let names = shot.names();
    assert!(
        names.contains(&man.picture(walking, 0, 21.0 + on, None)),
        "{names:?}"
    );
    assert!(
        names.contains(&dog.picture(walking, 1, 9.0, None)),
        "{names:?}"
    );
    let shadows: Vec<String> = shot.shadows().into_iter().map(|p| p.name).collect();
    assert_eq!(
        shadows,
        [
            man.shadow(walking, 0, 21.0 + on).0,
            dog.shadow(walking, 1, 9.0).0
        ]
    );
    // Each shadow lies at the feet of its own.
    let corner = |p: (String, Vec2)| place() + p.1;
    let lie = shot.shadows();
    assert!(near(
        lie[0].on.position,
        corner(man.shadow(walking, 0, 21.0 + on))
    ));
    let dogs = corner(dog.shadow(walking, 1, 9.0)) + one.carried.dog_at;
    assert!(near(lie[1].on.position, dogs), "{:?}", lie[1].on.position);
    one.intensity = BARKING;
    let names = Shot::between(&DogWalkerLook, &one, 0.0).names();
    assert!(
        names.contains(&dog.picture(FigurePose::WalkingBarking, 1, 9.0, None)),
        "{names:?}"
    );
}

/// A walker going east at 32 px a second, 30 steps a second, after `steps` of them, his dog in its place beside him.
fn after(steps: f64) -> EventSeen {
    let each = 32.0 / 30.0;
    let mut one = walker(0);
    one.place = place() + Vec2::new(each * steps, 0.0);
    one.place_before = one.place - Vec2::new(each, 0.0);
    one.travelled = each * steps;
    one.covered_last_step = each;
    one.carried.ground = each * steps;
    one.carried.dog_way = 0;
    one.carried.dog_at_before = one.carried.dog_at;
    one.carried.dog_ground = each * steps + 2.5;
    one.carried.dog_covered_last_step = each;
    one
}

#[test]
fn neither_the_walker_nor_his_dog_slides_at_any_rate_of_pictures() {
    let walking = FigurePose::Walking;
    let figures = [
        ("dog-walker/", ModelledFigure::DogWalker),
        ("walked-dog/", ModelledFigure::WalkedDog),
    ];
    for per_second in [30_u32, 60, 90] {
        for (word, figure) in figures {
            // A picture that keeps the foot down lies a whole number of pictures' ground from where the first lay, so
            // the same picture shown again has not moved.
            let each = figure.ground_of_a_cycle(walking, 0) / 32.0;
            let mut first = None;
            for drawn in 0..200 {
                let steps = f64::from(drawn * 30) / f64::from(per_second);
                let one = after(steps.floor() + 1.0);
                let shot = Shot::between(&DogWalkerLook, &one, steps.fract());
                let picture = shot.pictures().into_iter().find(|p| p.name.contains(word));
                let at = picture.expect("drawn").on.position.x();
                let from = (at - *first.get_or_insert(at)) / each;
                assert!(
                    (from - from.round()).abs() < 0.01,
                    "{word} {per_second} {drawn}: {from}"
                );
            }
        }
    }
}

#[test]
fn a_dog_that_comes_round_is_laid_between_where_it_was_and_where_it_is() {
    let mut one = walker(0);
    one.carried.dog_at_before = Vec2::new(8.0, -6.0);
    one.carried.dog_at = Vec2::new(16.0, 6.0);
    let dog = |between: f64| {
        let shot = Shot::between(&DogWalkerLook, &one, between);
        let pictures = shot.pictures();
        let at = pictures
            .iter()
            .position(|p| p.name.contains("walked-dog/"))
            .expect("the dog");
        (at, pictures[at].on.position, shot.strokes()[0].0[8])
    };
    let ((_, from, collar), (_, to, collar_after)) = (dog(0.0), dog(1.0));
    assert!(near(to - from, Vec2::new(8.0, 12.0)), "{from:?} {to:?}");
    assert!(near(collar_after - collar, Vec2::new(8.0, 12.0)));
    assert!(near(dog(0.5).1, from.lerp(to, 0.5)));
    // Who is nearer goes by where it is drawn: a quarter of the way it is still farther than he is.
    assert_eq!((dog(0.25).0, dog(0.75).0), (0, 1));
}

/// The pictures of the dogs going west are those going east turned over, so their collars are too.
#[test]
fn the_collar_of_a_dog_going_west_is_where_the_mirrored_picture_has_it() {
    for table in [&leash::WALKED_COLLAR, &leash::LOOSE_COLLAR] {
        for (west, east) in [(3, 1), (4, 0), (5, 7)] {
            let turned = leash::point(table, east);
            let collar = leash::point(table, west);
            assert_eq!(collar, Vec2::new(-turned.x(), turned.y()), "{west}");
        }
    }
}

/// A loose dog that has run `covered` px, going east with no way behind it.
fn loose(covered: f64) -> EventSeen {
    let mut one = seen("loose_dog");
    one.travelled = covered;
    one.carried.ground = covered;
    one.intensity = QUIET;
    one
}

/// The lead where it lies and the piece hanging from the collar.
fn leads(one: &EventSeen) -> (Vec<Vec2>, Vec<Vec2>) {
    let shot = Shot::of(&LooseDogLook, one);
    let mut strokes = shot.strokes();
    assert_eq!(strokes.len(), 2);
    assert!(
        strokes
            .iter()
            .all(|s| (s.1, s.2) == (Color::hex(0x2d5c88), 1.0)),
        "a blue lead"
    );
    let hanging = strokes.remove(1).0;
    (strokes.remove(0).0, hanging)
}

#[test]
fn a_dragged_lead_hangs_from_the_collar_to_the_ground_and_lies_back_the_way_the_dog_ran() {
    let one = loose(0.0);
    let (lies, hanging) = leads(&one);
    let dog = ModelledFigure::LooseDog;
    let bound = std::f64::consts::TAU * dog.into_a_cycle(FigurePose::Running, 0, 0.0);
    let bob = Vec2::new(0.0, leash::RUNNING_BOB * base::angles::sin(bound + 0.3));
    let collar = place() + leash::point(&leash::LOOSE_COLLAR, 0) - bob;
    assert!(near(hanging[0], collar), "{:?}", hanging[0]);
    assert_eq!(hanging.len(), 9);
    assert!(near(hanging[8], lies[0]), "it goes on where it comes down");
    assert!(hanging[8].y() > hanging[0].y(), "down");
    // Behind the dog, 16 px of it from where it comes down, and the loop of its handle after.
    let loop_of = 11;
    let end = lies[lies.len() - loop_of - 1];
    assert!(
        end.x() < lies[0].x() - 15.0 && end.x() > lies[0].x() - 17.0,
        "{end:?} {:?}",
        lies[0]
    );
    let farthest = lies[lies.len() - loop_of..]
        .iter()
        .map(|p| p.distance_to(end))
        .fold(0.0, f64::max);
    assert!(farthest > 4.0 && farthest < 5.0, "{farthest}");
}

#[test]
fn a_dragged_lead_swings_with_the_dogs_bounds_and_less_the_farther_back() {
    let at = |covered: f64| leads(&loose(covered)).0;
    let cycle = ModelledFigure::LooseDog.ground_of_a_cycle(FigurePose::Running, 0);
    let (a, b) = (at(cycle * 0.25), at(cycle * 0.75));
    let moved = |k: usize| (a[k].y() - b[k].y()).abs();
    let near_the_dog = (0..8).map(moved).fold(0.0, f64::max);
    let far = moved(a.len() - 12);
    assert!(near_the_dog > 1.0, "{near_the_dog}");
    assert!(far < near_the_dog * 0.5, "{far} {near_the_dog}");
}

/// The old game takes the bob off a lead's ends and lays the whole line under it, which does not undo the point the
/// hanging lead is bent past.
#[test]
fn the_hanging_leads_ends_stay_as_the_dog_hops_and_only_its_bend_moves() {
    let covered = 4.0 / event_pictures::BOB_PER_PX;
    let level = loose(covered);
    let mut hops = level.clone();
    hops.phase = EventPhase::Leaving;
    let lift =
        -base::angles::sin(covered * event_pictures::BOB_PER_PX).abs() * event_pictures::BOB_HEIGHT;
    let (a, b) = (leads(&level), leads(&hops));
    assert!(near(a.1[0], b.1[0]) && near(a.1[8], b.1[8]));
    assert!(
        a.0.iter().zip(&b.0).all(|(p, q)| near(*p, *q)),
        "what lies stays"
    );
    let t: f64 = 3.0 / 8.0;
    let bend = 4.0 * lift * (1.0 - t) * (1.0 - t) * t;
    assert!(
        near(b.1[3], a.1[3] + Vec2::new(0.0, bend)),
        "{:?} {:?} {bend}",
        a.1[3],
        b.1[3]
    );
}

#[test]
fn a_loose_dog_runs_between_two_steps_over_its_lead_and_barks_at_the_top_of_its_noise() {
    let dog = ModelledFigure::LooseDog;
    let running = FigurePose::Running;
    let mut one = loose(30.0);
    one.covered_last_step = 3.0;
    let ran = base::DrawnStep::between_ticks(30.0, 3.0, 0.0);
    let shot = Shot::between(&LooseDogLook, &one, 0.0);
    assert_eq!(shot.names(), [dog.picture(running, 0, ran, None)]);
    assert_eq!(shot.shadows()[0].name, dog.shadow(running, 0, ran).0);
    one.intensity = BARKING;
    let shot = Shot::between(&LooseDogLook, &one, 0.0);
    assert_eq!(
        shot.names(),
        [dog.picture(FigurePose::RunningBarking, 0, ran, None)]
    );
    // The lead lies, the dog runs over it, and the piece from its collar hangs before it.
    let order: Vec<bool> = shot
        .lines
        .iter()
        .filter(|line| line.layer == Layer::Entities)
        .map(|line| matches!(line.what, paint::Shape::Line(..)))
        .collect();
    assert_eq!(order, [true, false, true]);
    // Its ground is counted along its trail where it has one.
    one.trail = vec![Vec2::new(0.0, 100.0), place()];
    one.trail_covered = 50.0;
    one.carried.ground = 50.0;
    one.intensity = QUIET;
    let ran = base::DrawnStep::between_ticks(50.0, 3.0, 0.0);
    assert_eq!(
        Shot::between(&LooseDogLook, &one, 0.0).names(),
        [dog.picture(running, 0, ran, None)]
    );
}

fn charging(pose: Option<FigurePose>) -> EventSeen {
    let mut one = seen("charging_dog");
    one.carried.charge_pose = pose;
    one.carried.charge_way = 2;
    one.carried.charge_into = 0.4;
    one.clock = 1.7;
    one
}

fn pictured(one: &EventSeen, between: f64) -> (String, Vec2, String, Vec2) {
    let shot = Shot::between(&ChargingDogLook, one, between);
    let dog = shot.pictures().remove(0);
    let shadow = shot.shadows().remove(0);
    (dog.name, dog.on.position, shadow.name, shadow.on.position)
}

#[test]
fn the_dog_is_drawn_in_the_pose_and_way_it_is_in_and_as_far_into_it() {
    let dog = ModelledFigure::ChargingDog;
    let name = |pose, into| dog.picture(pose, 2, into, None);
    // Sitting where nothing is carried yet, and into it by the event's clock.
    assert_eq!(
        pictured(&charging(None), 1.0).0,
        name(FigurePose::Sitting, 1.7)
    );
    assert_eq!(
        pictured(&charging(Some(FigurePose::Alert)), 1.0).0,
        name(FigurePose::Alert, 1.7)
    );
    assert_eq!(
        pictured(&charging(Some(FigurePose::Rising)), 1.0).0,
        name(FigurePose::Rising, 0.4)
    );
    for pose in [FigurePose::Running, FigurePose::Jogging] {
        let mut one = charging(Some(pose));
        one.travelled = 60.0;
        one.covered_last_step = 4.0;
        one.carried.charge_into = 55.0;
        let on = base::DrawnStep::between_ticks(60.0, 4.0, 0.0) - 60.0;
        assert_eq!(pictured(&one, 0.0).0, name(pose, 55.0 + on), "{pose:?}");
        assert_eq!(pictured(&one, 1.0).0, name(pose, 55.0), "{pose:?}");
    }
    // A bark has no shadow of its own.
    let barking = pictured(&charging(Some(FigurePose::AlertBarking)), 1.0);
    assert_eq!(barking.0, name(FigurePose::AlertBarking, 1.7));
    assert_eq!(barking.2, dog.shadow(FigurePose::Alert, 2, 1.7).0);
}

#[test]
fn a_dog_sent_at_her_is_held_back_as_it_comes_out_over_32_px_and_one_that_waited_for_her_is_not() {
    let dog = ModelledFigure::ChargingDog;
    let pose = FigurePose::Running;
    for (covered, still) in [(0.0, 1.0), (16.0, 0.5), (32.0, 0.0), (80.0, 0.0)] {
        let mut one = charging(Some(pose));
        one.travelled = covered;
        one.carried.charge_into = covered;
        let (_, at, _, shadow_at) = pictured(&one, 1.0);
        let foot = place() + dog.off_his_ground(pose, 2, covered) + dog.foot();
        let held = foot + Vec2::new(-4.0 * still, 0.0);
        assert!(near(at, standing_at(held).position), "{covered}: {at:?}");
        let corner = place() + dog.shadow(pose, 2, covered).1;
        let drawn_in = Vec2::new(-4.0 * still + 10.0 * still, -10.0 * still);
        assert!(
            near(shadow_at, corner + drawn_in),
            "{covered}: {shadow_at:?}"
        );
    }
    // Between two steps it has come out by the ground that is drawn.
    let mut coming = charging(Some(pose));
    (coming.travelled, coming.covered_last_step) = (20.0, 8.0);
    coming.carried.charge_into = 20.0;
    let foot = place() + dog.off_his_ground(pose, 2, 16.0) + dog.foot() + Vec2::new(-2.0, 0.0);
    assert!(near(pictured(&coming, 0.5).1, standing_at(foot).position));
    let mut waited = charging(Some(pose));
    waited.row = waited.row.for_day(base::tuning::RUN_TAUGHT_DAY + 1);
    assert!(waited.row.waits_for_her());
    let foot = place() + dog.off_his_ground(pose, 2, 0.0) + dog.foot();
    assert!(near(pictured(&waited, 1.0).1, standing_at(foot).position));
}

/// The dragged lead of a dog that turned a square corner just behind it, without the loop of its handle.
#[test]
fn a_dragged_lead_rounds_a_corner_and_ends_in_an_open_loop() {
    let mut turned = loose(0.0);
    turned.trail = vec![Vec2::new(92.0, 40.0), Vec2::new(92.0, 100.0), place()];
    let lies = leads(&turned).0;
    let (lead, looped) = lies.split_at(lies.len() - 11);
    let turn = |three: &[Vec2]| {
        let (a, b) = (three[1] - three[0], three[2] - three[1]);
        a.angle_to(b).abs()
    };
    let sharpest = lead.windows(3).map(turn).fold(0.0, f64::max);
    assert!(sharpest < 0.6, "no kink: {sharpest} rad");
    // The loop opens 3 px to the sides of the way the lead ends.
    let end = lead[lead.len() - 1];
    let along = lead[lead.len() - 2].direction_to(end);
    let aside: Vec<f64> = looped
        .iter()
        .map(|p| (*p - end).dot(along.orthogonal()))
        .collect();
    let wide =
        aside.iter().copied().fold(0.0, f64::max) - aside.iter().copied().fold(0.0, f64::min);
    assert!(wide > 2.5 && wide < 3.1, "{wide}");
}

#[test]
fn a_dragged_lead_closes_in_on_the_way_the_dog_ran_toward_its_end() {
    let cycle = ModelledFigure::LooseDog.ground_of_a_cycle(FigurePose::Running, 0);
    for share in [0.0, 0.2, 0.4, 0.6, 0.8] {
        let lies = leads(&loose(cycle * share)).0;
        let end = lies[lies.len() - 12];
        assert!((end.y() - place().y()).abs() < 0.5, "{share}: {end:?}");
    }
}

/// How far from the nearest drawn pixel of the figure an end of a lead may lie, in px.
const TOUCHES: f64 = 1.0;

/// How far `at`, on the picture turned round where `is_mirrored`, is from the nearest pixel drawn in `art` within 4 px.
fn from_the_figure(art: &drawn_art::Picture, is_mirrored: bool, at: Vec2) -> f64 {
    let (ax, ay) = (at.x() as i64, at.y() as i64);
    let mut nearest = f64::INFINITY;
    for x in ax - 4..ax + 5 {
        for y in ay - 4..ay + 5 {
            let shown_at = if is_mirrored {
                art.width() - 1 - x
            } else {
                x
            };
            if art.shows(shown_at, y, SOLID) {
                let middle = Vec2::new(x as f64 + 0.5, y as f64 + 0.5);
                nearest = base::floats::minf(nearest, at.distance_to(middle));
            }
        }
    }
    nearest
}

/// A lead that ends in the air beside a hand is what this fails on; how it hangs is judged by eye. Every picture of
/// every way the lead is drawn with is asked, by the place the look has for its end.
#[test]
fn a_lead_meets_the_hand_and_the_collar_in_every_picture() {
    use FigurePose::{Running, RunningBarking, Walking, WalkingBarking};
    let ends = [
        (ModelledFigure::DogWalker, &[Walking][..], &leash::HAND, 0.0),
        (
            ModelledFigure::WalkedDog,
            &[Walking, WalkingBarking][..],
            &leash::WALKED_COLLAR,
            0.0,
        ),
        (
            ModelledFigure::LooseDog,
            &[Running, RunningBarking][..],
            &leash::LOOSE_COLLAR,
            leash::RUNNING_BOB,
        ),
    ];
    for (figure, poses, table, bobs) in ends {
        let mut asked = 0;
        let mut astray = Vec::new();
        for &pose in poses {
            for way in 0..8 {
                let mut seen = BTreeSet::new();
                for tenth in 0..1000 {
                    let named = figure.picture(pose, way, f64::from(tenth) * 0.1, None);
                    if !seen.insert(named.clone()) {
                        continue;
                    }
                    let art = drawn_art::picture(&named);
                    asked += 1;
                    let stands = Vec2::new(art.width() as f64 * 0.5, art.height() as f64)
                        - figure.foot();
                    let at = stands + leash::point(table, way);
                    let far = from_the_figure(&art, figure.is_mirrored(pose, way), at);
                    if far > TOUCHES + bobs {
                        astray.push(format!("{named} going {way}: {far:.2} px"));
                    }
                }
            }
        }
        assert!(asked > 100, "{figure:?}: only {asked} pictures to ask");
        assert!(
            astray.is_empty(),
            "{figure:?}: the lead ends in the air in {} of {asked} pictures: {:?}",
            astray.len(),
            &astray[..astray.len().min(5)]
        );
    }
}
