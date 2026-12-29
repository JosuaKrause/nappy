//! The screens over a joined day: what the front hands the HUD of the play, which no part's suite holds. It combines the
//! front with the whole day, since what it holds is that the day's task reaches the screen.

use super::*;
use crate::play::tests::{did_the_sixth_days_task, play_with, plays, put, walk};
use base::{Color, Vec2, palette};
use paint::Shape;
use rows::texts;

const STEP: f64 = 1.0 / 30.0;

/// The meters' own list after the front has followed one step of `play`.
fn screens_of(front: &mut Front, play: &mut Play) -> DrawList {
    front.hear(play);
    front.step(STEP, play, &mut NoFrameTiming);
    let made = play.made();
    let mut list = DrawList::default();
    let laid = Laid {
        between: 1.0,
        share: 1.0,
        fit: ScreenFit::of(DESIGN_SIZE, false),
        over: Over::TheScreens,
    };
    front.draw(play, laid, &made, &mut list);
    list
}

fn is_tinted(list: &DrawList, color: Color) -> bool {
    list.drawn().iter().any(|drawn| drawn.tint == color)
}

fn words(list: &DrawList) -> Vec<&str> {
    let said = list.drawn().iter().filter_map(|drawn| match &drawn.what {
        Shape::Text { words, .. } => Some(words.as_str()),
        _ => None,
    });
    said.collect()
}

/// The mark has no arrow; once she has read it the red one points at the task it names.
#[test]
fn the_red_arrow_stands_once_the_mark_is_read() {
    let mut play = play_with(plays(), "day=6&tasks=0");
    let mut front = Front::new(play.config());
    walk(&mut play, Vec2::ZERO, 1);
    let before = screens_of(&mut front, &mut play);
    assert!(!is_tinted(&before, palette::TASK_ARROW));
    let mark = play.events().mark_on_offer().expect("the day has a mark");
    put(&mut play, mark + Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 1);
    let after = screens_of(&mut front, &mut play);
    assert!(is_tinted(&after, palette::TASK_ARROW));
}

/// The task's line is up from a day's first step, once she has done a task before: the mark was put on offer as the day
/// dawned, before the HUD had a day to hear it in.
#[test]
fn the_line_of_the_task_stands_from_the_first_step_of_a_day() {
    let mut play = play_with(plays(), "day=7&tasks=1");
    did_the_sixth_days_task(&mut play);
    let mut front = Front::new(play.config());
    walk(&mut play, Vec2::ZERO, 1);
    let list = screens_of(&mut front, &mut play);
    let begins = texts::TASK_LINE.split("%s").next().expect("it has a front");
    let said = words(&list);
    assert!(said.iter().any(|line| line.starts_with(begins)), "{said:?}");
}

/// A day's clock says the second the last step came to, whatever picture between two steps it stands in: it is the escape's
/// alone that runs on from there. The second passes in one of these steps.
#[test]
fn a_days_clock_says_the_second_of_its_last_step() {
    let mut play = play_with(plays(), "day=2");
    let mut front = Front::new(play.config());
    for _ in 0..31 {
        walk(&mut play, Vec2::ZERO, 1);
        let list = screens_of(&mut front, &mut play);
        let left = RunState::format_clock_seconds(play.day().seconds_left());
        let said = words(&list);
        assert!(said.contains(&left.as_str()), "{left}: {said:?}");
    }
}

/// The clock of an invincible walk stands still, so it shows the whole of the day.
#[test]
fn a_clock_that_stands_still_shows_the_whole_day() {
    let mut play = play_with(plays(), "day=2&invincible=1");
    let mut front = Front::new(play.config());
    walk(&mut play, Vec2::ZERO, 2);
    let whole = RunState::format_clock_seconds(play.day().flow().clock().seconds_total());
    let list = screens_of(&mut front, &mut play);
    let said = words(&list);
    assert!(said.contains(&whole.as_str()), "{whole}: {said:?}");
}
