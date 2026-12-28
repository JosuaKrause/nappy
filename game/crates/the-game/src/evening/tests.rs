//! What each end of a day is said to have been.

use super::*;
use base::RunTrace;

fn run_on(day: i64) -> RunState {
    let mut run = RunState::new();
    run.start_run(7);
    run.header_mut().set_day(day);
    run
}

#[test]
fn a_won_day_names_the_next_one_with_its_brief_and_tries_nothing_again() {
    let mut run = run_on(1);
    let end = DayEnd::new(DayResult::Won, "", 83.0, -1);
    run.finish_day(DayResult::Won, None, &mut Vec::new(), &mut RunTrace::new());
    let said = day_over(&run, &end);
    assert!(said.title.contains(&RunState::format_clock_seconds(83.0)));
    assert!(
        said.body.starts_with("Day 2 of 14\n\nNerves left: "),
        "{}",
        said.body
    );
    assert!(!said.body.contains("again"));
    assert_eq!(Some(said.brief), under(texts::DAY_BRIEF, 2));
    assert!(said.offers_to_continue && !said.tells_of_a_loss);
}

#[test]
fn a_lost_day_is_the_same_day_again_with_the_reason_and_its_clock() {
    let mut run = run_on(1);
    let nerves = run.header().nerves();
    let end = DayEnd::new(DayResult::LostHardFail, "A car hit us.", 9.0, -1);
    run.finish_day(
        DayResult::LostHardFail,
        None,
        &mut Vec::new(),
        &mut RunTrace::new(),
    );
    assert_eq!(run.header().nerves(), nerves - 1);
    let said = day_over(&run, &end);
    let clock = RunState::format_clock_seconds(9.0);
    assert_eq!(said.title, format!("A car hit us. After {clock}."));
    assert!(said.body.ends_with("You try day 1 again."), "{}", said.body);
    assert!(said.tells_of_a_loss);
}

#[test]
fn a_crying_days_clock_stands_behind_its_first_sentence() {
    let of = |reason| title_of(&DayEnd::new(DayResult::LostCrying, reason, 9.0, -1));
    let clock = RunState::format_clock_seconds(9.0);
    assert_eq!(
        of("She cried. No way back."),
        format!("She cried after {clock}. No way back.")
    );
    assert_eq!(of("She cried"), format!("She cried after {clock}."));
}

/// Carried from `tests/test_day_loop.gd`: dusk is the whole of the day, so its length is not printed back at her.
#[test]
fn a_day_lost_at_dusk_says_its_reason_and_no_clock() {
    let end = DayEnd::new(DayResult::LostTimeout, texts::DAY_LOST_DUSK, 180.0, -1);
    assert_eq!(title_of(&end), texts::DAY_LOST_DUSK);
}

#[test]
fn the_pause_says_the_day_and_the_nerves() {
    let said = standing_line(&run_on(3));
    assert!(said.starts_with("Day 3 of 14"), "{said}");
    assert!(said.contains("Nerves left: "));
}

/// The first screen of a run that was saved: the day, its nerves and its line, and what the load cost.
#[test]
fn a_saved_run_is_told_where_it_stands_and_what_closing_it_cost() {
    let mut run = RunState::new();
    run.start_run(4242);
    run.header_mut().set_day(4);
    run.header_mut().set_nerves(2);
    let told = |went_back_to_the_checkpoint, cost_a_nerve| {
        let taken_up = TakenUp {
            went_back_to_the_checkpoint,
            cost_a_nerve,
            writes_the_dawn: cost_a_nerve,
        };
        brief(&run, taken_up)
    };
    let said = told(false, false);
    assert!(said.title.starts_with("Day 4"));
    assert!(said.body.ends_with("**") && !said.body.ends_with("***"));
    let line = texts::DAY_BRIEF.iter().find(|(day, _)| *day == 4);
    assert_eq!(said.brief, line.map_or("", |(_, line)| *line));
    assert!(said.offers_to_continue && !said.tells_of_a_loss && said.note.is_empty());
    assert_eq!(told(false, true).note, texts::RESUMED_DAY_LOST);
    assert!(told(true, true).note.ends_with("back to day 4."));
}

/// The evening of a last nerve names the day she goes back to and not the one she lost.
#[test]
fn a_last_nerve_names_the_day_she_goes_back_to() {
    let mut run = RunState::new();
    run.start_run(4242);
    run.header_mut().set_day(8);
    let mut end = DayEnd::new(DayResult::LostTimeout, "Dusk.", 60.0, -1);
    end.mark_sending_the_run_back();
    let said = day_over(&run, &end);
    let back = filled(texts::SUMMARY_BACK_TO_CHECKPOINT, &["8"]);
    assert!(said.body.contains(&back), "{}", said.body);
}
