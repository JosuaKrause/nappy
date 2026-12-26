//! `tests/test_loss_lines.gd`, carried over: every way a day can end has its own line on the loss screen.
//!
//! **Why it stands beside the catalogue**: the guarantee is between the two, that the id a day ends by always has a line
//! of its own, and neither module's own test sees an id the other adds. A row added to the catalogue that ends the day
//! or drives is held to the table here with no list to extend.

use super::{DAY_LOST_CRYING, DAY_LOST_DEFAULT, HARD_FAIL_TEXT, crying_reason, nerve_stars};
use crate::day_spec::DaySpec;
use crate::{EventCatalogue, EventDef};
use base::{CitySizes, StreetLattice, tuning};
use std::collections::BTreeSet;
use std::rc::Rc;

fn has_a_line(id: &str) -> bool {
    HARD_FAIL_TEXT.iter().any(|&(known, _)| known == id)
}

/// The id of every row the game can end a day by.
fn ending_row_ids() -> BTreeSet<&'static str> {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let mut candidates: Vec<Rc<EventDef>> = Vec::new();
    for def in rows.all() {
        for level in 0..EventCatalogue::heat_levels() {
            candidates.push(rows.heated(def, level));
        }
    }
    let charging_dog = rows
        .by_id("charging_dog")
        .expect("the catalogue has a charging dog");
    candidates.extend([
        rows.escape_roadblock(),
        Rc::clone(rows.task_guard()),
        Rc::clone(rows.task_guard_sent()),
        Rc::clone(rows.building_fire()),
        Rc::clone(rows.explosion_outside()),
        rows.lesson_of(&charging_dog),
        Rc::clone(rows.escape_van()),
    ]);
    for id in ["policeman_giving_chase", "guardsman_giving_chase"] {
        candidates.push(rows.by_id(id).expect("the catalogue has the pursuers"));
    }
    let spec = DaySpec::for_day(10, tuning::DAY_LENGTH_SECONDS);
    let mut found = BTreeSet::new();
    for def in &candidates {
        // A car that drives strikes her without its field ending the day, and the id it is named by is the cause.
        if def.ends_the_day() || def.drives() {
            found.insert(def.loss_named_as());
        }
        // A man a vehicle lets out whose catch ends the day is named by his vehicle where it says so.
        if def.lets_out() > 0 {
            let man = rows.man_out_of(def, &spec);
            if man.ends_the_day() {
                found.insert(man.loss_named_as());
            }
        }
    }
    found
}

#[test]
fn every_row_that_ends_the_day_has_a_line_of_its_own() {
    let ids = ending_row_ids();
    assert!(
        ids.contains("roadblock"),
        "the roadblock's guard is among the endings"
    );
    for id in ids {
        assert!(has_a_line(id), "a catch by '{id}' says it went wrong");
    }
}

/// The crowd's car (`Crowd.CAR_STRIKE`) and the park cordon (`ParkCordon.TRAPPED`), which are no rows.
#[test]
fn the_endings_that_are_no_rows_have_lines_of_their_own() {
    for id in ["car_strike", "park_cordon"] {
        assert!(has_a_line(id), "{id}");
    }
}

#[test]
fn every_crying_group_says_what_wore_her_down() {
    let mut seen: Vec<String> = Vec::new();
    for group in ["crowd", "traffic", "self"] {
        let line = crying_reason(group);
        assert!(line != DAY_LOST_CRYING && line != DAY_LOST_DEFAULT && !seen.contains(&line));
        assert!(line.starts_with("She started crying. "), "{line}");
        seen.push(line);
    }
    assert_eq!(crying_reason("cyclist"), DAY_LOST_CRYING);
}

#[test]
fn nerves_are_shown_as_stars_and_never_as_a_count() {
    assert_eq!(nerve_stars(3), "***");
    assert_eq!(nerve_stars(0), "-");
    assert!(!nerve_stars(5).contains(char::is_numeric));
}
