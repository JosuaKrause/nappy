//! The small set of the whole days, `game/recordings/whole-days/small/`: days that are lost, the morning after one, and the
//! steps in which two faults were found that no part's own rule had seen. `small.tsv` beside them says what each is for.

use super::*;
use base::Json;

/// A day walked to its end: its log and the run it leaves are the old game's too.
fn to_its_end(name: &str) -> Report {
    to_its_end_by(&mut NewGame::default(), name)
}

fn to_its_end_by(game: &mut NewGame, name: &str) -> Report {
    let report = played_with(game, OF_THE_WHOLE_DAYS, name);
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

/// A walk of the escape, whose plans are held too: all that is planned and shut as each section begins and ends.
fn of_the_escape(name: &str) -> Report {
    let mut game = NewGame::default();
    let report = to_its_end_by(&mut game, name);
    let old = recorded(OF_THE_WHOLE_DAYS, &format!("{name}.plans"));
    let old = String::from_utf8(old).expect("a text");
    let new = game.plans();
    assert_eq!(old.lines().count(), new.len(), "{name}");
    for (old, new) in old.lines().zip(new) {
        assert_eq!(old, new, "{name}");
    }
    report
}

fn cut_short(name: &str) -> Report {
    played_with(&mut NewGame::default(), OF_THE_WHOLE_DAYS, name)
}

/// Lead by the lesson's route to the park and home, 1,201 steps. Left: that her place is noted in the step in which she is put
/// down from her door; who makes room for the mouse, which waits elsewhere, and what is told of it.
#[test]
fn the_first_day_is_the_old_games_to_its_last_step() {
    let mut game = NewGame::default();
    let report = played_with(&mut game, OF_THE_WHOLE_DAYS, "4242-day-01");
    the_log_is_the_same(OF_THE_WHOLE_DAYS, "4242-day-01", &game.log());
    let but_for = [
        ("given", 18, 2),
        ("walkers", 214, 988),
        ("told", 227, 2),
        ("cars", 1066, 6),
    ];
    is_the_same(&report, &but_for, &[("events", 6, 91)]);
    // As many of them in every step all the same.
    let events = group_named("events").expect("a group");
    let events = report.tallies.iter().find(|tally| tally.group == events);
    assert_eq!(events.expect("it is compared").counts_differ, 0);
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
    is_the_same(
        &report,
        &[("given", 648, 1), ("cars", 78, 261)],
        &[("events", 6, 51)],
    );
}

/// Behind her door, which opens while the city goes on, and out of it. Left: the three orders of the door.
#[test]
fn the_morning_after_a_loss_is_the_old_games() {
    let report = cut_short("lost-to-the-clock-next-morning");
    let after_the_mouse = [("walkers", 225, 152), ("told", 146, 2)];
    // The neighbor on his way to work is there until she does not see him, and no longer for six seconds alone.
    let he_goes_on = ("events", 145, 64);
    let but_for = [
        &[("orders to her", 1, 1), ("cars", 37, 364), he_goes_on],
        &after_the_mouse[..],
    ]
    .concat();
    is_the_same(&report, &but_for, &[("events", 18, 90)]);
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

/// She is on her way down as the clock of the section runs out, and tries it once more. Left: that nothing was given in the
/// steps in which it ends.
#[test]
fn a_lost_section_of_the_escape_is_tried_again_as_in_the_old_game() {
    let by_the_page = [("baby", 147, 92), ("events", 23, 38)];
    let report = of_the_escape("escape-lost-in-the-building");
    is_the_same(&report, &[("given", 361, 2)], &by_the_page);
}

/// Through the rooms on fire and the dark city to the last screen. Left: that she is let go in the last step.
#[test]
fn the_escape_over_the_bridge_is_the_old_games() {
    let let_go = [("given", 2082, 1), ("her", 2082, 1)];
    is_the_same(
        &of_the_escape("escape-by-the-bridge"),
        &let_go,
        &[("events", 23, 35)],
    );
}

/// The run fourteen days have left, all its tasks done: what it has pasted, burnt and tagged stands in the dark city, and the
/// last screen ends a run and not a walk by a flag. Left: that she is let go in the last step.
#[test]
fn the_escape_at_the_end_of_a_run_is_the_old_games() {
    let let_go = [("given", 4554, 1), ("her", 4554, 1)];
    is_the_same(
        &of_the_escape("escape-by-the-tunnel-on-the-run"),
        &let_go,
        &[("events", 23, 35)],
    );
}
