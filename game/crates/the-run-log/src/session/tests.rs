//! A walk's head, its plan lines and its end.

use super::*;
use crate::testing::{Rig, split};
use base::{Cell, StreetId, Vec2};
use facts::{ClosureKind, EventPlan, RoadClosure};
use ports::{DaysPlans, FakePage};

fn opened() -> Book {
    let mut book = Book::default();
    book.open(true, "STAMP", "VERSION", &[]);
    book.take_lines();
    book
}

const DAY: Heading<'static> = Heading::Day {
    day: 4,
    act: 2,
    run_seed: 71,
    city_seed: 82,
    length: 210.0,
};

#[test]
fn a_day_is_headed_by_its_number_act_seeds_and_length_and_a_section_by_its_title() {
    let mut book = opened();
    world_stands(&mut book, DAY, false);
    let section = Heading::Section {
        day: 15,
        title: "Escape the building",
        run_seed: 71,
        length: 180.0,
    };
    world_stands(&mut book, section, true);
    assert_eq!(
        book.take_lines(),
        [
            "",
            "day 4  act 2  run seed 71  city seed 82  length 210.0s",
            "",
            "day 15 Escape the building  run seed 71  length 180.0s  invincible, clock stands still (every line reads 0.0)",
        ]
    );
}

/// The lines a day writes once it is planned, as kind and words.
fn planned(rig: &Rig, closes: bool, in_a_city: bool) -> (Vec<(String, String)>, FakePage) {
    let mut book = opened();
    let mut observer = Observer::new();
    let mut page = FakePage::default();
    let now = rig.now();
    let streets = rig.streets();
    let mut walk = rig.walk(&now, &streets);
    if !in_a_city {
        walk.city = None;
        walk.streets = None;
    }
    day_planned(&mut book, &mut observer, &walk, closes, false, &mut page);
    let lines = book.take_lines();
    (lines.iter().map(|line| split(line)).collect(), page)
}

#[test]
fn a_day_that_closes_streets_says_what_is_shut_where_the_calm_is_and_what_is_out() {
    let mut rig = Rig::new();
    let key = StreetId {
        junction: Cell::new(1, 0),
        runs_up: true,
    };
    let street = *rig.map.street_network().by_key(key).expect("a street");
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, street);
    let words = closure.street_words();
    rig.closures = vec![closure];
    let all = rig.rows.all();
    let (first, second) = (all[0].clone(), all[1].clone());
    for def in [&second, &first, &second] {
        rig.plans.add(EventPlan::new(def, Vec2::INF, &[]));
    }
    let (lines, page) = planned(&rig, true, true);
    let kinds: Vec<&str> = lines.iter().map(|(kind, _)| kind.as_str()).collect();
    assert_eq!(kinds, ["plan", "plan", "plan", "start"]);
    assert!(lines[0].1.starts_with("closed: ") && lines[0].1.contains(&words));
    assert!(lines[1].1.starts_with("calm: "));
    let mut out = [first.id().to_owned(), format!("{} x2", second.id())];
    out.sort();
    assert_eq!(lines[2].1, format!("events: {}", out.join(", ")));
    assert_eq!(page.maps.len(), 1);

    let (lines, page) = planned(&Rig::new(), true, true);
    assert_eq!(lines[2].1, "events: none");
    assert_eq!(page.maps.len(), 1);
}

#[test]
fn a_day_that_closes_nothing_and_a_walk_in_no_city_have_no_plan_lines() {
    let (lines, page) = planned(&Rig::new(), false, true);
    assert_eq!(lines.len(), 1, "{lines:?}");
    assert_eq!(lines[0].0, "start");
    assert_eq!(
        page.maps.len(),
        1,
        "a city is drawn whatever the day closes"
    );
    let (lines, page) = planned(&Rig::new(), true, false);
    assert_eq!(lines.len(), 1, "{lines:?}");
    assert!(page.maps.is_empty());
}

#[test]
fn with_no_run_open_nothing_is_written_drawn_or_asked_for() {
    let rig = Rig::new();
    let (mut book, mut observer, mut page) =
        (Book::default(), Observer::new(), FakePage::default());
    let now = rig.now();
    let streets = rig.streets();
    let walk = rig.walk(&now, &streets);
    world_stands(&mut book, DAY, false);
    day_planned(&mut book, &mut observer, &walk, true, false, &mut page);
    day_ended(
        &mut book,
        &mut observer,
        &walk,
        (DayResult::LostCrying, "", ""),
        &mut page,
    );
    picture_asked(&mut book, "x", &mut page);
    assert!(book.take_lines().is_empty());
    assert!(page.lines.is_empty() && page.pictures.is_empty() && page.maps.is_empty());
}

#[test]
fn a_day_ended_takes_no_further_time() {
    let rig = Rig::new();
    let mut book = opened();
    world_stands(&mut book, DAY, false);
    let now = rig.now();
    let streets = rig.streets();
    let walk = rig.walk(&now, &streets);
    let (mut observer, mut page) = (Observer::new(), FakePage::default());
    book.set_clock(9.0);
    day_ended(
        &mut book,
        &mut observer,
        &walk,
        (DayResult::Won, "", ""),
        &mut page,
    );
    book.set_clock(30.0);
    assert_eq!(book.clock(), 9.0);
}

#[test]
fn a_picture_asked_for_is_a_line_and_is_asked_of_the_page() {
    let mut book = opened();
    let mut page = FakePage::default();
    picture_asked(&mut book, "the corner", &mut page);
    picture_asked(&mut book, "the corner", &mut page);
    let line = "   0.0  shot     asked for a picture at the corner";
    assert_eq!(book.take_lines(), [line, line]);
    assert_eq!(page.pictures, ["asked-attempt1", "asked-attempt1"]);
}
