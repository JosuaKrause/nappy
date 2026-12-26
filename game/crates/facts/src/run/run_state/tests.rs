//! The whole run, carried over from `tests/test_run_state.gd`: a save of the old game read in and written out holds
//! the same values, a lost day gives back the same, and what a step, a scar or the neighbor does to the run. The
//! file of the old save is the one that suite holds (`tests/fixtures/run_state_saved_by_main.json`), which is never
//! made again from the code.

use super::*;
use crate::record::record;

const SAVED: &str = include_str!("saved_by_the_old_game.json");

/// What `GameSave` adds to the run in a file, which the run does not hold.
const OF_THE_FILE: [&str; 6] = [
    "build",
    "day_under_way",
    "section_under_way",
    "format_version",
    "hard_mode",
    "checkpoint",
];

fn saved(which: &str) -> Json {
    Json::parse(SAVED)
        .expect("the fixture is JSON")
        .get(which)
        .expect("the fixture holds that file")
        .clone()
}

/// Whether two values are the same, whatever the kind of a number and the order of a record's keys.
fn same(one: &Json, other: &Json) -> bool {
    match (one, other) {
        (Json::Record(a), Json::Record(b)) => {
            a.len() == b.len()
                && a.iter()
                    .all(|(key, value)| b.get(key).is_some_and(|found| same(value, found)))
        }
        (Json::List(a), Json::List(b)) => {
            a.len() == b.len() && a.iter().zip(b).all(|(a, b)| same(a, b))
        }
        _ => match (one.as_f64(), other.as_f64()) {
            (Some(a), Some(b)) => a.to_bits() == b.to_bits(),
            _ => one == other,
        },
    }
}

/// Every key the old file holds of the run is in `run`'s data with the same value.
fn holds_what_was_saved(run: &RunState, file: &Json) {
    let written = run.run_data();
    let file = file.as_record().expect("a file is a record");
    for (key, value) in file.iter() {
        if OF_THE_FILE.contains(&key.as_str()) {
            continue;
        }
        let found = written
            .get(key)
            .unwrap_or_else(|| panic!("{key} is not written"));
        assert!(same(found, value), "{key}: {found:?} for {value:?}");
    }
}

fn loaded(which: &str) -> RunState {
    let mut run = RunState::new();
    run.restore_run_data(&saved(which));
    run
}

#[test]
fn a_save_of_the_old_game_read_and_written_holds_the_same_values() {
    for which in ["written", "after_a_loss"] {
        let file = saved(which);
        holds_what_was_saved(&loaded(which), &file);
        let checkpoint = file.get("checkpoint").expect("the fixture has one");
        let mut back = RunState::new();
        back.restore_run_data(checkpoint);
        holds_what_was_saved(&back, checkpoint);
    }
}

#[test]
fn a_day_lost_from_the_old_save_gives_back_what_the_old_game_did() {
    let file = saved("written");
    let mut run = loaded("written");
    run.restore_checkpoint(file.get("checkpoint"));
    assert!(run.finish_day(
        DayResult::LostCrying,
        None,
        &mut Vec::new(),
        &mut RunTrace::new()
    ));
    holds_what_was_saved(&run, &saved("after_a_loss"));
}

#[test]
fn every_part_gives_back_what_it_photographed() {
    let mut run = loaded("written");
    run.photograph();
    let photographed = run.run_data();
    let mut news = Vec::new();
    run.complete_resistance_step(9, true, &mut news);
    run.fail_resistance_step(8, &mut news);
    run.resistance_mut().record_the_sabotage();
    run.resistance_mut().pick_up_package();
    run.attempt_spend_mut()
        .consume_one_shot("spent_after_the_photograph");
    run.add_scar("scarred_after_the_photograph", Vec2 { x: 1.0, y: 2.0 });
    run.posters_mut().paste(Cell { x: 40, y: 41 }, 2, false, 1);
    run.posters_mut().count_a_tear();
    run.pelican_mut().count_a_draw();
    run.hints_mut().record_show("way_to_park", false);
    assert!(
        !same(&run.run_data(), &photographed),
        "the attempt spent something"
    );
    run.give_back();
    assert!(same(&run.run_data(), &photographed));
}

#[test]
fn a_save_missing_a_field_of_the_state_is_not_complete() {
    let run = loaded("written");
    let whole = run.run_data();
    let state = whole.get("state").expect("the run writes its state");
    assert!(run.snapshot_is_complete(state));
    let mut lacking = state.as_record().expect("a record").clone();
    lacking.erase(&"nerves".to_owned());
    assert!(!run.snapshot_is_complete(&Json::Record(lacking)));
}

#[test]
fn a_save_that_never_wrote_a_rider_loads_it_as_a_new_run_holds_it() {
    let file = saved("written");
    let mut old = file.as_record().expect("a record").clone();
    for key in ["pelican", "posters", "fenced_park", "escape_section"] {
        old.erase(&key.to_owned());
    }
    let mut run = loaded("written");
    run.restore_run_data(&Json::Record(old));
    assert_eq!(run.pelican().draws(), 0);
    assert!(run.posters().cells().is_empty());
    assert_eq!(run.facts().fenced_park(), Cell { x: -1, y: -1 });
    assert_eq!(run.facts().escape_section(), 0);
}

#[test]
fn a_task_tells_its_progress_and_a_pickup_only_itself() {
    let mut run = RunState::new();
    let mut news = Vec::new();
    run.complete_resistance_step(0, false, &mut news);
    run.complete_resistance_step(1, true, &mut news);
    run.complete_resistance_step(1, true, &mut news);
    run.fail_resistance_step(2, &mut news);
    run.fail_resistance_step(2, &mut news);
    assert_eq!(
        news,
        [
            RunNews::ResistanceStepCompleted(0),
            RunNews::ResistanceProgressChanged(1),
            RunNews::ResistanceStepCompleted(1),
            RunNews::ResistanceStepFailed(2),
        ]
    );
    assert!(run.has_joined_resistance());
}

#[test]
fn the_neighbor_is_taken_the_day_after_a_warning_she_did_not_bring() {
    let warning = rows::resistance_steps::warning_step().expect("day 10 has a warning");
    let mut run = RunState::new();
    run.header_mut()
        .set_day(rows::resistance_steps::NEIGHBOR_DAY);
    assert!(
        !run.neighbor_was_taken(),
        "not while the raid's day is under way"
    );
    run.header_mut()
        .set_day(rows::resistance_steps::NEIGHBOR_DAY + 2);
    assert!(run.neighbor_was_taken());
    run.complete_resistance_step(warning.index, false, &mut Vec::new());
    assert!(!run.neighbor_was_taken(), "a warned neighbor is not taken");
}

/// Two consumers of one day, and two days, draw their own rows; a day left out is the run's own.
#[test]
fn each_day_and_stream_draws_its_own_row() {
    let mut run = RunState::new();
    run.header_mut().use_seed(4242);
    run.header_mut().set_day(3);
    assert_eq!(run.day_rng(-1, "events"), run.day_rng(3, "events"));
    assert_ne!(run.day_rng(3, "events"), run.day_rng(3, "crowd"));
    assert_ne!(run.day_rng(3, "events"), run.day_rng(4, "events"));
    assert_ne!(run.run_rng("events"), run.day_rng(3, "events"));
}

#[test]
fn the_clocks_are_written_as_they_are_shown() {
    assert_eq!(RunState::format_clock(179.432), "2:59.432");
    assert_eq!(RunState::format_clock(321.5), "5:21.500");
    assert_eq!(RunState::format_clock_hundredths(179.43), "2:59.43");
    assert_eq!(
        RunState::format_clock_hundredths(59.999),
        "0:59.99",
        "never more than is left"
    );
    assert_eq!(RunState::format_clock_hundredths(0.0), "0:00.00");
    assert_eq!(RunState::format_clock_seconds(59.999), "0:59");
}

#[test]
fn a_fresh_run_on_a_seed_is_a_normal_run_on_day_one() {
    let mut run = loaded("written");
    run.restore_mode(true);
    run.start_run(7, &mut Vec::new());
    let father = run.header().parent_is_father();
    assert_eq!(run.header().run_seed(), 7);
    assert_eq!(
        (run.header().day(), run.header().nerves()),
        (1, tuning::STARTING_NERVES)
    );
    assert!(!run.in_hard_mode() && run.checkpoint().is_none());
    assert!(run.resistance().completed_steps().is_empty());
    run.start_run(7, &mut Vec::new());
    assert_eq!(
        run.header().parent_is_father(),
        father,
        "the same seed, the same parent"
    );
}

#[test]
fn a_run_written_as_a_result_reads_back_as_its_data() {
    let run = loaded("written");
    let value = run.to_json();
    let text = value
        .get("data")
        .and_then(Json::as_str)
        .expect("the text of the run");
    let back = Json::parse(text).expect("what was written is JSON");
    assert!(same(&back, &run.run_data()));
    assert!(same(
        &value,
        &record([("data", Json::Text(text.to_owned()))])
    ));
}

/// A run with something in every part that the save holds, the dawn's photograph and what came after it both.
fn spent() -> RunState {
    let mut run = RunState::new();
    run.start_run(4242, &mut Vec::new());
    run.header_mut().set_day(9);
    run.header_mut().set_nerves(2);
    run.header_mut().set_ending(Ending::Neutral);
    run.header_mut().set_play_ticks(900);
    run.resistance_mut().complete(1, true);
    run.attempt_spend_mut().consume_one_shot("street_fire");
    run.add_scar("fire", Vec2 { x: 16.0, y: 32.0 });
    run.settled_mut().remember(8, Cell { x: 3, y: 4 });
    run.facts_mut().set_escape_section(1);
    run.facts_mut()
        .record_completed_alley_tile(Cell { x: 5, y: 6 });
    run.facts_mut().remember_fenced_park(Cell { x: 7, y: 8 }, 2);
    run.facts_mut().set_last_day_seconds(61.5);
    run.facts_mut().note_a_reload_mid_day();
    run.posters_mut().paste(Cell { x: 9, y: 10 }, 1, false, 1);
    run.posters_mut().mark_pasted_through(9);
    run.posters_mut().count_a_tear();
    run.pelican_mut().count_a_draw();
    run.hints_mut().record_show("walk_wide", false);
    run.photograph();
    run.resistance_mut().fail(2);
    run.resistance_mut().record_the_sabotage();
    run.resistance_mut().pick_up_package();
    run.attempt_spend_mut().consume_one_shot("later");
    run.add_scar("crash", Vec2 { x: 48.0, y: 0.0 });
    run.posters_mut().paste(Cell { x: 11, y: 12 }, 2, false, -1);
    run.pelican_mut().count_a_draw();
    run.hints_mut().record_show("use_zebra", false);
    run
}

/// With its keys as they stand, since a run keeps the order its dictionaries came in.
fn through_a_file(data: &Json) -> Json {
    Json::parse(&data.write("", false)).expect("what was written is JSON")
}

#[test]
fn every_part_comes_back_from_a_save_as_it_was_written_over_any_run() {
    let run = spent();
    let data = through_a_file(&run.run_data());
    for mut onto in [RunState::new(), spent()] {
        onto.restore_run_data(&data);
        assert_eq!(onto, run);
    }
    let mut onto = spent();
    onto.restore_run_data(&record([]));
    let mut bare = RunState::new();
    bare.restore_run_data(&record([]));
    assert_eq!(onto, bare, "nothing of the run before stays");
}

#[test]
fn a_run_begun_over_a_spent_one_is_the_run_begun_new() {
    let mut over = spent();
    over.restore_mode(true);
    over.restore_checkpoint(Some(&record([("state", Json::Null)])));
    over.start_run(7, &mut Vec::new());
    let mut new = RunState::new();
    new.start_run(7, &mut Vec::new());
    assert_eq!(over, new);
}

/// A rider whose key holds something other than a record is left as a new run has it.
#[test]
fn a_rider_that_holds_no_record_is_left_bare() {
    let mut data = spent().run_data().as_record().expect("a record").clone();
    for key in ["posters", "pelican", "hints"] {
        data.insert(key.to_owned(), Json::Whole(5));
    }
    let mut run = spent();
    run.restore_run_data(&Json::Record(data));
    let new = RunState::new();
    assert_eq!(run.posters(), new.posters());
    assert_eq!(run.pelican(), new.pelican());
    assert_eq!(run.hints(), new.hints());
}

/// The old registry writes the facts, then each rider under its own key, then the state.
#[test]
fn the_parts_stand_in_the_order_the_old_game_writes_them() {
    let data = spent().run_data();
    let keys: Vec<&str> = data
        .as_record()
        .expect("a record")
        .keys()
        .map(String::as_str)
        .collect();
    assert_eq!(
        keys[keys.len() - 4..],
        ["posters", "pelican", "hints", "state"]
    );
    assert_eq!(keys[0], "escape_section");
}

#[test]
fn the_parent_is_the_father_when_the_runs_own_stream_draws_one() {
    let mut seen = [false, false];
    for seed in 0..40 {
        let mut run = RunState::new();
        run.start_run(seed, &mut Vec::new());
        let drawn = run.run_rng("player-presentation").randi_range(0, 1);
        assert_eq!(run.header().parent_is_father(), drawn == 1, "seed {seed}");
        seen[usize::from(run.header().parent_is_father())] = true;
    }
    assert_eq!(seen, [true, true]);
}

#[test]
fn a_stream_of_the_run_is_drawn_from_its_seed_and_name() {
    let mut run = RunState::new();
    run.header_mut().use_seed(4242);
    run.header_mut().set_day(3);
    assert_eq!(
        run.run_rng("bag"),
        Random::new(base::hash::hash_text("4242:run:bag"))
    );
}

#[test]
fn the_goal_reached_offers_the_sabotage_and_a_scar_keeps_its_day() {
    let mut run = RunState::new();
    run.resistance_mut()
        .set_progress(tuning::RESISTANCE_GOAL - 1);
    assert!(!run.sabotage_available());
    run.resistance_mut().set_progress(tuning::RESISTANCE_GOAL);
    assert!(run.sabotage_available());
    run.header_mut().set_day(5);
    run.add_scar("fire", Vec2 { x: 1.0, y: 1.0 });
    assert_eq!(run.attempt_spend().scars()[0].since_day, 5);
}

/// A time already run is rounded to the millisecond, and a countdown's hundredth that a float holds just short of
/// is not lost.
#[test]
fn the_clocks_round_as_the_old_ones_do() {
    assert_eq!(RunState::format_clock(1.9996), "0:02.000");
    assert_eq!(RunState::format_clock_hundredths(0.29), "0:00.29");
    assert_eq!(RunState::format_clock_seconds(125.0), "2:05");
}

#[test]
fn a_run_written_as_a_result_is_read_back_and_a_fault_is_named() {
    let run = loaded("written");
    let back = RunState::read_result(&run.to_json()).expect("the run is read");
    assert!(same(&back.run_data(), &run.run_data()));
    for (value, why) in [
        (record([]), "no text"),
        (record([("data", Json::Whole(1))]), "no text"),
    ] {
        let fault = RunState::read_result(&value).expect_err("a fault");
        assert_eq!((fault.at.as_str(), fault.why.as_str()), ("value.data", why));
    }
    let broken = record([("data", Json::Text("{".to_owned()))]);
    assert_eq!(
        RunState::read_result(&broken).expect_err("a fault").at,
        "value.data"
    );
}

#[test]
fn a_new_run_has_not_joined_the_resistance() {
    assert!(!RunState::new().has_joined_resistance());
}

/// A time just short of a minute is short of it in 64 bits, and a whole minute in 32.
#[test]
fn a_countdown_is_reckoned_in_64_bits() {
    assert_eq!(RunState::format_clock_hundredths(59.999_998_5), "0:59.99");
}
