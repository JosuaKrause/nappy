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
