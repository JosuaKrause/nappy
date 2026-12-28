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

/// A store that counts how often it is asked, and gives up where it is asked without end.
struct Counting {
    kept: FakeStore,
    asked: std::cell::Cell<usize>,
}

impl Counting {
    fn with_the_index(text: &str) -> Self {
        let mut kept = FakeStore::default();
        kept.write(INDEX, text);
        Self {
            kept,
            asked: std::cell::Cell::new(0),
        }
    }

    fn ask(&self) {
        self.asked.set(self.asked.get() + 1);
        assert!(self.asked.get() < 10_000, "the store is asked without end");
    }
}

impl Store for Counting {
    fn read(&self, key: &str) -> Option<String> {
        self.ask();
        self.kept.read(key)
    }
    fn write(&mut self, key: &str, text: &str) {
        self.ask();
        self.kept.write(key, text);
    }
    fn delete(&mut self, key: &str) {
        self.ask();
        self.kept.delete(key);
    }
}

/// The index as it stands once a run has been kept in a store that held `text` as its index, and what the file holds.
fn kept_over(text: &str) -> (String, String) {
    let mut store = Counting::with_the_index(text);
    let mut run = Keeping::open(&store);
    run.keep(&mut store, &lines("one", 1));
    let file = run.file(&store);
    (store.read(INDEX).expect("an index"), file)
}

#[test]
fn a_line_of_more_parts_than_a_run_is_written_in_is_no_run() {
    assert_eq!(
        kept_over("1 4294967295 10\n"),
        ("1 1 4\n".into(), "one\n".into())
    );
    assert_eq!(kept_over("1 2 10\n").0, "1 1 4\n");
    assert_eq!(kept_over("1 0 10\n").0, "1 1 4\n");
    assert_eq!(kept_over("1 1 10\n").0, "1 1 10\n2 1 4\n");
    // A run of two parts' worth of characters may lie in up to five.
    let five = format!("1 5 {}\n", 2 * PART);
    assert_eq!(kept_over(&five).0, format!("{five}2 1 4\n"));
    assert_eq!(kept_over(&format!("1 6 {}\n", 2 * PART)).0, "1 1 4\n");
}

#[test]
fn a_line_of_a_length_no_run_has_is_no_run() {
    for length in [0, MOST + 1, usize::MAX] {
        assert_eq!(
            kept_over(&format!("1 1 {length}\n")).0,
            "1 1 4\n",
            "{length}"
        );
    }
    let whole = format!("1 1 {}\n", MOST - 4);
    assert_eq!(kept_over(&whole).0, format!("{whole}2 1 4\n"));
}

#[test]
fn of_more_runs_than_are_ever_kept_together_only_the_newest_are_read() {
    // Each run is one the page could have written, and there are far more of them than it keeps.
    let many: String = (1..=100_000).map(|at| format!("{at} 1 {MOST}\n")).collect();
    let (index, file) = kept_over(&many);
    // The newest fills the whole bound, so it goes for this run's one line.
    assert_eq!(index, "100001 1 4\n");
    assert_eq!(file, "one\n");
}

#[test]
fn a_bad_line_after_a_good_one_takes_nothing_of_it_with_it() {
    let text = format!("1 1 10\n2 1 {}\n", MOST + 1);
    assert_eq!(kept_over(&text).0, "1 1 10\n2 1 4\n");
}

#[test]
fn of_runs_too_many_to_keep_together_the_newest_count_first() {
    let text = format!("1 1 {}\n2 1 200\n3 1 50\n", MOST - 100);
    assert_eq!(kept_over(&text).0, "2 1 200\n3 1 50\n4 1 4\n");
}

#[test]
fn a_run_begun_beside_another_tabs_takes_no_number_that_is_taken() {
    let mut store = FakeStore::default();
    let mut here = Keeping::open(&store);
    here.keep(&mut store, &lines("here", 1));
    let mut there = Keeping::open(&store);
    there.keep(&mut store, &lines("there", 1));
    // The older run writes last, so the last of the index is not its highest number.
    here.keep(&mut store, &lines("here on", 1));
    let mut again = Keeping::open(&store);
    again.keep(&mut store, &lines("again", 1));
    assert_eq!(again.file(&store), "there\n\nhere\nhere on\n\nagain\n");
}
