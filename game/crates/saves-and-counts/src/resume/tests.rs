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
