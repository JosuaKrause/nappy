use super::Book;
use base::RunTrace;

fn opened() -> Book {
    let mut book = Book::default();
    book.open(true, "2026-08-26T22:39:25", "v1", &[]);
    book
}

#[test]
fn nothing_is_written_before_a_run_is_opened() {
    let mut book = Book::default();
    book.note("near", "a dog");
    book.begin_day((1, 1), (4242, 4242), 180.0, false);
    assert!(book.take_lines().is_empty());
}

#[test]
fn a_day_is_headed_and_its_lines_stand_in_the_old_columns() {
    let mut book = opened();
    book.begin_day((6, 2), (4242, 4243), 180.0, false);
    book.set_clock(14.64);
    book.note("near", "a dog");
    assert_eq!(
        book.take_lines(),
        [
            "nappy run log  2026-08-26T22:39:25  version v1",
            "",
            "day 6  act 2  run seed 4242  city seed 4243  length 180.0s",
            "  14.6  near     a dog",
        ]
    );
}

#[test]
fn the_clock_stops_with_the_day_and_a_second_attempt_is_counted() {
    let mut book = opened();
    book.begin_day((1, 1), (1, 1), 180.0, false);
    book.set_clock(3.0);
    book.end_day();
    book.set_clock(9.0);
    assert_eq!(book.clock(), 3.0);
    book.begin_day((1, 1), (1, 1), 180.0, false);
    assert_eq!((book.clock(), book.attempt()), (0.0, 2));
}

#[test]
fn a_new_run_counts_its_attempts_anew_and_a_rig_and_other_settings_say_so() {
    let mut book = opened();
    book.begin_day((1, 1), (1, 1), 180.0, false);
    let settings = ["block 10x13".to_owned(), "tile 32".to_owned()];
    book.open(false, "S", "v1", &settings);
    book.begin_day((1, 1), (1, 1), 180.0, false);
    assert_eq!(book.attempt(), 1);
    let lines = book.take_lines();
    assert!(
        lines.contains(&"nappy rig log  S  version v1".to_owned()),
        "{lines:?}"
    );
    assert!(
        lines.contains(&"settings  block 10x13  tile 32".to_owned()),
        "{lines:?}"
    );
}

fn said(book: &mut Book, notes: &[(&'static str, &str)]) -> Vec<String> {
    let mut trace = RunTrace::new();
    for &(kind, text) in notes {
        trace.note(kind, text.to_owned());
    }
    book.take_trace(&mut trace);
    let lines = book.take_lines();
    lines.iter().map(|line| line[17..].to_owned()).collect()
}

#[test]
fn what_the_parts_leave_on_the_trace_is_written_but_for_the_lines_this_log_does_not_hold() {
    let mut book = opened();
    book.take_lines();
    let notes = [
        ("turn", "doubled back 46°"),
        ("plan", "closed: crane h(3,6)"),
        ("plan", "hint shows left: turn_back 3"),
        ("cue", "thought bubble: use_zebra (show 1)"),
        ("cue", "thought bubble: use_zebra obsolete after 0.83 s"),
    ];
    assert_eq!(
        said(&mut book, &notes),
        ["closed: crane h(3,6)", "thought bubble: use_zebra (show 1)"]
    );
}

#[test]
fn a_mode_said_twice_is_written_once_a_run() {
    let normal = ("nerve", "normal mode: the last nerve goes back");
    let hard = ("nerve", "hard mode: the last nerve ends the run");
    let spent = ("nerve", "spent a nerve on day 1");
    let mut book = opened();
    book.take_lines();
    assert_eq!(said(&mut book, &[normal, normal]), [normal.1]);
    assert_eq!(said(&mut book, &[normal, spent, spent]), [spent.1, spent.1]);
    assert_eq!(said(&mut book, &[hard, normal]), [hard.1, normal.1]);
    // The same words of another kind are no mode, and a new run says its mode anew.
    assert_eq!(said(&mut book, &[("plan", normal.1)]), [normal.1]);
    book.open(true, "S", "v1", &[]);
    book.take_lines();
    assert_eq!(said(&mut book, &[normal]), [normal.1]);
}
