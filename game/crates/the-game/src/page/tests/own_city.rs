//! Whose city she walks in: every new run draws one, a run that is there again keeps its own, and the address may name one.

use super::kept::{a_run, closed_with, loses, to_the_title, visit, walks_out};
use super::*;
use saves_and_counts::Walk;

/// The seed the run of the page has, once its city stands, and the city's own.
fn seeds(page: &Page) -> (i64, i64) {
    let play = play_of(page);
    let run = play.run().header().run_seed();
    assert_eq!(
        page.parent == "father",
        play.day().her().seen().is_the_father
    );
    (run, play.city().map.city_seed())
}

/// The page up to its title, where the browser's chance comes to `comes_to`.
fn drawn(browser: &Browser, query: &str, comes_to: u32) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::open_in(browser.clone(), table(), query, WIDE, false);
    desk.chance.comes_to = comes_to;
    to_the_title(&mut page, &mut desk);
    (page, desk)
}

/// Pauses and throws the run away.
fn restarts(page: &mut Page, desk: &mut Desk) {
    walks_out(page, desk);
    desk.press(page, Key::Escape);
    desk.press(page, Key::Sign('R'));
    to_the_title(page, desk);
}

#[test]
fn a_new_run_has_the_city_that_is_drawn_and_so_has_the_one_after_a_restart() {
    let (mut page, mut desk) = drawn(&Browser::default(), "", 77);
    assert_eq!(seeds(&page), (77, 77));
    desk.chance.comes_to = 78;
    restarts(&mut page, &mut desk);
    assert_eq!(seeds(&page), (78, 78));
}

/// The last number there is, whose own city is good.
#[test]
fn the_largest_number_drawn_is_a_seed_as_it_is() {
    let (page, _) = drawn(&Browser::default(), "", u32::MAX);
    assert_eq!(seeds(&page).0, 4_294_967_295);
}

#[test]
fn the_run_after_one_that_ended_has_a_city_of_its_own() {
    let browser = closed_with(&a_run(6, 1, true), Walk::Nothing);
    let (mut page, mut desk) = visit(&browser);
    assert_eq!(seeds(&page).0, i64::from(CITY));
    walks_out(&mut page, &mut desk);
    loses(&mut page, &mut desk);
    desk.chance.comes_to = 77;
    // Past the evening and the ending, each left by a press, until the city is given up.
    for _ in 0..200 {
        if !matches!(page.stage, Some(Stage::Walked(_))) {
            break;
        }
        desk.show(&mut page, 1, 0.0, &[key(Key::Space, true)]);
    }
    to_the_title(&mut page, &mut desk);
    assert_eq!(seeds(&page), (77, 77));
}

/// Whatever would be drawn now.
#[test]
fn a_run_that_is_opened_again_keeps_its_city() {
    let browser = Browser::default();
    let (mut page, mut desk) = drawn(&browser, "", 77);
    walks_out(&mut page, &mut desk);
    let (page, _) = drawn(&browser, "", 78);
    assert_eq!(seeds(&page), (77, 77));
}

/// So that a day can be looked at twice.
#[test]
fn the_city_the_address_names_is_there_after_a_restart_too() {
    let (mut page, mut desk) = drawn(&Browser::default(), "seed=77", 78);
    assert_eq!(seeds(&page), (77, 77));
    restarts(&mut page, &mut desk);
    assert_eq!(seeds(&page), (77, 77));
}
