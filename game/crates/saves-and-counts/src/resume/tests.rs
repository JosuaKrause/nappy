//! The rules of what taking a run up costs.

use super::*;
use base::Ending;

fn a_run(nerves: i64, hard: bool) -> RunState {
    let mut run = RunState::new();
    run.start_run(4242);
    run.header_mut().set_day(5);
    run.header_mut().set_nerves(nerves);
    run.restore_mode(hard);
    run
}

fn take(run: &mut RunState, day_under_way: bool) -> (TakenUp, Vec<RunNews>) {
    let mut news = Vec::new();
    let taken = take_up(
        run,
        Resumed { day_under_way },
        &mut news,
        &mut RunTrace::new(),
    );
    (taken, news)
}

#[test]
fn a_run_saved_between_days_costs_nothing() {
    let mut run = a_run(3, false);
    let before = run.clone();
    let (taken, news) = take(&mut run, false);
    assert_eq!(run, before);
    assert!(news.is_empty());
    assert!(!taken.writes_the_dawn && !taken.went_back_to_the_checkpoint);
}

#[test]
fn a_day_under_way_costs_a_nerve_and_the_dawn_is_written_again() {
    let mut run = a_run(3, false);
    let (taken, news) = take(&mut run, true);
    assert_eq!(run.header().nerves(), 2);
    assert_eq!(run.header().day(), 5);
    assert!(news.contains(&RunNews::NervesChanged(2)));
    assert!(taken.writes_the_dawn && !taken.went_back_to_the_checkpoint);
}

#[test]
fn the_nerve_a_reload_cost_is_written_into_the_log_that_is_lent() {
    let mut run = a_run(3, false);
    let mut trace = RunTrace::new();
    take_up(
        &mut run,
        Resumed {
            day_under_way: true,
        },
        &mut Vec::new(),
        &mut trace,
    );
    let kinds: Vec<&str> = trace.take().iter().map(|note| note.kind).collect();
    assert_eq!(kinds, ["nerve"]);
}

#[test]
fn the_last_nerve_sends_a_normal_run_back_and_ends_a_hard_one() {
    let mut run = a_run(1, false);
    let (taken, _) = take(&mut run, true);
    assert!(taken.went_back_to_the_checkpoint);
    assert_eq!(run.header().ending(), Ending::None);
    assert_eq!(run.header().day(), 1);

    let mut hard = a_run(1, true);
    let (taken, _) = take(&mut hard, true);
    assert!(!taken.went_back_to_the_checkpoint);
    assert_eq!(hard.header().ending(), Ending::Bad);
}

/// A run taken up from the text of a save written while its day was walked.
fn taken_up(run: &RunState) -> (RunState, TakenUp) {
    let text = crate::file_text(run, crate::Walk::Day, "b");
    let mut back = RunState::new();
    let resumed = crate::read(&mut back, &text).expect("a save");
    let (taken, _) = {
        let mut news = Vec::new();
        let taken = take_up(&mut back, resumed, &mut news, &mut RunTrace::new());
        (taken, news)
    };
    (back, taken)
}

#[test]
fn what_the_lost_day_did_is_given_back() {
    let mut run = a_run(3, false);
    run.photograph();
    run.add_scar("burning_building", base::Vec2::new(1.0, 2.0));
    let (back, _) = taken_up(&run);
    assert!(back.attempt_spend().scars().is_empty());
    assert_eq!(back.header().day(), 5);
    assert_eq!(back.header().nerves(), 2);
}

#[test]
fn a_save_charged_and_written_again_is_not_charged_twice() {
    let (mut charged, taken) = taken_up(&a_run(3, false));
    assert!(taken.writes_the_dawn);
    let dawn = crate::file_text(&charged, crate::Walk::Nothing, "b");
    let resumed = crate::read(&mut charged, &dawn).expect("a save");
    let (again, _) = take(&mut charged, resumed.day_under_way);
    assert!(!again.writes_the_dawn);
    assert_eq!(charged.header().nerves(), 2);
}

#[test]
fn the_checkpoint_a_save_holds_is_where_the_last_nerve_goes() {
    // Days are won up to the first checkpoint, and two more beyond it.
    let mut run = RunState::new();
    run.start_run(4242);
    let mut news = Vec::new();
    let mut trace = RunTrace::new();
    for _ in 1..6 {
        run.begin_day(&mut trace);
        run.finish_day(DayResult::Won, None, &mut news, &mut trace);
    }
    assert!(run.checkpoint().is_some());
    run.header_mut().set_nerves(1);
    let (back, taken) = taken_up(&run);
    assert!(taken.went_back_to_the_checkpoint);
    assert_eq!(back.header().day(), 4);
    assert_eq!(back.header().nerves(), base::tuning::STARTING_NERVES);
}
