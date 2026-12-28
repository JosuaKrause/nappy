use super::Book;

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
