//! Runs that the old game's own page saved in a browser and that this page goes on with, held to what the old page itself
//! made of each when it was opened again (`game/recordings/shell/old-runs.json`; `game/recordings/README.md` says how they
//! were made). What a player meets of it stands in `taken_over.rs`.

use super::kept::to_the_title;
use super::*;
use base::Json;

/// The run called `name`: the text of its save.
fn of_the_old_page(name: &str) -> String {
    let runs = crate::tried::read("../recordings/shell/old-runs.json");
    let runs = Json::parse(&runs).expect("the recording is JSON");
    let save = runs.get(name).and_then(|run| run.get("save"));
    let save = save.and_then(Json::as_str);
    save.expect("a run of that name").to_owned()
}

/// A save as it is compared: all of it but the name of the build that wrote it.
fn but_for_the_build(text: &str) -> String {
    let Ok(Json::Record(mut save)) = Json::parse(text) else {
        panic!("a save is a record");
    };
    save.erase(&"build".to_owned());
    Json::Record(save).write("", true)
}

/// The candidate's page, up to its title, in a browser the old candidate left `text` in, and what it kept by then.
fn goes_on_with(text: &str) -> (Page, Option<String>) {
    let browser = Browser::default();
    let mut files = browser.old_game.borrow_mut();
    files.insert("save-rc.json".to_owned(), text.to_owned());
    drop(files);
    let channel = BuildInfo::RELEASE_CANDIDATE;
    let (mut page, mut desk) = Desk::open_published(browser.clone(), "", channel, true);
    to_the_title(&mut page, &mut desk);
    let kept = browser.kept.borrow().get("nappy-game/save-rc").cloned();
    (page, kept)
}

/// The day, the nerves, the tasks, who walks, the mode, the city's seed, the checkpoint and all the rest of the save.
#[test]
fn a_run_of_the_old_page_is_the_same_run_here() {
    for (closed, gone_on, day) in [
        ("firstDay", "firstDayGoneOn", 1),
        ("late", "lateGoneOn", 10),
        ("lateHard", "lateHardGoneOn", 10),
    ] {
        let (page, kept) = goes_on_with(&of_the_old_page(closed));
        let kept = kept.expect("a day closed as it was walked is written again at its dawn");
        let old = of_the_old_page(gone_on);
        assert_eq!(
            but_for_the_build(&kept),
            but_for_the_build(&old),
            "{closed}"
        );
        assert_eq!(play_of(&page).run().day(), day);
    }
}

/// The front address is at a release whose cities are not built here.
#[test]
fn a_run_of_the_release_before_begins_anew() {
    let (page, kept) = goes_on_with(&of_the_old_page("released"));
    assert_eq!(kept, None);
    assert_eq!(play_of(&page).run().day(), 1);
    assert!(is_said(&page, rows::texts::TITLE_HARD_MODE), "a new run");
}

/// The sheets of every street are on their way while the city is made, after the wait for the old run too.
#[test]
fn the_first_sheets_are_asked_for_as_the_old_run_comes() {
    let browser = Browser::default();
    let mut files = browser.old_game.borrow_mut();
    files.insert("save-rc.json".to_owned(), of_the_old_page("late"));
    drop(files);
    let channel = BuildInfo::RELEASE_CANDIDATE;
    let (mut page, mut desk) = Desk::open_published(browser, "", channel, true);
    desk.show(&mut page, 0, 0.0, &[]);
    assert!(matches!(page.stage, Some(Stage::Asking(..))));
    assert!(desk.sheets.needed.is_empty(), "nobody knows who walks");
    while matches!(page.stage, Some(Stage::Asking(..))) {
        desk.show(&mut page, 0, 0.0, &[]);
    }
    let asked = desk.sheets_needed(&page);
    for name in FIRST_SHEETS.iter().chain(&[page.parent]) {
        assert!(asked.iter().any(|one| one == name), "{name}");
    }
}
