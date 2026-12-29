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

/// Carried from `tests/test_summary_model.gd`: once she has joined, the errands run are counted out on the last line of
/// a day's summary, with the contacts lost, until she has done enough.
#[test]
fn the_tally_counts_errands_and_contacts_lost() {
    let tally = |run: &RunState| {
        let end = DayEnd::new(DayResult::Won, "", 83.0, -1);
        let said = day_over(run, &end);
        said.body.lines().last().map(str::to_owned).expect("lines")
    };
    let mut run = run_on(6);
    run.resistance_mut().set_progress(1);
    assert_eq!(tally(&run), "Errands run: 1 of 5");
    run.fail_resistance_step(4, &mut Vec::new());
    assert_eq!(tally(&run), "Errands run: 1 of 5   (1 contact lost)");
    run.fail_resistance_step(7, &mut Vec::new());
    assert_eq!(tally(&run), "Errands run: 1 of 5   (2 contacts lost)");
    run.resistance_mut().set_progress(RESISTANCE_GOAL);
    assert_eq!(tally(&run), texts::SUMMARY_TALLY_DONE);
}

fn ending_of(which: base::Ending) -> (RunState, Summary) {
    let mut run = run_on(9);
    run.header_mut().set_play_ticks(22620);
    run.header_mut().set_ending(which);
    let said = ending(&run);
    (run, said)
}

/// The run's last screen has its ending's heading, title and paragraph and no way on. Only the bad one says the day she
/// reached and tells of a loss.
#[test]
fn the_runs_last_screen_says_its_ending_and_only_the_bad_one_the_day_reached() {
    use base::Ending;
    for which in [Ending::Bad, Ending::Neutral, Ending::Good] {
        let (run, said) = ending_of(which);
        assert_eq!(Some(said.heading), under(texts::ENDING_HEADING, which));
        assert_eq!(Some(said.title), under(texts::ENDING_TITLE, which));
        assert_eq!(Some(said.body_prose), under(texts::ENDING_BODY, which));
        let played = RunState::format_clock(run.header().play_seconds());
        assert!(
            said.body.contains(&format!("Time played: {played}")),
            "{}",
            said.body
        );
        let is_bad = which == Ending::Bad;
        assert_eq!(said.body.contains("You made it to day 9."), is_bad);
        assert_eq!(said.tells_of_a_loss, is_bad);
        assert!(!said.offers_to_continue);
    }
}

/// The ending shows the last day's own length beside the total; a total a reload in the middle of a day made short says
/// so under it, and the day's own length does not.
#[test]
fn an_ending_says_the_last_days_length_and_that_a_reload_made_the_total_short() {
    let (mut run, without) = ending_of(base::Ending::Bad);
    assert!(!without.body.contains("Inaccurate") && !without.body.contains("The last day"));
    run.facts_mut().set_last_day_seconds(84.5);
    let last = format!("\nThe last day: {}", RunState::format_clock(84.5));
    let total = RunState::format_clock(run.header().play_seconds());
    assert!(
        ending(&run)
            .body
            .contains(&format!("Time played: {total}{last}"))
    );
    run.facts_mut().note_a_reload_mid_day();
    let marked = format!(
        "Time played: {total}{}{last}",
        texts::TIME_PLAYED_INACCURATE
    );
    let body = ending(&run).body;
    assert!(body.contains(&marked), "{body}");
    assert!(!body.contains(&format!("{last}{}", texts::TIME_PLAYED_INACCURATE)));
    // A day's summary, whose clock is whole, is not marked.
    let end = DayEnd::new(DayResult::Won, "", 83.0, -1);
    assert!(!day_over(&run, &end).body.contains("Inaccurate"));
}

/// A lost section says why as a lost day does, names the section that is tried again and the nerves left, and has no
/// morning.
#[test]
fn a_lost_section_says_its_reason_its_section_and_the_nerves() {
    let run = run_on(14);
    let end = DayEnd::new(DayResult::LostHardFail, "A car hit us.", 9.0, -1);
    let said = section_over(&run, &end, "The building");
    let clock = RunState::format_clock_seconds(9.0);
    assert_eq!(said.title, format!("A car hit us. After {clock}."));
    assert_eq!(
        said.body,
        ["The building", "", &nerves_line(run.header().nerves())].join("\n")
    );
    assert!(said.is_the_title_a_sentence && said.tells_of_a_loss && said.offers_to_continue);
    assert!(said.brief.is_empty() && said.heading.is_empty());
}

/// **The escape's last screen says which way out lies behind her**, the clock she took it on and the run's whole time,
/// marked where a reload in the middle of a day made that short; the escape's own clock is not marked.
#[test]
fn the_epilogue_says_the_way_behind_her_and_both_times() {
    let mut run = run_on(14);
    let end_at = |exit: CityExit| DayEnd::new(DayResult::Won, "", 75.0, exit as i64);
    let bodies = [CityExit::Tunnel, CityExit::Bridge].map(|exit| {
        let said = epilogue(&run, &end_at(exit));
        assert_eq!(said.heading, texts::FINALE_HEADING);
        assert_eq!(said.title, texts::FINALE_TITLE);
        assert_eq!(
            Some(&said.body_prose),
            under(texts::FINALE_BODY, exit).as_ref()
        );
        assert!(said.offers_to_continue && !said.tells_of_a_loss);
        said.body_prose
    });
    assert_ne!(bodies[0], bodies[1], "each way out has its own words");
    run.facts_mut().note_a_reload_mid_day();
    let said = epilogue(&run, &end_at(CityExit::Bridge));
    let took = RunState::format_clock(75.0);
    let played = RunState::format_clock(run.header().play_seconds());
    let short = texts::TIME_PLAYED_INACCURATE;
    assert_eq!(
        said.body,
        filled(texts::FINALE_OUT_IN, &["", &took, &played, short])
    );
    assert!(said.body.contains(&took), "{}", said.body);
}

/// A section's brief has no day to name: it says the section's title and the nerves left, and offers to go on.
#[test]
fn a_sections_brief_says_its_title_and_the_nerves() {
    let run = run_on(14);
    let said = section_brief(&run, "The building");
    assert_eq!(said.title, "The building");
    assert_eq!(said.body, nerves_line(run.header().nerves()));
    assert!(said.is_the_title_a_sentence && said.offers_to_continue);
    assert!(!said.tells_of_a_loss && said.brief.is_empty() && said.heading.is_empty());
}
