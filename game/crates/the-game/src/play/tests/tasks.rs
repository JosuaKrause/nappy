//! The day's task in the joined day: who is asked in which part of a step, and what reaches the page.

use super::*;

/// The day `query` names, with the mark of the task on offer and her at `away` from it.
fn at_the_mark(query: &str, away: Vec2) -> (Play, Vec2) {
    let mut play = play(query);
    let mark = play.events().mark_on_offer().expect("the day has a mark");
    put(&mut play, mark + away);
    (play, mark)
}

fn told(play: &Play, wanted: impl Fn(&Told) -> bool) -> bool {
    play.told().iter().any(wanted)
}

/// Until the sixth day nobody asks anything of her; from then on a day dawns with a mark that is drawn on the ground.
#[test]
fn a_day_of_the_resistance_dawns_with_its_mark_and_no_earlier_one_does() {
    let before = play("day=5");
    assert_eq!(before.events().mark_on_offer(), None);
    let (mut play, mark) = at_the_mark("day=6", Vec2::new(60.0, 0.0));
    assert!(told(&play, |told| matches!(
        told,
        Told::ResistanceContactAvailable(_)
    )));
    walk(&mut play, Vec2::ZERO, 1);
    let list = picture(&mut play, 1.0);
    let marks = places_of(&play, &list, "props/chalk_mark");
    assert_eq!(marks.len(), 1);
    assert_eq!(marks[0].center(), mark);
}

/// In one step she touches the mark, its task stands in the street, the arrow points there and her line is under the mark.
#[test]
fn the_step_in_which_she_reads_the_mark_puts_its_task_in_the_street() {
    let (mut play, mark) = at_the_mark("day=6", Vec2::new(20.0, 0.0));
    assert_eq!(play.events().arrow_points_at(), None);
    walk(&mut play, Vec2::ZERO, 1);
    assert!(told(&play, |told| matches!(
        told,
        Told::ResistanceStepCompleted(_)
    )));
    assert_eq!(play.events().mark_on_offer(), None);
    assert_eq!(play.events().marks().read, Some(mark));
    let target = play
        .events()
        .arrow_points_at()
        .expect("the task has a place");
    assert!(target.distance_to(mark) > 100.0);
    let list = picture(&mut play, 1.0);
    let read = places_of(&play, &list, "props/chalk_mark_touched");
    assert_eq!(read.len(), 1);
}

/// What she did for the resistance is the run's from that step on, and a day lost gives it back.
#[test]
fn a_task_done_counts_in_the_run() {
    let (mut play, _) = at_the_mark("day=6", Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 1);
    let before = play.run().resistance().progress();
    let target = play
        .events()
        .arrow_points_at()
        .expect("the task has a place");
    put(&mut play, target + Vec2::new(0.0, 24.0));
    walk(&mut play, Vec2::ZERO, 2);
    assert_eq!(play.run().resistance().progress(), before + 1);
    assert_eq!(play.events().arrow_points_at(), None);
}

/// Behind the title nobody is there to touch a mark she would stand on.
#[test]
fn nobody_reads_a_mark_behind_the_title() {
    let mut play = behind_the_title("day=6");
    let mark = play.events().mark_on_offer().expect("the day has a mark");
    play.put_her(mark);
    walk(&mut play, Vec2::ZERO, 3);
    assert_eq!(play.events().mark_on_offer(), Some(mark));
}

/// The events look once a step. Until they do, whoever is sent to her is sent by the picture of the step before, in which she
/// had not walked on yet.
#[test]
fn what_is_sent_before_the_events_look_goes_by_the_picture_of_the_step_before() {
    let mut play = play("day=6");
    let down = HerKeys {
        way: Vec2::DOWN,
        runs: false,
    };
    for _ in 0..30 {
        play.step(STEP, down);
    }
    let before = play.day.last_look().picture();
    assert_eq!(before, play.day.view().picture());
    for part in [StepPart::Her, StepPart::CameraPlace] {
        play.take_the_part(part, STEP, (down, None));
    }
    assert_ne!(before, play.day.view().picture());
    assert_eq!(before, play.day.last_look().picture());
    play.take_the_part(StepPart::Events, STEP, (down, None));
    assert_eq!(play.day.last_look().picture(), play.day.view().picture());
}

/// The package lies in the stroller with the baby, which quiets half as fast on the same ground from then on.
#[test]
fn the_baby_quiets_half_as_fast_with_the_package_in_the_stroller() {
    let quiets = |carries: bool| {
        let mut play = play("day=7");
        if carries {
            play.run.resistance_mut().pick_up_package();
        }
        walk(&mut play, Vec2::DOWN, 10);
        play.day().baby().now().decay
    };
    assert!(quiets(false) > 0.0);
    assert_eq!(
        quiets(true),
        quiets(false) * GroundForTheBaby::QUIETS_WITH_THE_PACKAGE
    );
}

/// The guard's mark breathes by how long it has been on offer, which the day's steps count up.
#[test]
fn a_mark_on_offer_ages_with_the_days_steps() {
    let mut play = play("day=6");
    walk(&mut play, Vec2::ZERO, 30);
    let pulsed = play.events().marks().pulsed;
    assert!((pulsed - 30.0 * STEP).abs() < 1e-9, "{pulsed}");
}

/// A protest's placards point where the red arrow ends.
#[test]
fn a_protest_points_its_placards_at_the_task() {
    let (mut play, _) = at_the_mark("day=6", Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 1);
    let target = play.events().arrow_points_at();
    let beside = play.day().her().now().place + Vec2::new(200.0, 0.0);
    let protest = whole_days::comes(&mut play, "protest", beside);
    walk(&mut play, Vec2::ZERO, 1);
    let seen = play.events().living().seen(protest).expect("it is there");
    assert_eq!(seen.placards_point_at, target);
}

/// The neighbor of day 10 walks home along sidewalks and crossings where such a walk is long enough, and over a road only
/// where none is.
#[test]
fn the_neighbor_walks_home_without_a_step_on_a_road() {
    let (mut play, _) = at_the_mark("day=10&tasks=4&invincible=1", Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 1);
    let living = play.events().living();
    let neighbor = play.city().rows.neighbor_heading_home().id();
    let rider = living.ids().iter().copied().find(|&id| {
        let row = living.now(id).map(|event| event.row.id());
        row.as_ref() == Some(&neighbor)
    });
    let rider = rider.expect("the neighbor is out");
    let mut walked = 0;
    for _ in 0..1800 {
        walk(&mut play, Vec2::ZERO, 1);
        let Some(neighbor) = play.events().living().now(rider) else {
            break;
        };
        let tile = play.city().now().tile_type_at_world(neighbor.place);
        assert_ne!(tile, base::TileType::Road, "after {walked} steps");
        walked += 1;
    }
    assert!(walked > 600, "he was followed for {walked} steps");
}

/// A way to a task that is checked over ground not drawn yet draws it, and a crew so drawn for her walk is laid on it like
/// the dawn's own: on this day it is the first of them she meets.
#[test]
fn a_crew_drawn_on_the_way_to_a_task_is_laid_on_her_walk() {
    let mut play = play("day=13&tasks=7&invincible=1");
    let waits = |plan: &facts::EventPlan| !plan.is_placed() && plan.is_handed_to_her_walk();
    let plans = play.events().plans().plans();
    let first = plans.iter().position(waits).expect("a crew waits for her");
    for way in WAYS_ROUND.into_iter().flat_map(|way| [way; 300]).take(1800) {
        walk(&mut play, way, 1);
    }
    assert!(play.events().plans().plans()[first].is_placed());
}

const WAYS_ROUND: [Vec2; 6] = [
    Vec2::DOWN,
    Vec2::LEFT,
    Vec2::UP,
    Vec2::RIGHT,
    Vec2::DOWN,
    Vec2::LEFT,
];

/// Day 9's task with the mark read, and the door it names: the middle of its boom.
fn at_the_district_door() -> (Play, Vec2) {
    let (mut play, _) = at_the_mark("day=9&tasks=3&invincible=1", Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 2);
    let hut = play.events().arrow_points_at().expect("the task is a door");
    let doors = play.day.streets.region_plan().door_plans();
    let boom = doors
        .iter()
        .filter(|plan| plan.is_a_boom())
        .map(facts::EventPlan::placed_at)
        .find(|at| at.distance_to(hut) < 200.0)
        .expect("a boom beside its hut");
    play.take_lines();
    (play, boom)
}

/// Walks her east from the west of the door until she is well through, and answers what the log says of the day since and
/// how far the run had come once the step was through that told of the crossing. `booms_up` as long as a car would hold
/// them up.
fn through_the_door(play: &mut Play, from: Vec2, booms_up: bool) -> (Vec<String>, Option<i64>) {
    put(play, from);
    let mut at_the_crossing = None;
    for _ in 0..150 {
        if booms_up {
            play.people.raise_the_booms();
        }
        let is_through = play.day().her().now().place.x() > from.x() + 70.0;
        walk(play, if is_through { Vec2::ZERO } else { Vec2::RIGHT }, 1);
        if told(play, |told| matches!(told, Told::DoorCrossed { .. })) {
            at_the_crossing = Some(play.run().resistance().progress());
        }
    }
    (play.take_lines(), at_the_crossing)
}

fn says(lines: &[String], what: &str) -> bool {
    lines.iter().any(|line| line.contains(what))
}

/// Looked into by the guard and let out on the far side, she has done the task, and somebody is sent after her.
#[test]
fn a_door_crossed_by_its_hut_does_the_task_of_the_ninth_day() {
    let (mut play, boom) = at_the_district_door();
    let before = play.run().resistance().progress();
    let hut = play.events().arrow_points_at().expect("the task is a door");
    assert!(hut.y() < boom.y(), "the hut she is sent to is north of it");
    let (lines, at_the_crossing) = through_the_door(&mut play, hut - Vec2::new(50.0, 0.0), false);
    assert_eq!(at_the_crossing, Some(before + 1), "in that very step");
    assert!(
        says(&lines, "let through after the inspection"),
        "{lines:#?}"
    );
    assert!(says(&lines, "task handed over"), "{lines:#?}");
}

/// Under the raised boom the task is done too, and only the door's own guard comes.
#[test]
fn a_door_crossed_under_its_boom_does_the_task_and_sends_nobody_else() {
    let (mut play, boom) = at_the_district_door();
    let before = play.run().resistance().progress();
    let (lines, at_the_crossing) = through_the_door(&mut play, boom - Vec2::new(32.0, 0.0), true);
    assert_eq!(at_the_crossing, Some(before + 1), "in that very step");
    assert!(says(&lines, "under the boom, not inspected"), "{lines:#?}");
    assert!(says(&lines, "nobody else is sent"), "{lines:#?}");
    assert!(!says(&lines, "task handed over"), "{lines:#?}");
}
