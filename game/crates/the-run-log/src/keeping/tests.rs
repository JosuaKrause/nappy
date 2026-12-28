use super::{INDEX, Keeping, MOST, PART};
use ports::{FakeStore, Store};

fn lines(text: &str, times: usize) -> Vec<String> {
    vec![text.to_owned(); times]
}

/// A store that drops whatever is written.
struct Deaf;

impl Store for Deaf {
    fn read(&self, _key: &str) -> Option<String> {
        None
    }
    fn write(&mut self, _key: &str, _text: &str) {}
    fn delete(&mut self, _key: &str) {}
}

#[test]
fn every_run_is_handed_out_oldest_first_and_this_one_last() {
    let mut store = FakeStore::default();
    let mut first = Keeping::open(&store);
    first.keep(&mut store, &lines("one", 1));
    first.keep(&mut store, &lines("two", 1));
    let mut second = Keeping::open(&store);
    second.keep(&mut store, &lines("three", 1));
    assert_eq!(second.file(&store), "one\ntwo\n\nthree\n");
}

#[test]
fn a_run_of_many_parts_is_whole_again() {
    let mut store = FakeStore::default();
    let mut run = Keeping::open(&store);
    let long = "x".repeat(PART / 3);
    let said: Vec<String> = (0..8).map(|at| format!("{at}{long}")).collect();
    for line in &said {
        run.keep(&mut store, std::slice::from_ref(line));
    }
    assert!(store.0.iter().all(|(_, text)| text.len() <= PART));
    let next = Keeping::open(&store);
    assert_eq!(next.file(&store), said.join("\n") + "\n\n");
}

#[test]
fn lines_written_together_across_a_part_are_all_in_the_store() {
    let mut store = FakeStore::default();
    let mut run = Keeping::open(&store);
    let said = lines(&"y".repeat(PART / 2), 5);
    run.keep(&mut store, &said);
    let next = Keeping::open(&store);
    assert_eq!(next.file(&store), said.join("\n") + "\n\n");
}

#[test]
fn the_oldest_run_goes_first_and_whole() {
    let mut store = FakeStore::default();
    let half = "z".repeat(MOST / 2 - 10);
    for head in ["a", "b", "c"] {
        let mut run = Keeping::open(&store);
        run.keep(&mut store, &[format!("{head}{half}")]);
    }
    let file = Keeping::open(&store).file(&store);
    assert!(!file.starts_with('a') && file.starts_with('b') && file.contains("\nc"));
    assert!(
        store
            .0
            .iter()
            .all(|(key, _)| !key.starts_with("nappy-log-1-"))
    );
}

#[test]
fn a_run_too_long_keeps_its_beginning_and_says_what_it_left_out() {
    let mut store = FakeStore::default();
    let mut run = Keeping::open(&store);
    run.keep(&mut store, &lines("first", 1));
    run.keep(&mut store, &["w".repeat(MOST), "last".to_owned()]);
    run.keep(&mut store, &lines("later", 1));
    assert_eq!(run.file(&store), "first\n3 lines more were left out\n");
}

#[test]
fn a_line_that_just_fits_is_kept() {
    let mut store = FakeStore::default();
    let mut run = Keeping::open(&store);
    let line = "w".repeat(MOST - 1);
    run.keep(&mut store, std::slice::from_ref(&line));
    assert_eq!(run.file(&store), line + "\n");
}

#[test]
fn a_line_that_does_not_fit_with_its_end_is_left_out() {
    let mut store = FakeStore::default();
    let mut run = Keeping::open(&store);
    run.keep(&mut store, &["w".repeat(MOST)]);
    assert_eq!(run.file(&store), "1 lines more were left out\n");
}

#[test]
fn the_logs_leave_the_browsers_room_to_the_saves() {
    // About five million characters are an address's, the old game's page's and the saves' among them.
    const { assert!(MOST * 5 <= 5_000_000) };
}

#[test]
fn a_page_that_keeps_nothing_still_hands_out_this_run() {
    let mut store = Deaf;
    let mut run = Keeping::open(&store);
    run.keep(&mut store, &lines("one", 2));
    assert_eq!(run.file(&store), "one\none\n");
}

#[test]
fn an_index_that_is_no_index_is_no_run() {
    let mut store = FakeStore::default();
    store.write(INDEX, "what\n7\n");
    let mut run = Keeping::open(&store);
    run.keep(&mut store, &lines("one", 1));
    assert_eq!(run.file(&store), "one\n");
}
