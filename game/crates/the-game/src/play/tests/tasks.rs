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
