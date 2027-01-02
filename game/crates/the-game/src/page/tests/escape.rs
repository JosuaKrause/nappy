//! The last night on the page: from the last day's evening into the building, out of it, lost and tried again, closed and
//! opened, up to the last screen and the title after it.

use super::kept::*;
use super::meters::the_meters_strength;
use super::*;
use crate::play::tests::escape::lose_to_crying;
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
    // What is kept as the city is made anew for the escape is the run in the building, not the last day won.
    let (kept, _) = saved(&browser).expect("the run is kept");
    assert_eq!(kept.facts().escape_section(), Section::Building as i64);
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
    assert!(is_said(&page, rows::texts::ESCAPE_CITY));
    let out = EscapeRoute::thresholds(&play_of(&page).city().map)[&CityExit::Bridge];
    crate::play::tests::put(play_in(&mut page), out);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(play_of(&page).end().is_some() && !page.front.shows_the_badges(play_of(&page)));
    while page.front.stands() == Stands::Nothing {
        assert_eq!(the_meters_strength(&page), 0.0, "she is on her way out");
        desk.show(&mut page, 1, 0.0, &[]);
    }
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

/// A browser in which a run was closed in `section` of the escape.
fn closed_in(section: Section) -> Browser {
    let mut run = a_run(14, ALL, false);
    run.facts_mut().set_escape_section(section as i64);
    closed_with(&run, Walk::Section)
}

/// From the title or a brief to her walk, which the section's own words stand under.
fn sets_out_and_is_told_where(page: &mut Page, desk: &mut Desk, words: &str) {
    walks_out(page, desk);
    assert_eq!(page.front.stands(), Stands::Nothing);
    desk.show(page, 1, 0.0, &[]);
    assert!(is_said(page, words), "nothing says {words}");
}

/// **Each time she sets out it says where she has to get out of**: on a run that was opened again, and on a retry, on which
/// the lost section's screen has given way to its brief.
#[test]
fn a_section_says_its_words_each_time_she_sets_out() {
    let browser = closed_in(Section::Building);
    let words = rows::texts::ESCAPE_BUILDING;
    let (mut page, mut desk) = visit(&browser);
    sets_out_and_is_told_where(&mut page, &mut desk, words);
    for _ in 0..600 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(!is_said(&page, words), "it is said once");

    lose_to_crying(play_in(&mut page));
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    go_on(&mut page, &mut desk);
    assert_eq!(play_of(&page).flow().mode(), day_flow::Mode::Brief);
    assert_eq!(page.front.stands(), Stands::Summary);
    go_on(&mut page, &mut desk);
    assert_eq!(page.front.stands(), Stands::Nothing);
    assert!(is_walked(&page) && is_said(&page, words));
}

/// The title over a run that was closed in the escape does not show her and waits for nothing she is drawn from. The walk
/// behind its brief waits for that and for every room, since a door is a cut.
#[test]
fn the_walk_waits_for_her_and_for_every_room_and_the_title_does_not() {
    for section in [Section::Building, Section::City] {
        let browser = closed_in(section);
        let (mut page, mut desk) = Desk::open_in(browser, table(), "", WIDE, false);
        for _ in 0..200 {
            if matches!(page.stage, Some(Stage::Waiting(_))) {
                break;
            }
            desk.show(&mut page, 0, 0.0, &[]);
        }
        assert!(matches!(page.stage, Some(Stage::Waiting(_))));
        let hers = format!("{}_carrying", page.parent);
        let of_the_title = desk.sheets_needed(&page);
        assert!(!of_the_title.contains(&hers), "{section:?}");
        desk.show(&mut page, 1, 0.0, &[]);
        assert!(page.day_asked.is_some(), "behind the title");
        let (needed, _) = desk.sheets.needed.last().expect("asked for").clone();
        assert!(names(&page, &needed).contains(&hers), "{section:?}");
        if section == Section::Building {
            let rooms = play_in(&mut page).sheets_of_the_events();
            let late = rooms.iter().filter(|sheet| !needed.contains(sheet));
            let late: Vec<SheetId> = late.copied().collect();
            assert_eq!(names(&page, &late), [""; 0]);
        }
    }
}

/// The pause stops the building's doors with the rest, and behind the last of them the meters wait for the city's brief and
/// come in softly after it.
#[test]
fn the_pause_shuts_the_doors_and_the_meters_come_in_behind_the_last() {
    let (mut page, mut desk) = Desk::walked("start-escape=1", WIDE, false);
    let exit = the_exit(&Building::new(
        play_of(&page).config().ground_rule().clone(),
    ));
    for _ in 0..90 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(the_meters_strength(&page) > 0.6);
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    crate::play::tests::put(play_in(&mut page), exit);
    for _ in 0..60 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(section(&page), Section::Building, "the game is stopped");
    desk.press(&mut page, Key::Escape);
    until_it_says(&mut page, &mut desk, rows::texts::ESCAPE_CITY);
    walks_out(&mut page, &mut desk);
    let first = the_meters_strength(&page);
    for _ in 0..90 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let whole = the_meters_strength(&page);
    assert!(first < 0.5 * whole, "{first}, then {whole}");
}

/// From a title to the brief of the section a run was closed in.
fn to_its_brief(section: Section) -> (Page, Desk) {
    let browser = closed_in(section);
    let (mut page, mut desk) = visit(&browser);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Summary);
    (page, desk)
}

/// **The words wait for her behind the brief**: however long she reads it, they stand under her once she sets out.
#[test]
fn a_sections_words_wait_for_her_behind_its_brief() {
    for (of, words) in [
        (Section::Building, rows::texts::ESCAPE_BUILDING),
        (Section::City, rows::texts::ESCAPE_CITY),
    ] {
        let (mut page, mut desk) = to_its_brief(of);
        for _ in 0..600 {
            desk.show(&mut page, 1, 0.0, &[]);
        }
        go_on(&mut page, &mut desk);
        assert_eq!(page.front.stands(), Stands::Nothing);
        desk.show(&mut page, 1, 0.0, &[]);
        assert!(is_said(&page, words), "nothing says {words}");
    }
}

/// Escape, then a window left and come back to: whatever screen stands stands on, with no pause over it.
fn takes_no_pause(page: &mut Page, desk: &mut Desk, title: &str) {
    desk.press(page, Key::Escape);
    desk.show(page, 1, 0.0, &[ScreenInput::Hidden]);
    desk.show(page, 1, 0.0, &[ScreenInput::CameBack]);
    desk.now += 5000.0;
    desk.show(page, 1, 0.0, &[]);
    assert_eq!(page.front.stands(), Stands::Summary, "over {title}");
    assert!(is_said(page, title), "over {title}");
}

/// **No pause opens over a screen of the escape**: not a section's brief, not a lost section's screen and not the last one,
/// neither by the key nor by the window left.
#[test]
fn no_screen_of_the_escape_takes_a_pause() {
    let (mut page, mut desk) = to_its_brief(Section::Building);
    let title = play_of(&page).day().flow().spec().title().to_owned();
    takes_no_pause(&mut page, &mut desk, &title);
    go_on(&mut page, &mut desk);
    assert!(is_walked(&page), "no pause is owed");

    lose_to_crying(play_in(&mut page));
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    takes_no_pause(&mut page, &mut desk, &title);

    let (mut page, mut desk) = to_its_brief(Section::City);
    go_on(&mut page, &mut desk);
    let out = EscapeRoute::thresholds(&play_of(&page).city().map)[&CityExit::Tunnel];
    crate::play::tests::put(play_in(&mut page), out);
    until_it_says(&mut page, &mut desk, rows::texts::FINALE_TITLE);
    takes_no_pause(&mut page, &mut desk, rows::texts::FINALE_TITLE);
}

/// Where the screen's button to go on stands: on its word.
fn the_button(page: &Page) -> Vec2 {
    let said = page
        .over
        .drawn()
        .iter()
        .find_map(|drawn| match &drawn.what {
            paint::Shape::Text { words, at, .. } if words == rows::texts::BUTTON_CONTINUE => {
                Some(*at)
            }
            _ => None,
        });
    said.expect("a button to go on") + Vec2::new(8.0, -8.0)
}

/// **A tap on the button goes on from a lost section's screen, and a key right behind it goes no further**: the brief it
/// leads to still stands.
#[test]
fn a_tap_and_then_a_key_leave_a_lost_sections_screen_once() {
    for is_a_key_behind_it in [false, true] {
        let (mut page, mut desk) = to_its_brief(Section::Building);
        go_on(&mut page, &mut desk);
        lose_to_crying(play_in(&mut page));
        desk.until(&mut page, 300, |page| {
            page.front.stands() == Stands::Summary
        });
        for _ in 0..90 {
            desk.show(&mut page, 1, 0.0, &[]);
        }
        let button = the_button(&page);
        desk.show(&mut page, 0, 0.0, &click(button));
        assert_eq!(play_of(&page).flow().mode(), day_flow::Mode::SectionLost);
        if is_a_key_behind_it {
            desk.press(&mut page, Key::Space);
        }
        for _ in 0..30 {
            desk.show(&mut page, 1, 0.0, &[]);
        }
        assert_eq!(play_of(&page).flow().mode(), day_flow::Mode::Brief);
        assert_eq!(page.front.stands(), Stands::Summary);
    }
}

/// **A restart out of the escape is a run from day 1**: the pause's restart in the building leaves no section behind, on the
/// title or in the run begun from it.
#[test]
fn a_restart_out_of_the_escape_leaves_no_section() {
    let browser = closed_in(Section::Building);
    let (mut page, mut desk) = visit(&browser);
    walks_out(&mut page, &mut desk);
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    desk.show(&mut page, 1, 0.0, &[key(Key::Sign('R'), true)]);
    desk.until(&mut page, 300, |page| {
        matches!(page.stage, Some(Stage::Walked(_))) && page.front.stands() == Stands::Title
    });
    assert!(saved(&browser).is_none_or(|(run, _)| run.facts().escape_section() == 0));
    walks_out(&mut page, &mut desk);
    assert_eq!(section(&page), Section::None);
    assert_eq!(play_of(&page).run().day(), 1);
}

/// **The last night sends the counts the old game sends**: handed over from the last day, lost once, left by both its
/// sections, each by its day's own names.
#[test]
fn the_last_night_is_counted_from_its_first_section_to_the_way_out() {
    let mut run = a_run(14, ALL, false);
    run.resistance_mut()
        .set_progress(base::tuning::RESISTANCE_GOAL);
    run.resistance_mut().record_the_sabotage();
    let (mut page, mut desk) = visit_counted(&closed_with(&run, Walk::Nothing));
    walks_out(&mut page, &mut desk);
    crate::play::tests::win(play_in(&mut page));
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Summary);
    desk.page.counts.clear();
    go_on(&mut page, &mut desk);
    until_it_says(&mut page, &mut desk, rows::texts::ESCAPE_BUILDING);
    go_on(&mut page, &mut desk);
    lose_to_crying(play_in(&mut page));
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    go_on(&mut page, &mut desk);
    go_on(&mut page, &mut desk);
    let exit = the_exit(&Building::new(
        play_of(&page).config().ground_rule().clone(),
    ));
    crate::play::tests::put(play_in(&mut page), exit);
    until_it_says(&mut page, &mut desk, rows::texts::ESCAPE_CITY);
    go_on(&mut page, &mut desk);
    let out = EscapeRoute::thresholds(&play_of(&page).city().map)[&CityExit::Tunnel];
    crate::play::tests::put(play_in(&mut page), out);
    until_it_says(&mut page, &mut desk, rows::texts::FINALE_TITLE);
    // Each is a count of its own, so their order is nothing; what she walks past on the way is left out.
    let counts = desk.page.counts.iter().map(String::as_str);
    let mut counts: Vec<&str> = counts
        .filter(|name| !name.starts_with("nappy-controls") && !name.contains("-seen-"))
        .collect();
    let mut sent = [
        "nappy-escape-begun",
        "nappy-day-15-began",
        "nappy-day-15-lost-crying-self",
        "nappy-escape-lost",
        "nappy-day-15-began",
        "nappy-day-15-won",
        "nappy-escape-city",
        "nappy-day-16-began",
        "nappy-day-16-blackout",
        "nappy-day-16-won",
        "nappy-escape-out",
        "nappy-ending-good",
    ];
    counts.sort_unstable();
    sent.sort_unstable();
    assert_eq!(counts, sent);
}
