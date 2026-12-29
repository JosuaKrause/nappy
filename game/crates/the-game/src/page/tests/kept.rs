//! A run is there again after the page was closed: what a player meets, played on the page with a browser that keeps things.
//! The old game's own sittings with a save (`sittings.rs`) hold the same moments to its answers; what is here holds without
//! them.

use super::sittings::SAVE;
use super::*;
use crate::people::tests::before_a_car;
use saves_and_counts::{Walk, file_text};

/// A browser in which a run was closed, `walk` under way.
pub(super) fn closed_with(run: &RunState, walk: Walk) -> Browser {
    let browser = Browser::default();
    let text = file_text(run, walk, "v1");
    browser.kept.borrow_mut().insert(SAVE.to_owned(), text);
    browser
}

pub(super) fn a_run(day: i64, nerves: i64, is_hard: bool) -> RunState {
    let mut run = RunState::new();
    run.start_run(i64::from(CITY));
    run.header_mut().set_day(day);
    run.header_mut().set_nerves(nerves);
    run.restore_mode(is_hard);
    run
}

/// The page at its own address, up to its title.
pub(super) fn visit(browser: &Browser) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::open_in(browser.clone(), table(), "", WIDE, false);
    to_the_title(&mut page, &mut desk);
    (page, desk)
}

/// The same with a day played by flags, which leave the save alone but here.
fn visit_with(browser: &Browser, query: &str) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::open_in(browser.clone(), table(), query, WIDE, false);
    let config = crate::run_config("");
    let gate = Gate::of(THE_NEW_GAME_HAS_TAKEN_OVER, &config, &BUILD, true);
    page.kept = KeptRun::new(&BUILD, String::new(), &config, gate);
    to_the_title(&mut page, &mut desk);
    (page, desk)
}

pub(super) fn to_the_title(page: &mut Page, desk: &mut Desk) {
    let is_there = |page: &Page| {
        matches!(page.stage, Some(Stage::Walked(_))) && page.front.stands() == Stands::Title
    };
    for _ in 0..200 {
        if is_there(page) {
            return;
        }
        desk.show(page, 0, 0.0, &[]);
    }
    panic!("no title comes");
}

/// Presses until she is the player's.
pub(super) fn walks_out(page: &mut Page, desk: &mut Desk) {
    for _ in 0..200 {
        if matches!(page.stage, Some(Stage::Walked(_))) && is_walked(page) {
            return;
        }
        desk.press(page, Key::Space);
        for _ in 0..6 {
            desk.show(page, 1, 0.0, &[]);
        }
    }
    panic!("she never walks");
}

/// The day is lost before a car, up to its evening's screen.
pub(super) fn loses(page: &mut Page, desk: &mut Desk) {
    before_a_car(play_in(page), 2.0);
    desk.until(page, 300, |page| page.front.stands() == Stands::Summary);
}

/// The save as the page would read it, and whether a day is under way in it.
pub(super) fn saved(browser: &Browser) -> Option<(RunState, bool)> {
    let text = browser.kept.borrow().get(SAVE).cloned()?;
    let mut run = RunState::new();
    let resumed = saves_and_counts::read(&mut run, &text).expect("a save that is read");
    Some((run, resumed.day_under_way))
}

pub(super) fn stands(page: &Page) -> (i64, i64) {
    let header = play_of(page).run().header();
    (header.day(), header.nerves())
}

/// Whether the title asks for a new run's mode, as it does where there is nothing to go on with. Over a hard run that goes on
/// it names the mode in the same words.
pub(super) fn asks_for_the_mode(page: &Page) -> bool {
    is_said(page, rows::texts::TITLE_HARD_MODE)
}

/// The nerves of a run that has lost none.
pub(super) const ALL: i64 = tuning::STARTING_NERVES;

const COST_A_NERVE: &str = "Left before the day ended. That cost a nerve";
const COST_THE_LAST: &str = "Left before the day ended. That was the last nerve";

/// Whoever only looks at the title has begun nothing. From her first step on closing the page costs the day.
#[test]
fn a_new_run_is_kept_from_the_moment_she_is_out() {
    let browser = Browser::default();
    let (mut page, mut desk) = visit(&browser);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(asks_for_the_mode(&page));
    desk.press(&mut page, Key::Space);
    for _ in 0..20 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(saved(&browser).is_none(), "she is not out yet");
    walks_out(&mut page, &mut desk);
    let (run, is_under_way) = saved(&browser).expect("she walks");
    assert!(is_under_way);
    assert_eq!((run.day(), run.header().nerves()), (1, ALL));

    // Closed in the middle of the day and opened again.
    let (mut page, mut desk) = visit(&browser);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(!asks_for_the_mode(&page));
    assert_eq!(stands(&page), (1, ALL - 1));
    let (run, is_under_way) = saved(&browser).expect("the run goes on");
    assert!(!is_under_way, "closed at the title it costs nothing more");
    assert_eq!(run.header().nerves(), ALL - 1);
    desk.press(&mut page, Key::Space);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(page.front.stands(), Stands::Summary);
    assert!(is_said(&page, COST_A_NERVE));
    for _ in 0..3 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let (_, is_under_way) = saved(&browser).expect("the run goes on");
    assert!(!is_under_way, "closed on the first screen it costs nothing");
    walks_out(&mut page, &mut desk);
    assert_eq!(stands(&page), (1, ALL - 1));
    assert!(saved(&browser).expect("she walks").1);
}

/// Behind the first screen of a run that goes on the city lives, and she is not in it.
#[test]
fn the_city_lives_behind_the_first_screen_of_a_saved_run() {
    let (mut page, mut desk) = visit(&closed_with(&a_run(5, 2, false), Walk::Nothing));
    desk.press(&mut page, Key::Space);
    assert_eq!(page.front.stands(), Stands::Summary);
    assert!(is_said(&page, "Day 5"));
    assert!(!is_said(&page, "Left before"));
    let cars = |page: &Page| -> Vec<Vec2> {
        let crowd = play_of(page).people().crowd().everybody();
        crowd.map(|body| body.now().place).collect()
    };
    let before = cars(&page);
    for _ in 0..10 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_ne!(cars(&page), before);
    let drawn = play_of(&page).last_drawn().drawn();
    let names = play_of(&page).pictures();
    let is_her = |drawn: &&paint::Drawn| matches!(&drawn.what, paint::Shape::Picture { picture, .. } if names.name(*picture).contains("mother/"));
    assert!(!drawn.iter().any(|drawn| is_her(&drawn)));
    let left = play_of(&page).day().seconds_left();
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(play_of(&page).day().seconds_left(), left);
}

/// The evening's screen is as good a place to close the page as any: the day it speaks of is settled.
#[test]
fn a_page_closed_on_the_evenings_screen_goes_on_with_the_day_it_named() {
    let browser = closed_with(&a_run(5, 3, false), Walk::Nothing);
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    loses(&mut page, &mut desk);
    let (run, is_under_way) = saved(&browser).expect("the run goes on");
    assert_eq!(
        (run.day(), run.header().nerves(), is_under_way),
        (5, 2, false)
    );
    let (page, _) = visit(&browser);
    assert_eq!(stands(&page), (5, 2));
    // Gone on with instead, the next morning is under way in turn.
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    assert!(saved(&browser).expect("she walks").1);
}

/// A won day is settled as much as a lost one: closed on its evening, the next day is there, at no cost.
#[test]
fn a_won_day_in_the_middle_of_a_run_is_kept() {
    // The baby sleeps as she steps out, and she is home.
    let browser = closed_with(&a_run(5, 2, false), Walk::Nothing);
    let (mut page, mut desk) = visit_with(&browser, "meters=100,0");
    desk.press(&mut page, Key::Space);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    let (run, is_under_way) = saved(&browser).expect("the run goes on");
    assert!(!is_under_way);
    let won = stands(&page);
    assert_eq!((run.day(), run.header().nerves()), won);
    assert_eq!(won.0, 6);
    let (page, _) = visit(&browser);
    assert_eq!(stands(&page), won);
}

/// The last nerve of a normal run, spent on the way and spent by a closed page.
#[test]
fn the_last_nerve_goes_back_to_the_checkpoint_and_the_run_goes_on_from_there() {
    let mut run = a_run(4, 3, false);
    run.begin_day(&mut RunTrace::new());
    run.header_mut().set_day(5);
    run.header_mut().set_nerves(1);
    let browser = closed_with(&run, Walk::Nothing);
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    loses(&mut page, &mut desk);
    let (run, is_under_way) = saved(&browser).expect("the run goes on");
    assert_eq!(
        (run.day(), run.header().nerves(), is_under_way),
        (4, ALL, false)
    );
    walks_out(&mut page, &mut desk);
    assert_eq!(stands(&page), (4, ALL));
    let (mut run, is_under_way) = saved(&browser).expect("she walks");
    assert!(is_under_way);

    run.header_mut().set_nerves(1);
    let (mut page, mut desk) = visit(&closed_with(&run, Walk::Day));
    assert_eq!(stands(&page), (4, ALL));
    desk.press(&mut page, Key::Space);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, COST_THE_LAST));
    assert!(is_said(&page, "Day 4"));
}

/// The dawn a load owes is written once: the city made anew for a checkpoint owes none.
#[test]
fn a_run_sent_back_to_its_checkpoint_writes_each_change_once() {
    let browser = closed_with(&a_run(5, 2, false), Walk::Day);
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    browser.changes.borrow_mut().clear();
    loses(&mut page, &mut desk);
    walks_out(&mut page, &mut desk);
    assert_eq!(stands(&page), (1, ALL));
    // The dusk that sent her back, and the day she walks out into.
    assert_eq!(browser.changes_of_the_save().len(), 2);
}

/// The load itself ends a hard run: its ending stands behind the title, nothing is left to go on with, and what follows it is
/// a title that asks for a new run.
#[test]
fn a_hard_run_that_the_load_ends_says_so_and_is_gone() {
    let browser = closed_with(&a_run(6, 1, true), Walk::Day);
    let (mut page, mut desk) = visit(&browser);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(saved(&browser).is_none());
    desk.press(&mut page, Key::Space);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, "GAME OVER"));
    let is_grey = |drawn: &paint::Drawn| matches!(drawn.shine, paint::Shine::LossDrain { .. });
    assert!(play_of(&page).last_drawn().drawn().iter().any(is_grey));
    desk.press(&mut page, Key::Space);
    to_the_title(&mut page, &mut desk);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(asks_for_the_mode(&page));
    assert_eq!(stands(&page), (1, ALL));
    assert!(!play_of(&page).run().in_hard_mode());
}

/// Hard Mode is chosen once: it is there again after closing, and one nerve further down.
#[test]
fn a_hard_run_stays_one() {
    let browser = Browser::default();
    let (mut page, mut desk) = visit(&browser);
    desk.press(&mut page, Key::Sign('H'));
    walks_out(&mut page, &mut desk);
    let (mut page, mut desk) = visit(&browser);
    assert!(play_of(&page).run().in_hard_mode());
    walks_out(&mut page, &mut desk);
    assert!(play_of(&page).run().in_hard_mode());
    assert_eq!(stands(&page), (1, ALL - 1));
}

/// An ending leaves nothing to go on with, won or lost, and neither does a restart.
#[test]
fn a_run_that_is_over_or_thrown_away_is_not_there_again() {
    let browser = closed_with(&a_run(6, 1, true), Walk::Nothing);
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    loses(&mut page, &mut desk);
    assert!(saved(&browser).is_none(), "the last nerve of a hard run");

    // The baby sleeps as she steps out, and she is home.
    let browser = closed_with(&a_run(14, 2, false), Walk::Nothing);
    let (mut page, mut desk) = visit_with(&browser, "meters=100,0");
    assert!(saved(&browser).is_some());
    desk.press(&mut page, Key::Space);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    assert!(saved(&browser).is_none(), "the last day is won");

    let browser = closed_with(&a_run(5, 2, false), Walk::Nothing);
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    desk.press(&mut page, Key::Sign('R'));
    assert!(saved(&browser).is_none(), "the run was thrown away");
    to_the_title(&mut page, &mut desk);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(asks_for_the_mode(&page));
}

/// Two windows of one browser each play their own run, and the last to write is what is there the next time. The old game's
/// do the same.
#[test]
fn of_two_windows_the_last_that_wrote_is_there_again() {
    let browser = closed_with(&a_run(5, 3, false), Walk::Nothing);
    let (mut one, mut desk_of_one) = visit(&browser);
    let (mut other, mut desk_of_other) = visit(&browser);
    walks_out(&mut one, &mut desk_of_one);
    walks_out(&mut other, &mut desk_of_other);
    loses(&mut one, &mut desk_of_one);
    let (run, is_under_way) = saved(&browser).expect("the run goes on");
    assert_eq!((run.header().nerves(), is_under_way), (2, false));
    walks_out(&mut one, &mut desk_of_one);
    loses(&mut other, &mut desk_of_other);
    let (run, is_under_way) = saved(&browser).expect("the run goes on");
    assert_eq!((run.header().nerves(), is_under_way), (2, false));
    assert_eq!(stands(&one), (5, 2));
}

/// A private window that keeps nothing: she plays the day all the same, the struck disk says it, and the next visit begins anew.
#[test]
fn a_browser_that_refuses_to_keep_anything_costs_no_play() {
    let browser = Browser::default();
    *browser.refuses.borrow_mut() = Some("not allowed".to_owned());
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_walked(&page));
    let drawn = play_of(&page)
        .last_drawn()
        .drawn()
        .last()
        .expect("a picture");
    let names = play_of(&page).pictures();
    assert!(
        matches!(&drawn.what, paint::Shape::Picture { picture, .. } if names.name(*picture) == "ui/save_unavailable"),
        "over everything: {drawn:?}"
    );
    let refused = |line: &&String| line.contains("the browser did not keep the save (not allowed)");
    assert_eq!(desk.page.lines.iter().filter(refused).count(), 1);
    let (mut page, mut desk) = visit(&browser);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(asks_for_the_mode(&page));
}

/// **The old game's save lies in the same browser and is no business of a page that is not
/// published.** A whole life of a run touches one name, its own, asks for no file of the old game's, and sends nobody a count.
#[test]
fn a_whole_run_touches_nothing_but_its_own_save_and_counts_nothing() {
    let browser = Browser::default();
    browser
        .old_game
        .borrow_mut()
        .insert("save.json".to_owned(), "the old game's".to_owned());
    let old = [
        "save",
        "save.json",
        "/userfs/godot/app_userdata/Nappy/save.json",
    ];
    for name in old {
        browser
            .kept
            .borrow_mut()
            .insert(name.to_owned(), "the old game's".to_owned());
    }
    let (mut page, mut desk) = visit(&browser);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(asks_for_the_mode(&page), "it is not offered");
    walks_out(&mut page, &mut desk);

    let text = file_text(&a_run(5, 3, false), Walk::Day, "v1");
    browser.kept.borrow_mut().insert(SAVE.to_owned(), text);
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    loses(&mut page, &mut desk);
    walks_out(&mut page, &mut desk);
    desk.press(&mut page, Key::Escape);
    desk.press(&mut page, Key::Sign('R'));
    to_the_title(&mut page, &mut desk);
    let changes = browser.changes_of_the_save();
    assert!(changes.len() >= 4, "{}", changes.len());
    assert!(changes.iter().all(|(name, _)| name == SAVE));
    for name in old {
        assert_eq!(browser.kept.borrow()[name], "the old game's");
    }
    assert!(desk.asked_for.is_empty());
    assert!(desk.page.counts.is_empty());
}

/// A day tried out by the words of the address leaves the run that was reached alone.
#[test]
fn a_day_tried_by_the_address_costs_the_saved_run_nothing() {
    let browser = closed_with(&a_run(6, 2, false), Walk::Day);
    let query = "day=5";
    let (mut page, mut desk) = Desk::open_in(browser.clone(), table(), query, WIDE, false);
    to_the_title(&mut page, &mut desk);
    assert_eq!(stands(&page), (5, ALL));
    walks_out(&mut page, &mut desk);
    loses(&mut page, &mut desk);
    assert!(browser.changes_of_the_save().is_empty());
}

/// The page said that it costs no nerve.
#[test]
fn a_day_a_fault_stopped_is_there_again_at_no_cost() {
    let browser = closed_with(&a_run(5, 1, true), Walk::Day);
    let (mut page, mut desk) = Desk::open_in(browser.clone(), table(), "", WIDE, false);
    desk.fault = Some(Fault {
        what: "it broke".to_owned(),
        place: String::new(),
        build: String::new(),
    });
    to_the_title(&mut page, &mut desk);
    assert_eq!(stands(&page), (5, 1));
    assert!(!saved(&browser).expect("the run goes on").1);
    desk.press(&mut page, Key::Space);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, "Day 5") && !is_said(&page, "Left before"));
}

fn lying_in_the_store(text: &str) -> (Page, Desk) {
    let browser = Browser::default();
    let mut kept = browser.kept.borrow_mut();
    kept.insert(SAVE.to_owned(), text.to_owned());
    drop(kept);
    visit(&browser)
}

/// What lies in the store may have been cut short.
#[test]
fn a_text_that_is_no_save_begins_a_new_run() {
    let whole = file_text(&a_run(5, 3, false), Walk::Nothing, "v1");
    for text in [&whole[..300], "", "[]"] {
        let (mut page, mut desk) = lying_in_the_store(text);
        desk.show(&mut page, 1, 0.0, &[]);
        assert_eq!(stands(&page), (1, ALL), "{text}");
        assert!(asks_for_the_mode(&page));
    }
}

/// Or changed by hand. A day no run has, or more nerves, begins a new run in turn.
#[test]
fn a_save_with_a_number_no_run_has_begins_a_new_run() {
    const NEVER: i64 = 1_000_000_000_000_000_000;
    for (day, nerves) in [(99, 3), (0, 3), (NEVER, 3), (5, 600), (5, NEVER)] {
        let text = file_text(&a_run(day, nerves, false), Walk::Day, "v1");
        let (mut page, mut desk) = lying_in_the_store(&text);
        desk.show(&mut page, 1, 0.0, &[]);
        assert_eq!(stands(&page), (1, ALL), "day {day}, {nerves} nerves");
        assert!(asks_for_the_mode(&page));
        walks_out(&mut page, &mut desk);
    }
}

/// None left is one the last nerve can leave, and stops no page.
#[test]
fn a_save_with_no_nerve_left_stops_no_page() {
    let text = file_text(&a_run(5, 0, false), Walk::Day, "v1");
    let (mut page, mut desk) = lying_in_the_store(&text);
    walks_out(&mut page, &mut desk);
}

/// The same as the released page has it, which may count.
pub(super) fn visit_counted(browser: &Browser) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::open_in(browser.clone(), table(), "", WIDE, false);
    let config = RunConfig::parse(&[], "", false, false, None, false);
    let gate = Gate::of(true, &config, &BUILD, true);
    page.kept = KeptRun::new(&BUILD, String::new(), &config, gate);
    to_the_title(&mut page, &mut desk);
    (page, desk)
}

/// What is told between two steps is counted as well as what a step tells, in its order and once.
#[test]
fn a_run_is_counted_from_its_title_to_the_next_day() {
    let (mut page, mut desk) = visit_counted(&Browser::default());
    desk.show(&mut page, 1, 0.0, &click(Vec2::new(240.0, 480.0)));
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
    let counts = [
        "nappy-run-fresh",
        "nappy-day-1-began",
        "nappy-controls-joystick",
        "nappy-mode-normal",
    ];
    assert_eq!(desk.page.counts, counts);

    let browser = closed_with(&a_run(5, 2, false), Walk::Nothing);
    let (mut page, mut desk) = visit_counted(&browser);
    for _ in 0..2 {
        walks_out(&mut page, &mut desk);
        loses(&mut page, &mut desk);
    }
    walks_out(&mut page, &mut desk);
    let is_of_the_run = |name: &&String| {
        ["began", "lost", "checkpoint-1", "run-", "controls"]
            .iter()
            .any(|word| name.contains(word))
    };
    let counts: Vec<&String> = desk.page.counts.iter().filter(is_of_the_run).collect();
    let counted = [
        "nappy-run-resumed-day-5",
        "nappy-day-5-began",
        "nappy-controls-keys",
        "nappy-day-5-lost-hard-fail-car",
        "nappy-day-5-began",
        "nappy-day-5-lost-hard-fail-car",
        "nappy-checkpoint-1-from-day-5",
        "nappy-day-1-began",
    ];
    assert_eq!(counts, counted);
}

/// The first day shows the park behind its first screen too, and no other day does.
#[test]
fn a_saved_first_day_still_shows_the_way_to_the_park() {
    for (day, shows_the_park) in [(1, true), (2, false)] {
        let (mut page, mut desk) = visit(&closed_with(&a_run(day, 3, false), Walk::Nothing));
        desk.press(&mut page, Key::Space);
        desk.press(&mut page, Key::Space);
        let play = play_of(&page);
        let door = play.city().map.stepping_out_position();
        let away = play.view(1.0).center.distance_to(door);
        assert_eq!(away > 500.0, shows_the_park, "day {day}: {away}");
    }
}

/// She is taken inside to come out of her door, and away from it the street goes on as if nobody had pressed.
#[test]
fn nobody_on_the_street_is_put_elsewhere_as_her_door_opens() {
    let browser = closed_with(&a_run(5, 2, false), Walk::Nothing);
    let on_the_street = |presses: bool| -> Vec<Vec2> {
        let (mut page, mut desk) = visit(&browser);
        desk.press(&mut page, Key::Space);
        for _ in 0..10 {
            desk.show(&mut page, 1, 0.0, &[]);
        }
        let pressed = [key(Key::Space, true)];
        desk.show(&mut page, 1, 0.0, if presses { &pressed } else { &[] });
        assert_eq!(page.front.stands() == Stands::Nothing, presses);
        let play = play_of(&page);
        let crowd = play.people().crowd().everybody();
        crowd.map(|body| body.now().place).collect()
    };
    let (out, waits) = (on_the_street(true), on_the_street(false));
    assert!(out.len() > 100 && out.len() == waits.len());
    let far = |one: &(&Vec2, &Vec2)| one.0.distance_to(*one.1) > 30.0;
    assert_eq!(out.iter().zip(&waits).filter(far).count(), 0);
}

/// The last step of a day is played like every other one.
#[test]
fn the_time_a_run_was_played_is_kept_to_the_step() {
    let browser = closed_with(&a_run(5, 3, false), Walk::Nothing);
    let (mut page, mut desk) = visit(&browser);
    desk.press(&mut page, Key::Space);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 300, is_walked);
    before_a_car(play_in(&mut page), 2.0);
    let before = play_of(&page).run().header().play_ticks();
    let steps = desk.until(&mut page, 300, |page| play_of(page).end().is_some());
    let (run, _) = saved(&browser).expect("the run goes on");
    assert!(before > 0);
    assert_eq!(run.header().play_ticks(), before + i64::from(steps));
}

/// The city is the run's own and not the address's.
#[test]
fn a_saved_run_goes_on_in_its_own_city() {
    let mut run = RunState::new();
    run.start_run(77);
    run.header_mut().set_day(3);
    let (mut page, mut desk) = visit(&closed_with(&run, Walk::Day));
    assert_eq!(play_of(&page).city().map.city_seed(), 77);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, rows::texts::TITLE_MODE_NORMAL));
    let names = |page: &Page| {
        let drawn = play_of(page).last_drawn().drawn().last().cloned();
        match drawn.expect("a picture").what {
            paint::Shape::Picture { picture, .. } => {
                play_of(page).pictures().name(picture).to_owned()
            }
            _ => String::new(),
        }
    };
    assert_eq!(names(&page), "ui/save", "what it cost was written");
    for _ in 0..200 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_ne!(names(&page), "ui/save", "it goes again");
}

#[test]
fn hard_mode_asked_for_by_the_address_is_checked_on_the_title() {
    let query = "hard";
    let (mut page, mut desk) = Desk::open_in(Browser::default(), table(), query, WIDE, false);
    to_the_title(&mut page, &mut desk);
    desk.press(&mut page, Key::Space);
    assert!(play_of(&page).run().in_hard_mode());
}

/// Her at the day's mark, which is read when this is through.
fn reads_the_mark(page: &mut Page, desk: &mut Desk) {
    let play = play_in(page);
    let mark = play.events().mark_on_offer().expect("the day has a mark");
    crate::play::tests::put(play, mark);
    desk.show(page, 2, 0.0, &[]);
    assert_eq!(play_of(page).events().mark_on_offer(), None);
}

/// Days 5 to 8 played through, each closed once in the middle and opened again: the day is there from its dawn for a nerve, its
/// mark on offer as on that dawn, and what was done for the resistance on the days before is still done.
#[test]
fn a_task_under_way_as_the_page_is_closed_waits_from_its_dawn_again() {
    let browser = closed_with(&a_run(5, ALL, false), Walk::Nothing);
    let mut done = 0;
    for day in 5..=8 {
        let (mut page, mut desk) = visit(&browser);
        walks_out(&mut page, &mut desk);
        let (_, nerves) = stands(&page);
        assert_eq!(play_of(&page).run().resistance().progress(), done);
        let has_a_mark = play_of(&page).events().mark_on_offer().is_some();
        assert_eq!(has_a_mark, day >= 6, "day {day}");
        if has_a_mark {
            reads_the_mark(&mut page, &mut desk);
        }
        drop(page);
        let (mut page, mut desk) = visit(&browser);
        walks_out(&mut page, &mut desk);
        assert_eq!(stands(&page), (day, nerves - 1));
        assert_eq!(play_of(&page).run().resistance().progress(), done);
        let play = play_of(&page);
        assert_eq!(play.events().mark_on_offer().is_some(), has_a_mark);
        assert_eq!(play.events().arrow_points_at(), None);
        if has_a_mark {
            reads_the_mark(&mut page, &mut desk);
            let play = play_in(&mut page);
            let task = play.events().arrow_points_at().expect("its task is there");
            crate::play::tests::put(play, task + Vec2::new(0.0, 24.0));
            desk.show(&mut page, 2, 0.0, &[]);
            let play = play_of(&page);
            assert_eq!(play.events().arrow_points_at(), None, "day {day}");
            assert!(play.run().resistance().progress() > done);
            done = play.run().resistance().progress();
        }
        crate::play::tests::win(play_in(&mut page));
        desk.until(&mut page, 300, |page| {
            page.front.stands() == Stands::Summary
        });
        let (run, is_under_way) = saved(&browser).expect("a won day is kept");
        assert_eq!((run.day(), is_under_way), (day + 1, false));
        assert_eq!(run.resistance().progress(), done);
    }
    assert!(done >= 3);
}
