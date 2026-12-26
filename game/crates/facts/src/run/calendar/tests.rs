//! The days of a run, carried over from `tests/test_day_loop.gd` and `tests/test_run_checkpoints.gd`: nerves lost
//! and won, the endings, where she settled, the two modes, the checkpoint a normal run goes back to, and the run
//! log's lines, which the old log's comparison reads word for word.

use super::*;

fn run_of(seed: i64) -> RunState {
    let mut run = RunState::new();
    run.start_run(seed, &mut Vec::new());
    run
}

fn finish(run: &mut RunState, result: DayResult) -> bool {
    run.finish_day(result, None, &mut Vec::new(), &mut RunTrace::new())
}

fn begin(run: &mut RunState) {
    run.begin_day(&mut Vec::new(), &mut RunTrace::new());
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
