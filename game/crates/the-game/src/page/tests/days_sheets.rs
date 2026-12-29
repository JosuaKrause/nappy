//! A day's pictures are asked for before it is walked, held over to the days after it, and waited for by the press that
//! begins it. What a day asks for is `play/days_sheets.rs`'s own suite; the recorded city there and the one the page makes
//! of its seed stand a crane in a street on the same days.

use super::kept::{a_run, closed_with, to_the_title};
use super::*;
use saves_and_counts::Walk;

/// The sheet of the hanging load of the crane that shuts a street, which stands on day 5 and not on day 4.
const CRANE: &str = "crane_load";
/// One that every day asks for and no first picture of these tests shows.
const UNSEEN: &str = "vehicle_riot_van";

/// The day is won at once: she is at her door with a sleeping baby.
const WON_AT_ONCE: &str = "day=4&meters=100,0";

fn is_needed(desk: &Desk, page: &Page, sheet: &str) -> bool {
    desk.sheets_needed(page).iter().any(|name| name == sheet)
}

fn sentence(desk: &Desk) -> Option<String> {
    desk.loading.sentence()
}

/// Day 4 walked to its evening's screen.
fn at_the_evening() -> (Page, Desk) {
    let (mut page, mut desk) = Desk::walked(WON_AT_ONCE, WIDE, false);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    (page, desk)
}

/// The next day's pictures are asked for while the screen before it stands, with nothing pressed.
#[test]
fn the_next_days_sheets_are_asked_for_behind_the_screen_before_it() {
    let (mut page, mut desk) = at_the_evening();
    assert!(!is_needed(&desk, &page, CRANE), "day 4 has no crane");
    desk.until(&mut page, 600, |page| {
        play_of(page).day_to_walk().day_number() == 5
    });
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_needed(&desk, &page, CRANE));
    assert_eq!(play_of(&page).run().day(), 5);
    assert_eq!(page.front.stands(), Stands::Summary);
}

/// The press that leaves the screen waits for the day's pictures, and not for one that did not come.
#[test]
fn a_press_that_begins_a_day_waits_for_its_sheets() {
    let (mut page, mut desk) = at_the_evening();
    desk.sheets.ready = (0, 9);
    // Pressed at once: the day is dawned in the same picture, and its sheets are known.
    desk.press(&mut page, Key::Space);
    assert!(is_needed(&desk, &page, CRANE));
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(page.front.stands(), Stands::Summary);
    assert_eq!(
        sentence(&desk).as_deref(),
        Some("Loading the pictures, 0 of 9")
    );

    // One of the nine never comes: the day begins with the other eight.
    (desk.sheets.ready, desk.sheets.missing) = ((7, 9), 1);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(page.front.stands(), Stands::Summary);
    desk.sheets.ready = (8, 9);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(page.front.stands(), Stands::Nothing);
    assert_eq!(sentence(&desk), None);
}

/// What the day after needs too is named at every picture from one walk to the next, so that the browser never lets it go.
#[test]
fn a_sheet_of_two_days_is_named_in_every_picture_between_them() {
    let (mut page, mut desk) = Desk::walked(WON_AT_ONCE, WIDE, false);
    desk.show(&mut page, 1, 0.0, &[]);
    let of_the_day = |page: &Page, desk: &Desk| -> BTreeSet<String> {
        desk.sheets_needed(page).into_iter().collect()
    };
    let first = of_the_day(&page, &desk);
    let from = desk.sheets.named.len();
    let began = desk.now;
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    desk.until(&mut page, 600, |page| {
        play_of(page).day_to_walk().day_number() == 5
    });
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 300, is_walked);
    let both: BTreeSet<String> = &first & &of_the_day(&page, &desk);
    assert!(both.contains(UNSEEN), "{both:?}");

    let mut pictures: BTreeMap<u64, BTreeSet<String>> = BTreeMap::new();
    for (sheets, at) in &desk.sheets.named[from..] {
        let named = names(&page, sheets);
        pictures.entry(at.to_bits()).or_default().extend(named);
    }
    let shown = ((desk.now - began) / 20.0).round() as usize;
    assert!(pictures.len() >= shown, "{} of {shown}", pictures.len());
    for (at, named) in &pictures {
        let let_go: Vec<&String> = both.difference(named).collect();
        assert!(let_go.is_empty(), "at {}: {let_go:?}", f64::from_bits(*at));
    }
}

/// The page's own start waits for nothing the first picture does not show; the title is left once the first day's pictures
/// are there.
#[test]
fn the_title_is_left_once_the_first_days_sheets_are_here() {
    let (mut page, mut desk) = Desk::open_at(table(), "day=5", WIDE, false);
    while !matches!(page.stage, Some(Stage::Waiting(_))) {
        assert!(desk.picture < 1000, "no city comes");
        desk.show(&mut page, 0, 0.0, &[]);
    }
    assert!(!is_needed(&desk, &page, CRANE) && !is_needed(&desk, &page, UNSEEN));
    desk.show(&mut page, 0, 0.0, &[]);
    assert!(is_needed(&desk, &page, CRANE) && is_needed(&desk, &page, UNSEEN));

    desk.sheets.ready = (0, 9);
    desk.press(&mut page, Key::Space);
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(page.front.stands(), Stands::Title);
    assert_eq!(
        sentence(&desk).as_deref(),
        Some("Loading the pictures, 0 of 9")
    );
    desk.sheets.ready = (9, 9);
    desk.until(&mut page, 90, |page| page.front.stands() != Stands::Title);
    assert_eq!(sentence(&desk), None);
}

/// A saved run's title opens its brief at once, which needs no more than is in view; the press that leaves the brief
/// begins the day, and waits.
#[test]
fn a_saved_runs_brief_opens_at_once_and_is_left_once_the_sheets_are_here() {
    let browser = closed_with(&a_run(5, 2, false), Walk::Nothing);
    let (mut page, mut desk) = Desk::open_in(browser, table(), "", WIDE, false);
    to_the_title(&mut page, &mut desk);
    desk.sheets.ready = (0, 9);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Summary);
    desk.press(&mut page, Key::Space);
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(page.front.stands(), Stands::Summary);
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(page.front.stands(), Stands::Nothing);
}

/// A city made anew under an open page stands behind a screen that has been left: nothing of it is drawn before its whole
/// day has come, and what the last city needed is never let go of meanwhile.
#[test]
fn a_city_made_anew_waits_for_its_whole_day() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    desk.press(&mut page, Key::Escape);
    desk.sheets.ready = (0, 9);
    let asked = desk.sheets.needed.len();
    desk.show(&mut page, 1, 0.0, &[key(Key::Sign('R'), true)]);
    for _ in 0..200 {
        desk.show(&mut page, 0, 0.0, &[]);
    }
    assert!(matches!(page.stage, Some(Stage::Waiting(_))));
    let since = &desk.sheets.needed[asked..];
    // The one for the run's first sheets, then the new city's.
    let city = names(&page, &since.last().expect("asked for").0);
    assert!(city.iter().any(|name| name == UNSEEN), "{city:?}");
}
