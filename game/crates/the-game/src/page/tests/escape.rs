//! The last night on the page: from the last day's evening into the building, out of it, lost and tried again, closed and
//! opened, up to the last screen and the title after it.

use super::kept::*;
use super::*;
use base::CityExit;
use escape_building::{Building, EscapeRoute};
use facts::WorldMap as _;
use rows::day_spec::Section;
use saves_and_counts::Walk;

fn section(page: &Page) -> Section {
    play_of(page).day().flow().spec().section_kind()
}

/// Up to a picture in which a screen stands and says `title`.
fn until_it_says(page: &mut Page, desk: &mut Desk, title: &str) {
    for _ in 0..900 {
        // Until there is a city nothing steps.
        let steps = u32::from(matches!(page.stage, Some(Stage::Walked(_))));
        if steps == 1 && page.front.stands() == Stands::Summary && is_said(page, title) {
            return;
        }
        desk.show(page, steps, 0.0, &[]);
    }
    panic!("nothing says {title}");
}

/// The screen's button, and the picture in which it answers.
fn go_on(page: &mut Page, desk: &mut Desk) {
    desk.press(page, Key::Space);
    for _ in 0..12 {
        let steps = u32::from(matches!(page.stage, Some(Stage::Walked(_))));
        desk.show(page, steps, 0.0, &[]);
    }
}

/// The whole last night: the evening of the last day says what a won day says, and its button leads to the building's brief
/// with no title between; the building's exit to the city's; each way out to the last screen; and that to a title over a new
/// run, with nothing saved.
#[test]
fn from_the_last_day_to_the_last_screen() {
    let mut run = a_run(14, ALL, false);
    run.resistance_mut()
        .set_progress(base::tuning::RESISTANCE_GOAL);
    run.resistance_mut().record_the_sabotage();
    let browser = closed_with(&run, Walk::Nothing);
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    crate::play::tests::win(play_in(&mut page));
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Summary);

    // Closed on this evening it comes back to the escape, and not to the last day.
    drop(page);
    drop(desk);
    let (mut page, mut desk) = visit(&browser);
    assert_eq!(section(&page), Section::Building);
    go_on(&mut page, &mut desk);
    until_it_says(&mut page, &mut desk, rows::texts::ESCAPE_BUILDING);
    go_on(&mut page, &mut desk);
    assert!(play_of(&page).is_she_walked());

    let exit = the_exit(&Building::new(
        play_of(&page).config().ground_rule().clone(),
    ));
    crate::play::tests::put(play_in(&mut page), exit);
    until_it_says(&mut page, &mut desk, rows::texts::ESCAPE_CITY);

    // And in the city's streets it comes back to them.
    drop(page);
    drop(desk);
    let (mut page, mut desk) = visit(&browser);
    assert_eq!(section(&page), Section::City);
    go_on(&mut page, &mut desk);
    until_it_says(&mut page, &mut desk, rows::texts::ESCAPE_CITY);
    go_on(&mut page, &mut desk);
    // Its clock is read to the hundredth and goes on between two steps, and no arrow points home.
    let mut clock_at = |into| {
        desk.show(&mut page, 0, into, &[]);
        let clock = |drawn: &paint::Drawn| match &drawn.what {
            paint::Shape::Text { words, .. } if words.contains(':') => Some(words.clone()),
            _ => None,
        };
        page.over.drawn().iter().find_map(clock)
    };
    assert_ne!(clock_at(0.0), clock_at(0.9));
    assert_eq!(page.front.hud_now(play_of(&page)).home, None);
    let out = EscapeRoute::thresholds(&play_of(&page).city().map)[&CityExit::Bridge];
    crate::play::tests::put(play_in(&mut page), out);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(play_of(&page).end().is_some() && !page.front.shows_the_badges(play_of(&page)));
    until_it_says(&mut page, &mut desk, rows::texts::FINALE_TITLE);
    assert!(
        saved(&browser).is_none(),
        "a run that is over is kept nowhere"
    );
    go_on(&mut page, &mut desk);
    to_the_title(&mut page, &mut desk);
    assert_eq!(section(&page), Section::None);
    assert_eq!(play_of(&page).run().day(), 1);
}

/// Where the building lets her out: the last tile of its way out.
fn the_exit(here: &Building) -> Vec2 {
    let legs = here.way_out(here.world_to_tile(here.start()), &base::OrderedSet::new());
    let last = legs.last().and_then(|leg| leg.last());
    here.tile_to_world(*last.expect("there is a way out"))
}

/// From the evening itself, on the page that stays open: the city is made anew for the escape, and no title comes.
#[test]
fn the_evening_of_the_last_day_leads_into_the_building() {
    let (mut page, mut desk) = Desk::open("day=14&tasks=8", WIDE, false);
    walks_out(&mut page, &mut desk);
    crate::play::tests::do_the_sabotage(play_in(&mut page));
    crate::play::tests::win(play_in(&mut page));
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Summary);
    go_on(&mut page, &mut desk);
    until_it_says(&mut page, &mut desk, rows::texts::ESCAPE_BUILDING);
    assert_eq!(section(&page), Section::Building);
}
