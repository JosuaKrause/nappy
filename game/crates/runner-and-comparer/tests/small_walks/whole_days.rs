//! The small set of the whole days, `game/recordings/whole-days/small/`: days that are lost, the morning after one, and the
//! steps in which two faults were found that no part's own rule had seen. `small.tsv` beside them says what each is for.

use super::*;
use base::Json;

/// A day walked to its end: its log and the run it leaves are the old game's too.
fn to_its_end(name: &str) -> Report {
    let mut game = NewGame::default();
    let report = played_with(&mut game, OF_THE_WHOLE_DAYS, name);
    the_log_is_the_same(OF_THE_WHOLE_DAYS, name, &game.log());
    let old = recorded(OF_THE_WHOLE_DAYS, &format!("{name}.run"));
    let old = Json::parse(&String::from_utf8(old).expect("a text")).expect("a save");
    let new = Json::parse(&game.run_left()).expect("a save");
    let Json::Record(old) = &old else {
        panic!("a save is a record");
    };
    assert!(old.len() > 10, "{}", old.len());
    for (key, value) in old.iter() {
        assert_eq!(new.get(key), Some(value), "{name}: {key}");
    }
    report
}

fn cut_short(name: &str) -> Report {
    played_with(&mut NewGame::default(), OF_THE_WHOLE_DAYS, name)
}

/// What is laid on her way home, 1,250 steps: a man who shouts stands across the street from her.
#[test]
fn what_is_laid_on_her_way_is_put_where_the_old_game_puts_it() {
    is_the_same(&cut_short("4242-day-06"), &[], &[("events", 6, 151)]);
}

/// The guard of the day's task is put down as she reads its mark, where a heap of garbage lies in one of his places.
#[test]
fn the_guard_of_the_task_stands_where_the_old_games_does() {
    is_the_same(&cut_short("11-day-13"), &[], &[("events", 6, 56)]);
}

/// Left: that her place is noted in the last step before she is put down at her door.
#[test]
fn a_day_lost_to_the_clock_leaves_the_run_the_old_game_leaves() {
    let report = to_its_end("lost-to-the-clock");
    is_the_same(&report, &[("given", 648, 1)], &[("events", 6, 51)]);
}

/// Behind her door, which opens while the city goes on, and out of it. Left: the three orders of the door.
#[test]
fn the_morning_after_a_loss_is_the_old_games() {
    let report = cut_short("lost-to-the-clock-next-morning");
    is_the_same(&report, &[("orders to her", 1, 1)], &[("events", 18, 31)]);
}

#[test]
fn a_guard_who_takes_her_ends_the_day_as_in_the_old_game() {
    let report = to_its_end("lost-to-a-roadblock");
    is_the_same(&report, &[], &[("events", 6, 31), ("baby", 313, 1)]);
}

/// Left: what a hut on her way orders and tells, as on the recorded tenth day.
#[test]
fn a_cry_ends_the_day_as_in_the_old_game() {
    let the_hut = [
        ("given", 148, 2),
        ("orders to her", 148, 1),
        ("told", 148, 1),
    ];
    is_the_same(
        &to_its_end("lost-to-a-cry"),
        &the_hut,
        &[("events", 21, 14)],
    );
}
