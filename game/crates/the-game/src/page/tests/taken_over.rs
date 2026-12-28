//! The page as it will stand once the new game has taken the old one's place: a run of the old game's is there to go on
//! with. The trial never does any of this (`kept.rs`). The saves beside this file (`old_save/`) are ones the old game
//! wrote, kept as they are: nothing here makes such a text, and the loader has to go on reading it.

use super::kept::*;
use super::*;
use rows::day_spec::Section;

/// Day 5 of a run, closed between two days, with all its nerves. The file fills every field, the escape's section too, which
/// a run on its fifth day is not in; [`IN_THE_ESCAPES_CITY`] is that file as it is.
fn between_days() -> String {
    let (is_in_it, is_not) = (r#""escape_section":2"#, r#""escape_section":0"#);
    assert!(IN_THE_ESCAPES_CITY.contains(is_in_it));
    IN_THE_ESCAPES_CITY.replace(is_in_it, is_not)
}
/// Closed between two walks, in the escape's city.
const IN_THE_ESCAPES_CITY: &str = include_str!("old_save/between-days.json");
/// Day 7, closed while it was walked, with all its nerves.
const DAY_UNDER_WAY: &str = include_str!("old_save/day-under-way.json");
/// A hard run on its last nerve, closed while a day was walked.
const HARD_LAST_NERVE: &str = include_str!("old_save/hard-last-nerve.json");

/// Where the released game keeps its run.
const RELEASED: &str = "nappy-game/save";

/// A browser in which the old game left `text` behind.
fn of_the_old_game(text: &str) -> Browser {
    let browser = Browser::default();
    let mut files = browser.old_game.borrow_mut();
    files.insert("save.json".to_owned(), text.to_owned());
    drop(files);
    browser
}

/// The released page at its own address, up to its title.
fn visit(browser: &Browser) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::open_switched(browser.clone(), "");
    to_the_title(&mut page, &mut desk);
    desk.show(&mut page, 1, 0.0, &[]);
    (page, desk)
}

fn released_save(browser: &Browser) -> Option<(RunState, bool)> {
    let text = browser.kept.borrow().get(RELEASED).cloned()?;
    let mut run = RunState::new();
    let resumed = saves_and_counts::read(&mut run, &text).expect("a save that is read");
    Some((run, resumed.day_under_way))
}

#[test]
fn a_run_left_behind_is_there_to_go_on_with() {
    let browser = of_the_old_game(&between_days());
    for _ in 0..2 {
        let (page, desk) = visit(&browser);
        assert_eq!(desk.asked_for, ["save.json"]);
        assert!(!asks_for_the_mode(&page));
        assert_eq!(stands(&page), (5, ALL));
        assert_eq!(play_of(&page).city().map.city_seed(), 3_465_896_529);
        assert!(browser.changes_of_the_save().is_empty(), "only looked at");
    }
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    let (run, is_under_way) = released_save(&browser).expect("she walks");
    assert!(is_under_way);
    assert_eq!(run.day(), 5);

    let (page, desk) = visit(&browser);
    assert!(desk.asked_for.is_empty(), "it has a run of its own");
    assert_eq!(stands(&page), (5, ALL - 1));
    assert_eq!(browser.old_game.borrow()["save.json"], between_days());
}

/// The nerve is charged once, however often the page is closed before she walks again.
#[test]
fn a_day_closed_before_the_switch_costs_one_nerve() {
    let browser = of_the_old_game(DAY_UNDER_WAY);
    for _ in 0..2 {
        let (page, _) = visit(&browser);
        assert_eq!(stands(&page), (7, ALL - 1));
        let (run, is_under_way) = released_save(&browser).expect("the dawn is written");
        assert!(!is_under_way);
        assert_eq!(run.header().nerves(), ALL - 1);
    }
}

/// The old file is nobody's to delete, and still says what it said: an ended run must not come back out of it.
#[test]
fn an_ended_run_does_not_come_back_out_of_the_old_save() {
    // Ended by the load itself, before the page has ever written a save.
    let browser = of_the_old_game(HARD_LAST_NERVE);
    let (mut page, mut desk) = visit(&browser);
    assert_eq!(released_save(&browser).map(|_| ()), None);
    desk.press(&mut page, Key::Space);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, "GAME OVER"));
    let (page, desk) = visit(&browser);
    assert!(desk.asked_for.is_empty());
    assert!(asks_for_the_mode(&page));
    assert_eq!(stands(&page), (1, ALL));

    // Thrown away after it was gone on with.
    let browser = of_the_old_game(&between_days());
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    desk.press(&mut page, Key::Escape);
    desk.press(&mut page, Key::Sign('R'));
    assert!(released_save(&browser).is_none());
    let (page, desk) = visit(&browser);
    assert!(desk.asked_for.is_empty());
    assert!(asks_for_the_mode(&page));
}

/// Where there is no old game, or what it left cannot be read, the page starts a new run all the same.
#[test]
fn a_browser_with_no_old_save_to_read_begins_a_new_run() {
    for browser in [Browser::default(), of_the_old_game(&between_days()[..300])] {
        let (page, desk) = visit(&browser);
        assert_eq!(desk.asked_for, ["save.json"]);
        assert!(asks_for_the_mode(&page));
        assert_eq!(stands(&page), (1, ALL));
        assert!(browser.changes_of_the_save().is_empty());
    }
}

/// The shell tells of a fault in the first picture, and the old save comes after it.
#[test]
fn a_fault_told_while_the_old_save_is_fetched_costs_no_nerve() {
    let browser = of_the_old_game(DAY_UNDER_WAY);
    let (mut page, mut desk) = Desk::open_switched(browser, "");
    desk.fault = Some(Fault {
        what: "it broke".to_owned(),
        place: String::new(),
        build: String::new(),
    });
    to_the_title(&mut page, &mut desk);
    assert_eq!(stands(&page), (7, ALL));
}

/// A game the old one closed in the escape's city opens there, at that section's own brief and at no cost.
#[test]
fn a_run_left_in_the_escape_goes_on_in_it() {
    let browser = of_the_old_game(IN_THE_ESCAPES_CITY);
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    let play = play_of(&page);
    assert_eq!(play.day().flow().spec().section_kind(), Section::City);
    assert_eq!(play.run().header().nerves(), ALL);
    let (run, is_under_way) = released_save(&browser).expect("she walks");
    assert!(!is_under_way, "a section costs nothing to leave");
    assert_eq!(run.facts().escape_section(), Section::City as i64);
}
