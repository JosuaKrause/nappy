//! What a day asks for, on the recorded city with the bake's own list of sheets: everything a walk anywhere in it draws.

use super::*;
use crate::play::tests::{play_with, plays, put};
use crate::tried::sheets;
use base::Cell;
use std::collections::BTreeSet;

/// One that is named wrongly is asked for on every day, and nothing says so.
#[test]
fn the_sheets_of_some_days_only_are_sheets_of_the_bake() {
    let there = sheets();
    let of_the_events = OF_THE_EVENTS.iter().map(|(name, _)| *name);
    for name in ONLY_SOME_DAYS.into_iter().chain(of_the_events) {
        assert!(there.contains_key(name), "{name}");
    }
}

fn names(play: &Play, sheets: &[SheetId]) -> BTreeSet<String> {
    let name = |sheet: &SheetId| play.made.sheet(*sheet).expect("a sheet").to_owned();
    sheets.iter().map(name).collect()
}

/// What the day asks for before a step of it is taken, whoever of the two walks it.
fn asked(play: &mut Play) -> BTreeSet<String> {
    let is_he = play.run.header().parent_is_father();
    let sheets = play.sheets_of_the_day(if is_he { "father" } else { "mother" });
    assert_eq!(names(play, &sheets).len(), sheets.len(), "each once");
    names(play, &sheets)
}

/// Every sheet a picture reads with her anywhere in the city, the day's events round her: the places lie nearer than a
/// picture is wide and high.
fn drawn_anywhere(play: &mut Play) -> BTreeSet<String> {
    let size = play.city.map.size_in_tiles();
    let grid = play.city.map.grid().clone();
    let mut places = vec![play.day.her.now().place];
    if !play.is_indoors() {
        for y in (4..size.y).step_by(11) {
            for x in (8..size.x).step_by(18) {
                places.push(grid.middle_of(Cell::new(x, y)));
            }
        }
    }
    let mut drawn = BTreeSet::new();
    for place in places {
        if !play.is_indoors() {
            put(play, place);
        }
        play.step(1.0 / 30.0, HerKeys::default());
        while play.work_ahead() > 0 {}
        let list = play.draw(1.0).clone();
        drawn.extend(names(play, &play.made.sheets_of(&list)));
    }
    drawn
}

fn nothing_is_drawn_that_was_not_asked_for(play: &mut Play, of: &str) -> BTreeSet<String> {
    let asked = asked(play);
    let drawn = drawn_anywhere(play);
    let late: Vec<&String> = drawn.difference(&asked).collect();
    assert!(late.is_empty(), "{of}: drawn and not asked for {late:?}");
    asked
}

/// The day of the address in a city of its own.
fn in_the_city_of(seed: i64, query: &str) -> Play {
    let config = words::run_config(query);
    let made = Rc::new(Made::of(&crate::tried::table()).expect("the table is read"));
    let city = City::of_a_seed(seed, &config, &made, &mut RunTrace::new());
    let city = city.expect("a city is made");
    Play::begin(
        plays(),
        config.clone(),
        made,
        run_of(seed, &config),
        city,
        query,
    )
}

/// The rule of the whole file, for every day's plan: nothing that stands or happens in the city is on a sheet the day did
/// not ask for.
#[test]
fn every_day_asks_for_all_that_is_drawn_in_it() {
    for day in 1..=14 {
        let query = format!("day={day}&invincible&day-length=100000");
        let asked =
            nothing_is_drawn_that_was_not_asked_for(&mut play_with(plays(), &query), &query);
        // What a day of the city never shows is not held for it.
        for never in ["father", "mother_carrying", "interior", "escape_rooms"] {
            assert!(!asked.contains(never), "day {day}: {never}");
        }
    }
}

/// Every run is played in a city of its own.
#[test]
fn a_day_in_another_city_asks_for_all_that_is_drawn_in_it() {
    for (seed, days) in [(1, [1, 4, 9]), (31337, [2, 7, 12]), (20261228, [3, 10, 14])] {
        for day in days {
            let query = format!("day={day}&invincible&day-length=100000");
            let of = format!("city {seed}, {query}");
            nothing_is_drawn_that_was_not_asked_for(&mut in_the_city_of(seed, &query), &of);
        }
    }
}

/// **Every event of the table is drawn from the sheets its day asks for on its account**, whether or not a walk through
/// some city met it. Who is drawn from a model is `comers.rs`'s.
#[test]
fn every_event_is_drawn_from_sheets_it_is_asked_for_by() {
    let mut play = play_with(plays(), "day=13&invincible&day-length=100000&no-events");
    let door = play.day.her.now().place;
    for row in play.city.rows.all().to_vec() {
        let look = row.look().picture();
        for (at, facing) in [
            (Vec2::new(120.0, 60.0), Vec2::RIGHT),
            (Vec2::new(500.0, -300.0), Vec2::UP),
        ] {
            let asked = ports::Spawn::at(&row, door + at, facing);
            let mut id = None;
            play.with_the_events(|events, among| id = Some(events.spawn(&asked, among)));
            let mut drawn = BTreeSet::new();
            for _ in 0..40 {
                let view = Rect::new(-60_000.0, -60_000.0, 120_000.0, 120_000.0);
                play.ahead.begin(PictureNow {
                    view,
                    ..play.list.now()
                });
                let id = id.expect("it comes");
                play.events
                    .draw_one(id, 1.0, &play.made.pictures, &mut play.ahead);
                drawn.extend(names(&play, &play.ahead.sheets(&play.made.pictures)));
                play.step(1.0 / 30.0, HerKeys::default());
            }
            for sheet in &drawn {
                let is_every_days = !OF_THE_EVENTS.iter().any(|(of, _)| of == sheet);
                assert!(
                    is_every_days || is_drawn_for(sheet, &[look]),
                    "{look:?} is drawn from {sheet}"
                );
                let is_somebody = comers_sheets(sheet) || sheet == "escape_rooms";
                assert!(
                    is_somebody || !ONLY_SOME_DAYS.contains(&sheet.as_str()),
                    "{look:?} is drawn from {sheet}"
                );
            }
        }
    }
}

/// The sheets of whoever is drawn from a model.
fn comers_sheets(sheet: &str) -> bool {
    sheet.starts_with("men_") || sheet.starts_with("dogs")
}

/// The first day waits for nothing that only a later one can bring, and a later one for all of it.
#[test]
fn a_day_asks_for_nothing_it_cannot_bring() {
    let some_days = |day: i64| -> Vec<String> {
        let asked = asked(&mut play_with(plays(), &format!("day={day}")));
        let of_the_events = |name: &String| OF_THE_EVENTS.iter().any(|(of, _)| of == name);
        let is_some_days = |name: &String| ONLY_SOME_DAYS.contains(&name.as_str());
        let mut some: Vec<String> = asked.into_iter().collect();
        some.retain(|name| of_the_events(name) || is_some_days(name));
        some
    };
    assert_eq!(
        some_days(1),
        [
            "burst_water_main_across",
            "burst_water_main_paved_across",
            "burst_water_main_paved_up",
            "burst_water_main_still",
            "burst_water_main_up",
            "crane",
            "crane_load",
            "crane_load_shadow",
            "dogs",
            "mother",
            "sidewalk_fillings",
            "sidewalk_people",
            "vehicle_delivery_and_moving",
        ]
    );
    let twelfth = some_days(12);
    for name in [
        "barrier_kit",
        "car_crash",
        "cordon_men",
        "dogs_charging",
        "dug_up_crew",
        "house_falls",
        "men_guards",
        "men_police",
        "men_robbers",
        "vehicle_police_car",
        "vehicle_unmarked_van",
    ] {
        assert!(twelfth.iter().any(|one| one == name), "{name}");
    }
    let raid = some_days(10);
    assert!(raid.iter().any(|one| one == "vehicle_riot_van"));
    let convoy = some_days(13);
    assert!(convoy.iter().any(|one| one == "vehicle_army_truck"));
}

/// What the dawn placed is not all that comes: whatever a row of the day can still bring while she walks is asked for too.
#[test]
fn a_day_asks_for_what_may_still_come_while_she_walks() {
    let mut unplaced = 0;
    for day in 1..=14 {
        let mut play = play_with(plays(), &format!("day={day}"));
        let asked = asked(&mut play);
        let plans = play.events.plans().plans().iter();
        let placed: Vec<EventLook> = plans.map(|plan| plan.row().look().picture()).collect();
        for row in comers::met(&play.city.rows, &play.day.spec) {
            let look = row.look().picture();
            for (sheet, _) in OF_THE_EVENTS.iter().filter(|(_, of)| of.contains(&look)) {
                assert!(asked.contains(*sheet), "day {day}: {look:?} needs {sheet}");
                unplaced += u32::from(!is_drawn_for(sheet, &placed));
            }
        }
    }
    assert!(unplaced > 0, "some of it no dawn had placed");
}

/// The last night's two walks, on her feet with the baby on her arm.
#[test]
fn each_part_of_the_escape_asks_for_all_that_is_drawn_in_it() {
    for query in ["start-escape&invincible", "start-escape=city&invincible"] {
        let asked = nothing_is_drawn_that_was_not_asked_for(&mut play_with(plays(), query), query);
        for hers in ["mother_carrying", "interior", "escape_rooms"] {
            assert!(asked.contains(hers), "{query}: {hers}");
        }
        assert!(!asked.contains("father_carrying"), "{query}");
        // The father's own, where it is he who walks.
        let mut play = play_with(plays(), query);
        let his = play.sheets_of_the_day("father");
        let his = names(&play, &his);
        assert!(
            his.contains("father") && his.contains("father_carrying"),
            "{query}"
        );
        assert!(
            !his.contains("mother") && !his.contains("mother_carrying"),
            "{query}"
        );
    }
}

/// The day of the address with the pictures of `page` that `goes` names on a second sheet.
fn play_with_two(page: &str, goes: impl Fn(&str) -> bool, query: &str) -> Play {
    let made = Made::of(&crate::tried::laid_on_two(page, goes)).expect("the table is read");
    let config = words::run_config(query);
    let city = City::of_a_seed(4242, &config, &made, &mut RunTrace::new()).expect("a city is made");
    let run = run_of(4242, &config);
    Play::begin(plays(), config, Rc::new(made), run, city, query)
}

/// A page of some days that lies on several sheets is asked for whole on those days, and on no other.
#[test]
fn every_sheet_of_a_page_is_asked_for_on_the_days_of_the_page() {
    for (page, goes, day, other) in [
        ("men_robbers", "/long-shadows/", 9, 1),
        ("front_fire", "/window_", 3, 1),
        ("cordon_men", "/right_", 12, 5),
    ] {
        let both = [page.to_owned(), format!("{page}-2")];
        let of = |day: i64| {
            let query = format!("day={day}");
            asked(&mut play_with_two(page, |name| name.contains(goes), &query))
        };
        let (on_it, on_another) = (of(day), of(other));
        assert!(both.iter().all(|sheet| on_it.contains(sheet)), "{page}");
        assert!(
            !both.iter().any(|sheet| on_another.contains(sheet)),
            "{page}"
        );
    }
}

/// One of a page every day has is never missing from a day, whatever of it is in view.
#[test]
fn every_sheet_of_an_every_days_page_is_asked_for() {
    let mut play = play_with_two("house_fronts", |name| name.contains("/poster_"), "day=1");
    let in_view = play.sheets_in_view();
    assert!(!names(&play, &in_view).contains("house_fronts-2"));
    assert!(asked(&mut play).contains("house_fronts-2"));
}

/// The crane's sheets are some days' only: asked for where it stands in a street, and held for no other day.
#[test]
fn the_crane_is_asked_for_on_the_days_it_stands() {
    for (day, stands) in [(1, true), (4, false), (5, true)] {
        let asked = asked(&mut play_with(plays(), &format!("day={day}")));
        for sheet in ["crane", "crane_load", "crane_load_shadow"] {
            assert_eq!(asked.contains(sheet), stands, "day {day}: {sheet}");
        }
    }
}

/// **Day 1's shot begins on nothing that was not asked for**: what a player sees of the park as the title lifts, a thing beside the
/// picture that only reaches into it among them. In the recorded city a dumpster stands so.
#[test]
fn all_that_is_seen_as_the_view_rests_on_the_park_is_asked_for_first() {
    let plays = Plays {
        opens: Opens::AtTheTitle,
        ..plays()
    };
    let mut play = play_with(plays, "");
    let of_the_title = play.sheets_in_view();
    let hers = ["mother", "stroller"].map(str::to_owned);
    let shown = names(&play, &of_the_title);
    assert!(
        hers.iter().all(|sheet| !shown.contains(sheet)),
        "she is not there"
    );
    let of_the_park = play.sheets_at_the_park();
    let asked = names(&play, &[of_the_title, of_the_park].concat());
    let ahead = crate::Page::ahead();
    let is_there = |sheet: &String| {
        let is_it = |address: &String| address.ends_with(&format!("/{sheet}.webp"));
        asked.contains(sheet) || ahead.iter().any(is_it)
    };

    play.leave_the_title();
    while play.day.flow.shot().is_none() {
        play.advance_the_fade(1.0 / 60.0);
    }
    let seen = play.shown(1.0);
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: seen,
        ..play.list.now()
    });
    play.write_the_city(1.0, &mut list);
    let drawn = names(&play, &list.sheets(&play.made.pictures));
    // She is on the list wherever she is, and is not in this picture.
    assert!(!seen.has_point(play.day.her.now().place));
    let is_late = |sheet: &&String| !is_there(sheet) && !hers.contains(sheet);
    let late: Vec<&String> = drawn.iter().filter(is_late).collect();
    assert!(late.is_empty(), "{late:?}");

    let plans = play.events.plans().plans().iter();
    let reaches_in = plans.filter(|plan| {
        let look = plan.row().look().picture();
        let is_drawn =
            |(of, looks): &(&str, &[EventLook])| looks.contains(&look) && drawn.contains(*of);
        !seen.has_point(plan.placed_at()) && OF_THE_EVENTS.iter().any(is_drawn)
    });
    assert!(reaches_in.count() > 0, "nothing stands beside the picture");
}

/// How far a line of the list reaches from `at`, whichever way it is turned.
fn reach_of(drawn: &paint::Drawn, at: Vec2) -> f64 {
    let (paint::Shape::Picture { on, .. } | paint::Shape::Part { on, .. }) = &drawn.what else {
        return 0.0;
    };
    let (from, to) = (on.position - at, on.position + on.size - at);
    let mut reach = [-from.x(), -from.y(), to.x(), to.y()];
    if let paint::Shape::Picture { turn, .. } = &drawn.what
        && turn.angle != 0.0
    {
        let middle = (from + to) * 0.5;
        reach = [middle.length() + on.size.length() / 2.0; 4];
    }
    reach.into_iter().fold(0.0, f64::max)
}

/// So far round the picture an event is asked for: none of day 1 is drawn farther from its place.
#[test]
fn no_event_of_the_first_day_reaches_farther_than_is_asked_round_the_park() {
    let mut play = play_with(plays(), "day=1&no-events");
    let at = play.day.her.now().place + Vec2::new(500.0, -300.0);
    let mut most = 0.0;
    for row in comers::met(&play.city.rows, &play.day.spec) {
        for facing in [Vec2::RIGHT, Vec2::UP, Vec2::LEFT, Vec2::DOWN] {
            let asked = ports::Spawn::at(&row, at, facing);
            let mut id = None;
            play.with_the_events(|events, among| id = Some(events.spawn(&asked, among)));
            play.ahead.begin(PictureNow {
                view: Rect::new(-60_000.0, -60_000.0, 120_000.0, 120_000.0),
                ..play.list.now()
            });
            let id = id.expect("it comes");
            play.events
                .draw_one(id, 1.0, &play.made.pictures, &mut play.ahead);
            let look = row.look().picture();
            for drawn in play.ahead.drawn() {
                let reach = reach_of(drawn, at);
                assert!(reach <= AN_EVENT_REACHES, "{look:?} reaches {reach} px");
                most = f64::max(most, reach);
            }
        }
    }
    assert!(most > 100.0, "a van and its shadow alone are as long");
}

/// **What an event calls in is asked for with it**: the fire engine of a burning building is no event of the day itself, and is
/// there within seconds of the first look at the fire.
#[test]
fn whoever_is_called_in_is_asked_for_with_the_event_that_calls() {
    let play = play_with(plays(), "day=13&no-events");
    let rows = &play.city.rows;
    let mut called = 0;
    for row in rows.all() {
        let Some(comes) = rows.by_id(row.calls_in()) else {
            assert_eq!(row.calls_in(), "", "a row of that name");
            continue;
        };
        let (caller, comes) = (row.look().picture(), comes.look().picture());
        for (sheet, _) in OF_THE_EVENTS.iter().filter(|(_, of)| of.contains(&comes)) {
            assert!(is_drawn_for(sheet, &[caller]), "{caller:?} calls {comes:?}");
            called += 1;
        }
    }
    assert!(called > 0, "a fire calls its engine");
}

/// The escape's city comes after its building in the same night, and is a walk of its own with pictures of its own to wait for.
#[test]
fn the_two_parts_of_the_escape_are_two_walks() {
    let [building, city] =
        ["start-escape", "start-escape=city"].map(|query| play_with(plays(), query).which_walk());
    assert_eq!(building.0, city.0, "no day begins between them");
    assert_ne!(building, city);
}
