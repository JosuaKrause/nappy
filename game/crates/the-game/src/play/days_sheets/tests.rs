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
    for name in ONLY_SOME_DAYS {
        assert!(there.contains_key(name), "{name}");
    }
}

fn names(play: &Play, sheets: &[SheetId]) -> BTreeSet<String> {
    let name = |sheet: &SheetId| play.made.sheet(*sheet).expect("a sheet").to_owned();
    sheets.iter().map(name).collect()
}

/// What the day asks for before a step of it is taken, the mother walking.
fn asked(play: &mut Play) -> BTreeSet<String> {
    let mut sheets = Vec::new();
    play.sheets_of_the_day("mother", &mut sheets);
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

fn nothing_is_drawn_that_was_not_asked_for(query: &str) -> BTreeSet<String> {
    let mut play = play_with(plays(), query);
    let asked = asked(&mut play);
    let drawn = drawn_anywhere(&mut play);
    let late: Vec<&String> = drawn.difference(&asked).collect();
    assert!(late.is_empty(), "{query}: drawn and not asked for {late:?}");
    asked
}

/// The rule of the whole file, for every day's plan: nothing that stands or happens in the city is on a sheet the day did
/// not ask for.
#[test]
fn every_day_asks_for_all_that_is_drawn_in_it() {
    for day in 1..=14 {
        let asked = nothing_is_drawn_that_was_not_asked_for(&format!(
            "day={day}&invincible&day-length=100000"
        ));
        // What a day of the city never shows is not held for it.
        for never in ["father", "mother_carrying", "interior", "escape_rooms"] {
            assert!(!asked.contains(never), "day {day}: {never}");
        }
    }
}

/// The last night's two walks, on her feet with the baby on her arm.
#[test]
fn each_part_of_the_escape_asks_for_all_that_is_drawn_in_it() {
    for query in ["start-escape&invincible", "start-escape=city&invincible"] {
        let asked = nothing_is_drawn_that_was_not_asked_for(query);
        for hers in ["mother_carrying", "interior", "escape_rooms"] {
            assert!(asked.contains(hers), "{query}: {hers}");
        }
        assert!(!asked.contains("father_carrying"), "{query}");
    }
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
