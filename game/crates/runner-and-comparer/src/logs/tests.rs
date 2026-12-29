//! Two logs beside each other: which lines count, and which are named.

use super::{compare_logs, lines_of_both};

const OLD: &str = "\
== day 3 of seed 4242
   0.0  plan     regions: 4
   0.0  plan     two events
   0.0  nerve    normal mode: 3 nerves
   1.5  route    to calm
   2.0  cue      the horn of a car
   2.0  ahead    drew two tiles
   3.1  day      over";

fn of(lines: &[&str]) -> String {
    lines.join("\n")
}

#[test]
fn what_one_game_alone_says_does_not_count() {
    let said = [
        "   0.0  plan     two events",
        "   2.0  cue      the horn of a car",
        "   3.1  day      over",
    ];
    assert_eq!(lines_of_both(OLD), said);
    let new = of(&[
        said[0],
        "   0.0  page     drawn by the card",
        said[1],
        said[2],
    ]);
    let report = compare_logs(OLD, &new);
    assert!(report.is_the_same());
    assert_eq!(report.both, 3);
}

#[test]
fn a_line_said_later_is_named_from_both() {
    let new = of(&[
        "   0.0  plan     two events",
        "   2.1  cue      the horn of a car",
        "   3.1  day      over",
    ]);
    let report = compare_logs(OLD, &new);
    assert!(!report.is_the_same());
    assert_eq!(report.both, 2);
    assert_eq!(report.old_alone, ["   2.0  cue      the horn of a car"]);
    assert_eq!(report.new_alone, ["   2.1  cue      the horn of a car"]);
}

#[test]
fn a_line_too_few_or_too_many_leaves_the_others_beside_each_other() {
    let shorter = of(&["   0.0  plan     two events", "   3.1  day      over"]);
    let report = compare_logs(OLD, &shorter);
    assert_eq!((report.both, report.new_alone.len()), (2, 0));
    assert_eq!(report.old_alone, ["   2.0  cue      the horn of a car"]);
    let report = compare_logs(&shorter, OLD);
    assert_eq!((report.both, report.old_alone.len()), (2, 0));
    assert_eq!(report.new_alone, ["   2.0  cue      the horn of a car"]);
}

#[test]
fn two_lines_that_changed_places_are_a_difference() {
    let turned = of(&[
        "   2.0  cue      the horn of a car",
        "   0.0  plan     two events",
        "   3.1  day      over",
    ]);
    let report = compare_logs(OLD, &turned);
    assert_eq!(report.both, 2);
    assert_eq!((report.old_alone.len(), report.new_alone.len()), (1, 1));
}
