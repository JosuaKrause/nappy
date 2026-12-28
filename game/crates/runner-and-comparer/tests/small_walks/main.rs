//! The recorded walks of the old game that are checked in, `game/recordings/steps/small/`, played by the new one and
//! laid beside the recording. It stands here since it takes the whole game and the comparer: every part of a day has its
//! own suite, and this holds that they are all asked, in their order, once.
//!
//! **What the new game does not say or do yet is left out by its name**, and how far a walk is the same stands in one table
//! for each. A part that is written takes its lines out of them; a line that says less than before is a fault.
//!
//! She is put where the recording has her. **With the old machine's angles (`old-game-angles` beside `base`'s) a walk is the
//! old game's bits.** With the page's, as the check runs, the last digits of what some events and the baby are at come out
//! otherwise in some steps, as many in every run and on every machine; those have lines of their own.

use base::run_trace::is_left_out_of_the_log;
use runner_and_comparer::{
    Asked, Bounds, GROUPS, Game as _, MovedBy, NewGame, Report, WalkReader, compare, group_named,
    play,
};
use std::path::{Path, PathBuf};
use std::process::Command;

const HAS_THE_OLD_ANGLES: bool = cfg!(feature = "old-game-angles");

/// A group that is not the same to the last step: the first step in which it may differ, and in how many it may at most.
type Differs = (&'static str, u32, u32);

/// The groups the new game says nothing of.
const UNSAID: [&str; 4] = ["ground written", "drawn", "draws", "answers"];

fn small(name: &str) -> PathBuf {
    let game = Path::new(env!("CARGO_MANIFEST_DIR")).ancestors().nth(2);
    let game = game.expect("the crate stands in the workspace");
    game.join("recordings/steps/small").join(name)
}

/// A file as it was recorded. It lies there packed by gzip, which every machine the check runs on has.
fn recorded(name: &str) -> Vec<u8> {
    let packed = small(&format!("{name}.gz"));
    let out = Command::new("gzip").arg("-dc").arg(&packed).output();
    let out = out.expect("gzip is there");
    assert!(out.status.success(), "{}", packed.display());
    out.stdout
}

/// Holds the lines of the walk's log to the old game's, without the kinds that one alone has: those the new log leaves out,
/// and what its route rig and its scenery drawn late say. The heads are laid out otherwise by the recorder.
fn the_log_is_the_same(name: &str, new: &[String]) {
    let old = String::from_utf8(recorded(&format!("{name}.log"))).expect("a text");
    let said = |line: &str| {
        let (kind, text) = line.get(8..)?.split_once(' ')?;
        let is_one = line.get(6..8) == Some("  ") && line[..6].trim().parse::<f64>().is_ok();
        let is_the_mode = kind == "nerve" && text.contains("normal mode: ");
        let is_left_out = is_left_out_of_the_log(kind, text.trim_start())
            || is_the_mode
            || matches!(kind, "route" | "ahead" | "page");
        (is_one && !is_left_out).then(|| line.to_owned())
    };
    let old: Vec<String> = old.lines().filter_map(said).collect();
    let new: Vec<String> = new.iter().filter_map(|line| said(line)).collect();
    assert!(old.len() > 30, "{}", old.len());
    for (old, new) in old.iter().zip(&new) {
        assert_eq!(old, new);
    }
    assert_eq!(old.len(), new.len());
}

/// The walk of this name, played and compared in every group that is said.
fn played(name: &str) -> Report {
    let old = recorded(&format!("{name}.walk"));
    let mut game = NewGame::default();
    let mut new = Vec::new();
    let mut walk = WalkReader::open("old", &old[..]).expect("a walk");
    play(&mut walk, &mut game, MovedBy::Places, Vec::new(), &mut new).expect("it is played");
    the_log_is_the_same(name, &game.log());
    let asked = Asked {
        bounds: Bounds::default(),
        before: 0,
        groups: (0..GROUPS.len())
            .filter(|group| !UNSAID.contains(&GROUPS[*group].name))
            .collect(),
    };
    let mut old = WalkReader::open("old", &old[..]).expect("a walk");
    let mut new = WalkReader::open("new", &new[..]).expect("a walk");
    let report = compare(&mut old, &mut new, &asked).expect("both are of one walk");
    assert_eq!(report.steps, (report.walk, report.walk));
    report
}

/// Holds `report` to `but_for`, or, with the page's angles, for the groups that `by_the_page` names to that.
fn is_the_same(report: &Report, but_for: &[Differs], by_the_page: &[Differs]) {
    let by_the_page = if HAS_THE_OLD_ANGLES { &[] } else { by_the_page };
    let named = |name: &str| group_named(name).expect("a group");
    for tally in &report.tallies {
        let name = GROUPS[tally.group].name;
        let mut lines = by_the_page.iter().chain(but_for);
        let line = lines.find(|(group, ..)| named(group) == tally.group);
        let (from, most) = line.map_or((u32::MAX, 0), |(_, from, most)| (*from, *most));
        let first = tally.first.unwrap_or(u32::MAX);
        assert!(
            first >= from && tally.differ <= most,
            "\"{name}\" differs in {} steps, the first is {first}",
            tally.differ
        );
    }
}

/// Lead by the lesson's route to the park and home, 1,201 steps. Left: that her place is noted in the step in which she is put
/// down from her door.
#[test]
fn the_first_day_is_the_old_games_to_its_last_step() {
    let report = played("day-01");
    is_the_same(&report, &[("given", 18, 2)], &[("events", 6, 91)]);
    // As many of them in every step all the same.
    let events = group_named("events").expect("a group");
    let events = report.tallies.iter().find(|tally| tally.group == events);
    assert_eq!(events.expect("it is compared").counts_differ, 0);
}

/// She reads the mark, goes to the man its note is for, is run after for it, and comes to the park: 525 steps, the task and
/// all that follows of it among them.
#[test]
fn the_sixth_day_is_the_old_games_with_its_task_done() {
    let report = played("day-06");
    is_the_same(&report, &[], &[("events", 6, 102), ("baby", 389, 91)]);
}

/// She is looked into at a hut, reads the mark and warns the neighbor on his way home, who runs from where she stood when
/// the events looked last: 1,250 steps, the first of his run among them. Left: the hut's orders, which are carried out at
/// once here and listed by the old recorder, as on the recorded ninth day.
#[test]
fn the_tenth_day_is_the_old_games_while_the_neighbor_runs() {
    let report = played("day-10");
    let the_hut = [
        ("given", 148, 2),
        ("orders to her", 148, 2),
        ("told", 148, 2),
    ];
    is_the_same(&report, &the_hut, &[("events", 6, 93), ("baby", 1116, 1)]);
}
