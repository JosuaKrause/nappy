//! The days of a run, carried over from `tests/test_day_loop.gd` and `tests/test_run_checkpoints.gd`: nerves lost
//! and won, the endings, where she settled, the two modes, the checkpoint a normal run goes back to, and the run
//! log's lines, which the old log's comparison reads word for word.

use super::*;
use crate::record::record;

fn run_of(seed: i64) -> RunState {
    let mut run = RunState::new();
    run.start_run(seed);
    run
}

fn finish(run: &mut RunState, result: DayResult) -> bool {
    run.finish_day(result, None, &mut Vec::new(), &mut RunTrace::new())
}

fn begin(run: &mut RunState) {
    run.begin_day(&mut RunTrace::new());
}

fn section(which: rows::day_spec::Section) -> DaySpec {
    DaySpec::for_section(which as i64, 100.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG)
}

const SEED: i64 = 4242;
const LAST_DAY: i64 = tuning::RUN_LENGTH_DAYS;

#[test]
fn a_won_day_gives_a_nerve_back_up_to_the_most() {
    let mut run = run_of(SEED);
    run.header_mut().set_nerves(3);
    assert!(finish(&mut run, DayResult::Won));
    assert_eq!((run.header().day(), run.header().nerves()), (2, 4));
    assert!(finish(&mut run, DayResult::LostTimeout));
    assert_eq!(
        (run.header().day(), run.header().nerves()),
        (2, 3),
        "a lost day is retried"
    );
    run.header_mut().set_nerves(tuning::STARTING_NERVES);
    finish(&mut run, DayResult::Won);
    assert_eq!(run.header().nerves(), tuning::STARTING_NERVES);
}

#[test]
fn a_hard_runs_win_gives_nothing_back() {
    let mut run = run_of(SEED);
    run.restore_mode(true);
    run.header_mut().set_nerves(3);
    finish(&mut run, DayResult::Won);
    run.regain_a_nerve_for_a_won_day(&mut Vec::new());
    assert_eq!(run.header().nerves(), 3);
    run.restore_mode(false);
    run.regain_a_nerve_for_a_won_day(&mut Vec::new());
    assert_eq!(run.header().nerves(), 4);
}

#[test]
fn losing_the_last_day_with_nerves_left_does_not_end_the_run() {
    let mut run = run_of(SEED);
    run.header_mut().set_day(LAST_DAY);
    assert!(finish(&mut run, DayResult::LostTimeout));
    assert_eq!(
        (run.header().day(), run.header().ending()),
        (LAST_DAY, Ending::None)
    );
}

#[test]
fn the_good_ending_takes_the_goal_and_the_sabotage() {
    for (tasks, sabotage, ending) in [
        (0, false, Ending::Neutral),
        (tuning::RESISTANCE_GOAL, false, Ending::Neutral),
        (0, true, Ending::Neutral),
        (tuning::RESISTANCE_GOAL, true, Ending::Good),
    ] {
        let mut run = run_of(SEED);
        run.header_mut().set_day(LAST_DAY);
        for step in 0..tasks {
            run.complete_resistance_step(step + 1, true, &mut Vec::new());
        }
        assert_eq!(run.sabotage_available(), tasks >= tuning::RESISTANCE_GOAL);
        if sabotage {
            run.resistance_mut().record_the_sabotage();
        }
        let mut news = Vec::new();
        assert!(!run.finish_day(DayResult::Won, None, &mut news, &mut RunTrace::new()));
        assert_eq!(
            run.header().ending(),
            ending,
            "{tasks} tasks, sabotage {sabotage}"
        );
        assert_eq!(news.last(), Some(&RunNews::RunEnded(ending)));
    }
}

#[test]
fn a_lost_day_gives_the_resistance_back() {
    let mut run = run_of(SEED);
    run.header_mut().set_day(6);
    begin(&mut run);
    run.complete_resistance_step(1, false, &mut Vec::new());
    finish(&mut run, DayResult::LostCrying);
    assert!(!run.resistance().has_completed(1));
    assert_eq!(run.header().day(), 6);
}

/// The lines of the run log for a nerve spent and for the end, word for word as the old log has them.
#[test]
fn a_loss_and_an_ending_are_told_to_the_log() {
    let mut run = run_of(SEED);
    begin(&mut run);
    run.complete_resistance_step(1, true, &mut Vec::new());
    let mut trace = RunTrace::new();
    run.finish_day(DayResult::LostCrying, None, &mut Vec::new(), &mut trace);
    let lines: Vec<(&str, String)> = trace
        .take()
        .into_iter()
        .map(|note| (note.kind, note.text))
        .collect();
    assert_eq!(
        lines,
        [(
            "nerve",
            "spent a nerve on day 1 (act 1); 4 left — day 1 again — and the day's resistance work with it"
                .to_owned()
        )]
    );
    run.header_mut().set_day(LAST_DAY);
    run.header_mut().set_play_ticks(9645);
    run.finish_day(DayResult::Won, None, &mut Vec::new(), &mut trace);
    assert_eq!(
        trace.take().pop().map(|note| note.text),
        Some(format!(
            "neutral on day {LAST_DAY} — resistance 0/{}, sabotage not done, played 5:21.500",
            tuning::RESISTANCE_GOAL
        ))
    );
}

#[test]
fn the_acts_calm_areas_are_remembered_and_a_new_act_forgets_them() {
    let mut run = run_of(SEED);
    let block = |x| Cell { x, y: 0 };
    assert!(run.settled_this_act().is_empty());
    run.remember_where_she_settled(block(1), &mut RunTrace::new());
    run.remember_where_she_settled(block(9), &mut RunTrace::new());
    assert!(run.settled_this_act().is_empty(), "today's is not used yet");
    finish(&mut run, DayResult::Won);
    run.remember_where_she_settled(block(2), &mut RunTrace::new());
    finish(&mut run, DayResult::Won);
    run.remember_where_she_settled(block(1), &mut RunTrace::new());
    finish(&mut run, DayResult::Won);
    assert_eq!(run.settled_this_act(), [], "day 4 is a new act");
    run.header_mut().set_day(3);
    assert_eq!(
        run.settled_this_act(),
        [block(2), block(1)],
        "most recent first"
    );
}

#[test]
fn a_lost_day_forgets_where_she_settled_on_it() {
    let mut run = run_of(SEED);
    run.remember_where_she_settled(Cell { x: 5, y: 5 }, &mut RunTrace::new());
    finish(&mut run, DayResult::LostCrying);
    finish(&mut run, DayResult::Won);
    assert!(run.settled_this_act().is_empty());
}

#[test]
fn a_checkpoint_is_kept_the_first_time_its_day_is_begun() {
    let mut run = run_of(SEED);
    assert!(
        run.checkpoint().is_none(),
        "a fresh run's checkpoint is day 1 itself"
    );
    run.header_mut().set_day(4);
    begin(&mut run);
    let day_four = run.checkpoint().cloned().expect("day 4 keeps its dawn");
    assert_eq!(day_four, run.run_data());
    finish(&mut run, DayResult::LostTimeout);
    begin(&mut run);
    assert_eq!(run.checkpoint(), Some(&day_four), "a retry keeps it");
    for _ in 4..8 {
        finish(&mut run, DayResult::Won);
        begin(&mut run);
        if run.header().day() < 8 {
            assert_eq!(run.checkpoint(), Some(&day_four));
        }
    }
    assert_eq!(run.header().day(), 8);
    assert_eq!(
        run.checkpoint(),
        Some(&run.run_data()),
        "day 8's replaces it"
    );
    run.header_mut().set_day(12);
    begin(&mut run);
    assert_eq!(run.checkpoint(), Some(&run.run_data()));
}

#[test]
fn the_last_nerve_before_day_four_goes_back_to_day_one_of_the_same_city() {
    let mut run = run_of(SEED);
    let father = !run.header().parent_is_father();
    run.header_mut().set_parent_is_father(father);
    finish(&mut run, DayResult::Won);
    finish(&mut run, DayResult::Won);
    begin(&mut run);
    run.complete_resistance_step(0, false, &mut Vec::new());
    run.header_mut().set_nerves(1);
    assert!(run.a_loss_goes_back_to_the_checkpoint());
    let mut news = Vec::new();
    assert!(run.finish_day(DayResult::LostCrying, None, &mut news, &mut RunTrace::new()));
    assert_eq!((run.header().day(), run.header().run_seed()), (1, SEED));
    assert_eq!(run.header().nerves(), tuning::STARTING_NERVES);
    assert!(run.resistance().completed_steps().is_empty());
    assert_eq!(run.header().parent_is_father(), father);
    assert_eq!(
        news.last(),
        Some(&RunNews::WentBackToACheckpoint {
            to_day: 1,
            lost_on: 3
        })
    );
}

/// The total time only ever goes up in a run, going back to day 1 too (inbox #920 in plaid-penguin).
#[test]
fn going_back_to_day_one_keeps_the_play_time_and_that_it_is_short() {
    let mut run = run_of(SEED);
    run.header_mut().set_play_ticks(5000);
    run.facts_mut().note_a_reload_mid_day();
    run.header_mut().set_nerves(1);
    finish(&mut run, DayResult::LostTimeout);
    assert!(run.checkpoint().is_none(), "there is none before day 4");
    assert_eq!(run.header().play_ticks(), 5000);
    assert!(run.facts().total_time_is_short());
}

#[test]
fn a_block_in_column_zero_is_a_place_she_settled() {
    let mut run = run_of(SEED);
    let block = Cell { x: 0, y: 2 };
    run.remember_where_she_settled(block, &mut RunTrace::new());
    finish(&mut run, DayResult::Won);
    assert_eq!(run.settled_this_act(), [block]);
}

#[test]
fn a_lost_section_of_a_hard_run_keeps_where_she_settled() {
    let mut run = run_of(SEED);
    run.restore_mode(true);
    run.header_mut().set_day(LAST_DAY);
    let block = Cell { x: 3, y: 2 };
    run.remember_where_she_settled(block, &mut RunTrace::new());
    run.finish_day(
        DayResult::LostHardFail,
        Some(&section(rows::day_spec::Section::Building)),
        &mut Vec::new(),
        &mut RunTrace::new(),
    );
    assert_eq!(run.settled().block_on(LAST_DAY), Some(block));
}

#[test]
fn going_back_gives_the_checkpoints_dawn_and_keeps_the_play_time_and_its_flag() {
    let mut run = run_of(SEED);
    for block in 1..4 {
        begin(&mut run);
        run.remember_where_she_settled(Cell { x: block, y: block }, &mut RunTrace::new());
        finish(&mut run, DayResult::Won);
    }
    run.header_mut().set_nerves(3);
    run.header_mut().set_play_ticks(1000);
    begin(&mut run);
    let kept = run.checkpoint().cloned().expect("day 4 keeps its dawn");
    finish(&mut run, DayResult::Won);
    begin(&mut run);
    run.add_scar("after_the_checkpoint", Vec2 { x: 40.0, y: 40.0 });
    run.complete_resistance_step(9, true, &mut Vec::new());
    run.attempt_spend_mut()
        .consume_one_shot("after_the_checkpoint");
    run.facts_mut().note_a_reload_mid_day();
    run.facts_mut().set_last_day_seconds(321.0);
    run.posters_mut().paste(Cell { x: 9, y: 9 }, 0, false, 1);
    run.pelican_mut().count_a_draw();
    run.hints_mut().record_show("way_to_park", false);
    run.header_mut().set_play_ticks(7777);
    run.header_mut().set_nerves(1);
    assert!(finish(&mut run, DayResult::LostHardFail));
    let mut wanted = RunState::new();
    wanted.restore_run_data(&kept);
    wanted.header_mut().set_nerves(tuning::STARTING_NERVES);
    wanted.header_mut().set_play_ticks(7777);
    wanted.facts_mut().note_a_reload_mid_day();
    assert_eq!(run.run_data(), wanted.run_data());
    assert_eq!(run.header().day(), 4);
    assert_eq!(
        run.checkpoint(),
        Some(&kept),
        "which stays for the next time"
    );
}

#[test]
fn a_hard_run_keeps_no_checkpoint_and_ends_on_its_last_nerve() {
    let mut run = run_of(SEED);
    run.choose_mode(true, &mut RunTrace::new());
    run.header_mut().set_day(8);
    begin(&mut run);
    assert!(run.checkpoint().is_none());
    run.header_mut().set_nerves(1);
    assert!(!run.a_loss_goes_back_to_the_checkpoint());
    let mut news = Vec::new();
    assert!(!run.finish_day(
        DayResult::LostTimeout,
        None,
        &mut news,
        &mut RunTrace::new()
    ));
    assert_eq!(
        (run.header().ending(), run.header().day()),
        (Ending::Bad, 8)
    );
    assert_eq!(news.last(), Some(&RunNews::RunEnded(Ending::Bad)));
}

#[test]
fn choosing_hard_mode_drops_a_checkpoint_already_kept() {
    let mut run = run_of(SEED);
    run.header_mut().set_day(8);
    begin(&mut run);
    assert!(run.checkpoint().is_some());
    run.choose_mode(true, &mut RunTrace::new());
    assert!(run.in_hard_mode() && run.checkpoint().is_none());
}

#[test]
fn a_lost_section_of_the_escape_costs_only_a_hard_run_a_nerve() {
    let building = section(rows::day_spec::Section::Building);
    for (hard, left) in [(false, 3), (true, 2)] {
        let mut run = run_of(SEED);
        run.restore_mode(hard);
        run.header_mut().set_day(LAST_DAY);
        run.header_mut().set_nerves(3);
        run.resistance_mut().record_the_sabotage();
        run.finish_day(
            DayResult::LostHardFail,
            Some(&building),
            &mut Vec::new(),
            &mut RunTrace::new(),
        );
        assert_eq!(run.header().nerves(), left, "hard {hard}");
        assert!(
            run.resistance().sabotage_went_through(),
            "a section gives nothing back"
        );
    }
}

#[test]
fn a_won_building_settles_nothing_and_the_city_ends_the_run_with_no_nerve_back() {
    let mut run = run_of(SEED);
    run.header_mut().set_day(LAST_DAY);
    run.header_mut().set_nerves(3);
    run.facts_mut().set_escape_section(2);
    let building = section(rows::day_spec::Section::Building);
    assert!(run.finish_day(
        DayResult::Won,
        Some(&building),
        &mut Vec::new(),
        &mut RunTrace::new()
    ));
    assert_eq!(run.header().ending(), Ending::None);
    let city = section(rows::day_spec::Section::City);
    assert!(!run.finish_day(
        DayResult::Won,
        Some(&city),
        &mut Vec::new(),
        &mut RunTrace::new()
    ));
    assert_eq!(
        (run.header().nerves(), run.facts().escape_section()),
        (3, 0)
    );
}

#[test]
fn an_empty_record_or_none_is_no_checkpoint() {
    let mut run = run_of(SEED);
    for kept in [record([]), Json::Null, Json::Whole(3)] {
        run.restore_checkpoint(Some(&record([("state", Json::Null)])));
        assert!(run.checkpoint().is_some());
        run.restore_checkpoint(Some(&kept));
        assert!(run.checkpoint().is_none(), "{kept:?}");
    }
}

#[test]
fn a_block_is_listed_once_and_one_at_no_place_not_at_all() {
    let mut run = run_of(SEED);
    for (day, x) in [(1, 7), (2, 7), (3, -1)] {
        run.header_mut().set_day(day);
        run.remember_where_she_settled(Cell { x, y: 0 }, &mut RunTrace::new());
    }
    run.header_mut().set_day(4);
    assert!(run.settled_this_act().is_empty(), "day 4 is a new act");
    for (day, x) in [(4, 7), (5, 7), (6, -1)] {
        run.header_mut().set_day(day);
        run.remember_where_she_settled(Cell { x, y: 0 }, &mut RunTrace::new());
    }
    run.header_mut().set_day(7);
    assert_eq!(run.settled_this_act(), [Cell { x: 7, y: 0 }]);
}

#[test]
fn the_package_is_put_down_before_the_dawn_is_kept() {
    let mut run = run_of(SEED);
    run.resistance_mut().pick_up_package();
    begin(&mut run);
    run.resistance_mut().pick_up_package();
    finish(&mut run, DayResult::LostCrying);
    assert!(
        !run.resistance().is_carrying_package(),
        "the dawn has an empty pram"
    );
}

#[test]
fn a_won_day_keeps_what_it_did_through_a_loss_on_the_next() {
    let mut run = run_of(SEED);
    begin(&mut run);
    run.complete_resistance_step(1, true, &mut Vec::new());
    finish(&mut run, DayResult::Won);
    finish(&mut run, DayResult::LostTimeout);
    assert!(run.resistance().has_completed(1));
}

/// A save can hold a day past the run's length, which is the last day all the same.
#[test]
fn a_day_past_the_last_is_still_the_last() {
    let mut run = run_of(SEED);
    run.header_mut().set_day(LAST_DAY - 1);
    assert!(!run.is_final_day());
    run.header_mut().set_day(LAST_DAY + 1);
    assert!(run.is_final_day());
}

/// Only a day below zero means today: the old game's days are drawn from the text `seed:day:stream`, which day 0
/// is a row of like any other.
#[test]
fn a_days_row_is_drawn_from_its_seed_day_and_stream() {
    let mut run = run_of(SEED);
    run.header_mut().set_day(5);
    let drawn = |text: &str| Random::new(base::hash::hash_text(text));
    assert_eq!(run.day_rng(0, "events"), drawn("4242:0:events"));
    assert_eq!(run.day_rng(9, "crowd"), drawn("4242:9:crowd"));
    assert_eq!(run.day_rng(-1, "crowd"), drawn("4242:5:crowd"));
}

/// Finishes the day and answers what was told and what the run log holds.
fn told(run: &mut RunState, result: DayResult) -> (Vec<RunNews>, Vec<(&'static str, String)>) {
    let mut news = Vec::new();
    let mut trace = RunTrace::new();
    run.finish_day(result, None, &mut news, &mut trace);
    (news, lines(&mut trace))
}

fn lines(trace: &mut RunTrace) -> Vec<(&'static str, String)> {
    trace
        .take()
        .into_iter()
        .map(|note| (note.kind, note.text))
        .collect()
}

#[test]
fn a_loss_and_a_win_tell_the_nerves_and_progress_only_where_they_changed() {
    let mut run = run_of(SEED);
    begin(&mut run);
    assert_eq!(
        told(&mut run, DayResult::LostTimeout).0,
        [RunNews::NervesChanged(tuning::STARTING_NERVES - 1)],
        "a day that took nothing with it tells no progress"
    );
    assert_eq!(
        told(&mut run, DayResult::Won).0,
        [RunNews::NervesChanged(tuning::STARTING_NERVES)]
    );
    assert!(
        told(&mut run, DayResult::Won).0.is_empty(),
        "nothing to regain"
    );
}

#[test]
fn going_back_tells_the_nerves_then_the_progress() {
    let mut run = run_of(SEED);
    run.header_mut().set_nerves(1);
    assert_eq!(
        told(&mut run, DayResult::LostTimeout).0,
        [
            RunNews::NervesChanged(0),
            RunNews::NervesChanged(tuning::STARTING_NERVES),
            RunNews::ResistanceProgressChanged(0),
            RunNews::WentBackToACheckpoint {
                to_day: 1,
                lost_on: 1
            },
        ]
    );
}

/// The old log's lines, which are compared word for word.
#[test]
fn every_line_of_the_log_is_the_old_logs() {
    let mut run = run_of(SEED);
    let mut trace = RunTrace::new();
    run.remember_where_she_settled(Cell { x: 3, y: 4 }, &mut trace);
    run.remember_where_she_settled(Cell { x: 5, y: 6 }, &mut trace);
    assert_eq!(
        lines(&mut trace),
        [(
            "calm",
            format!(
                "settled in the calm block {}; tomorrow will know",
                base::run_trace::tile(Cell { x: 3, y: 4 })
            )
        )],
        "a day is written once"
    );
    run.choose_mode(false, &mut trace);
    run.choose_mode(true, &mut trace);
    assert_eq!(
        lines(&mut trace),
        [
            (
                "nerve",
                "normal mode: the last nerve goes back to the latest checkpoint".to_owned()
            ),
            ("nerve", "hard mode: the last nerve ends the run".to_owned()),
        ]
    );
    run.choose_mode(false, &mut trace);
    lines(&mut trace);
    run.header_mut().set_day(4);
    run.begin_day(&mut trace);
    assert_eq!(
        lines(&mut trace),
        [(
            "nerve",
            "day 4's dawn is the checkpoint a run out of nerves goes back to".to_owned()
        )]
    );
    run.header_mut().set_nerves(1);
    assert_eq!(
        told(&mut run, DayResult::LostCrying).1,
        [
            ("nerve", "spent a nerve on day 4 (act 2); 0 left".to_owned()),
            (
                "nerve",
                "out of nerves on day 4 — back to day 4's dawn, with every nerve".to_owned()
            ),
        ]
    );
}

#[test]
fn a_hard_runs_last_nerve_is_told_as_the_bad_ending() {
    let mut run = run_of(SEED);
    run.restore_mode(true);
    run.header_mut().set_nerves(1);
    assert_eq!(
        told(&mut run, DayResult::LostTimeout).1,
        [
            ("nerve", "spent a nerve on day 1 (act 1); 0 left".to_owned()),
            (
                "ending",
                format!(
                    "bad on day 1 — resistance 0/{}, sabotage not done, played 0:00.000",
                    tuning::RESISTANCE_GOAL
                )
            ),
        ]
    );
}

#[test]
fn a_good_end_and_a_loss_in_the_escape_are_told() {
    let mut run = run_of(SEED);
    run.restore_mode(true);
    run.header_mut().set_nerves(3);
    let building = section(rows::day_spec::Section::Building);
    let mut trace = RunTrace::new();
    run.finish_day(
        DayResult::LostHardFail,
        Some(&building),
        &mut Vec::new(),
        &mut trace,
    );
    assert_eq!(
        lines(&mut trace),
        [("nerve", "spent a nerve in the escape; 2 left".to_owned())]
    );
    run.header_mut().set_day(LAST_DAY);
    run.resistance_mut().set_progress(tuning::RESISTANCE_GOAL);
    run.resistance_mut().record_the_sabotage();
    assert_eq!(
        told(&mut run, DayResult::Won).1,
        [(
            "ending",
            format!(
                "good on day {LAST_DAY} — resistance {goal}/{goal}, sabotage done, played 0:00.000",
                goal = tuning::RESISTANCE_GOAL
            )
        )]
    );
}

/// Day 3's fire is the case: a lost attempt owes it again, leaves no shell, and hands the block back at the step
/// it was on that morning; a won day keeps all of it, and a later loss gives back its own attempt only.
#[test]
fn a_lost_day_gives_back_what_it_burned() {
    let block = Cell::new(3, 3);
    let plan =
        BlockPlan::of(BlockPurpose::Residential).then(BlockPurpose::BurntOut, 1, BlockCause::Fire);
    let plans: BlockPlans = [(block, plan)].into_iter().collect();
    let burn = |run: &mut RunState, at: Vec2| {
        let day = run.header().day();
        run.attempt_spend_mut().consume_one_shot("burning_building");
        run.add_scar("burnt_shell", at);
        run.attempt_spend_mut().block_arcs_mut().apply_cause(
            &plans,
            block,
            BlockCause::Fire,
            day,
            &mut RunTrace::new(),
        )
    };
    let purpose = |run: &RunState| run.attempt_spend().block_arcs().purpose_of(&plans, block);
    let owed = |run: &RunState| {
        !run.attempt_spend()
            .consumed_one_shots()
            .iter()
            .any(|id| id == "burning_building")
    };

    let mut run = run_of(SEED);
    run.header_mut().set_day(tuning::RUN_TAUGHT_DAY);
    begin(&mut run);
    assert!(burn(
        &mut run,
        Vec2 {
            x: 1000.0,
            y: 1000.0
        }
    ));
    assert_eq!(purpose(&run), BlockPurpose::BurntOut);
    finish(&mut run, DayResult::LostCrying);
    assert!(owed(&run), "the fire is owed again");
    assert!(run.attempt_spend().scars().is_empty(), "no shell stands");
    assert_eq!(purpose(&run), BlockPurpose::Residential);

    // The retry is won with a fire of its own, and that one is the run's.
    let kept_at = Vec2 {
        x: 2000.0,
        y: 2000.0,
    };
    begin(&mut run);
    assert!(burn(&mut run, kept_at), "the block can burn again");
    finish(&mut run, DayResult::Won);
    begin(&mut run);
    finish(&mut run, DayResult::LostTimeout);
    assert!(!owed(&run), "a won day keeps the fire spent");
    assert_eq!(run.attempt_spend().scar_positions("burnt_shell"), [kept_at]);
    assert_eq!(purpose(&run), BlockPurpose::BurntOut);
}
