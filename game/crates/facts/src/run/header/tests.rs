//! The parts that hold the run's head, its facts and where she settled, through the save and back.

use super::*;
use crate::record::record;

fn through_a_file(data: &Json) -> Json {
    Json::parse(&data.write("", true)).expect("what was written is JSON")
}

#[test]
fn the_head_of_a_run_survives_the_save() {
    let mut header = RunHeader::new();
    header.use_seed(20_261_025);
    header.set_parent_is_father(true);
    header.set_day(6);
    header.set_nerves(2);
    header.set_ending(Ending::Neutral);
    header.set_play_ticks(9645);
    let mut loaded = RunHeader::new();
    loaded.restore(&through_a_file(&header.to_data()));
    assert_eq!(loaded, header);
}

/// The save holds seconds, so any saved time loads back to the nearest step of thirty a second.
#[test]
fn the_time_played_is_saved_in_seconds_and_loads_to_the_nearest_step() {
    let mut header = RunHeader::new();
    header.set_play_ticks(9645);
    assert_eq!(header.play_seconds(), 321.5);
    let saved = record([("play_seconds", Json::Number(0.049))]);
    header.restore(&saved);
    assert_eq!(header.play_ticks(), 1);
}

#[test]
fn the_facts_beside_the_state_survive_the_save_and_an_old_one_has_none() {
    let mut facts = RunFacts::new();
    facts.set_escape_section(2);
    facts.record_completed_alley_tile(Cell { x: 77, y: 78 });
    facts.record_completed_alley_tile(Cell { x: 77, y: 78 });
    facts.remember_fenced_park(Cell { x: 2, y: 3 }, 2);
    facts.remember_fenced_park(Cell { x: 4, y: 4 }, 3);
    facts.set_last_day_seconds(123.25);
    facts.note_a_reload_mid_day();
    assert_eq!(
        facts.completed_resistance_alley_tiles(),
        [Cell { x: 77, y: 78 }]
    );
    assert_eq!(
        (facts.fenced_park(), facts.fenced_park_act()),
        (Cell { x: 2, y: 3 }, 2),
        "the first park chosen is the one the run keeps"
    );
    let mut loaded = RunFacts::new();
    loaded.restore(&through_a_file(&facts.to_data()));
    assert_eq!(loaded, facts);
    loaded.restore(&record([]));
    assert_eq!(
        loaded,
        RunFacts::new(),
        "a save that never wrote them has none"
    );
}

#[test]
fn where_she_settled_is_written_once_a_day_and_survives_the_save() {
    let mut settled = SettledState::new();
    assert!(settled.remember(5, Cell { x: 7, y: 8 }));
    assert!(!settled.remember(5, Cell { x: 1, y: 1 }));
    assert!(settled.remember(2, Cell { x: 3, y: 3 }));
    let mut loaded = SettledState::new();
    loaded.restore(&through_a_file(&settled.to_data()));
    assert_eq!(
        loaded, settled,
        "the days keep the order they were written in"
    );
    loaded.forget(5);
    assert_eq!(loaded.block_on(5), None);
    assert_eq!(loaded.block_on(2), Some(Cell { x: 3, y: 3 }));
}

#[test]
fn a_reset_head_is_a_new_day_one_with_the_same_seed_and_parent() {
    let mut header = RunHeader::new();
    header.use_seed(77);
    header.set_parent_is_father(true);
    header.set_day(9);
    header.set_nerves(1);
    header.set_ending(Ending::Good);
    header.set_play_ticks(500);
    header.reset();
    let mut expected = RunHeader::new();
    expected.use_seed(77);
    expected.set_parent_is_father(true);
    assert_eq!(header, expected);
}

#[test]
fn a_save_without_the_heads_keys_reads_as_a_new_run() {
    let mut header = RunHeader::new();
    header.use_seed(77);
    header.set_parent_is_father(true);
    header.set_day(9);
    header.set_nerves(1);
    header.set_ending(Ending::Good);
    header.set_play_ticks(500);
    header.restore(&record([]));
    assert_eq!(header, RunHeader::new());
}

#[test]
fn every_ending_keeps_its_number_in_the_save() {
    for (ending, number) in [
        (Ending::None, 0),
        (Ending::Bad, 1),
        (Ending::Neutral, 2),
        (Ending::Good, 3),
    ] {
        let mut header = RunHeader::new();
        header.set_ending(ending);
        assert_eq!(header.to_data().get("ending"), Some(&Json::Whole(number)));
        let mut loaded = RunHeader::new();
        loaded.restore(&through_a_file(&header.to_data()));
        assert_eq!(loaded.ending(), ending);
    }
    let mut header = RunHeader::new();
    header.set_ending(Ending::Good);
    header.restore(&record([("ending", Json::Whole(4))]));
    assert_eq!(header.ending(), Ending::None, "a number no ending has");
}

#[test]
fn a_time_between_two_steps_loads_to_the_nearer() {
    let mut header = RunHeader::new();
    // 0.06 s is 1.8 steps of thirty a second.
    header.restore(&record([("play_seconds", Json::Number(0.06))]));
    assert_eq!(header.play_ticks(), 2);
}

/// `roundi()` goes away from zero at a half: 0.75 s is 22.5 steps of thirty a second.
#[test]
fn a_time_half_way_between_two_steps_loads_to_the_later() {
    let mut header = RunHeader::new();
    header.restore(&record([("play_seconds", Json::Number(0.75))]));
    assert_eq!(header.play_ticks(), 23);
}

/// A player's save names these two so, and a round trip through `to_data()` cannot see a name change.
#[test]
fn the_last_days_length_and_the_short_total_have_their_names_in_a_save() {
    let saved = Json::parse(r#"{"last_day_seconds":123.25,"reloaded_mid_day":true}"#)
        .expect("the text is JSON");
    let mut facts = RunFacts::new();
    facts.restore(&saved);
    assert_eq!(facts.last_day_seconds(), 123.25);
    assert!(facts.total_time_is_short());
    let written = facts.to_data();
    assert_eq!(written.get("last_day_seconds"), Some(&Json::Number(123.25)));
    assert_eq!(written.get("reloaded_mid_day"), Some(&Json::Bool(true)));
}

#[test]
fn a_park_in_column_zero_is_kept_and_not_replaced() {
    let mut facts = RunFacts::new();
    facts.remember_fenced_park(Cell { x: 0, y: 4 }, 2);
    facts.remember_fenced_park(Cell { x: 5, y: 5 }, 3);
    assert_eq!(
        (facts.fenced_park(), facts.fenced_park_act()),
        (Cell { x: 0, y: 4 }, 2)
    );
}

#[test]
fn a_park_is_only_kept_where_it_is_one() {
    let mut facts = RunFacts::new();
    facts.remember_fenced_park(Cell { x: -1, y: 4 }, 3);
    assert_eq!(facts.fenced_park_act(), 0, "no park, no act");
    facts.restore(&record([("fenced_park", record([("x", Json::Whole(5))]))]));
    assert_eq!(facts.fenced_park(), Cell { x: 5, y: -1 });
    facts.restore(&record([("fenced_park", record([("y", Json::Whole(5))]))]));
    assert_eq!(facts.fenced_park(), Cell { x: -1, y: 5 });
}

#[test]
fn a_new_runs_facts_have_no_day_ended_and_a_reset_one_is_new() {
    assert!(RunFacts::new().last_day_seconds() < 0.0);
    let mut facts = RunFacts::new();
    facts.set_last_day_seconds(10.0);
    facts.note_a_reload_mid_day();
    facts.reset();
    assert_eq!(facts, RunFacts::new());
}

#[test]
fn a_reset_forgets_where_she_settled() {
    let mut settled = SettledState::new();
    settled.remember(1, Cell { x: 2, y: 2 });
    settled.reset();
    assert_eq!(settled, SettledState::new());
}

#[test]
fn a_tick_counted_is_one_and_its_seconds_are_reckoned_in_64_bits() {
    let mut header = RunHeader::new();
    header.count_a_play_tick();
    assert_eq!(header.play_ticks(), 1);
    assert_eq!(header.play_seconds(), 1.0 / 30.0);
}
