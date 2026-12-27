//! Whom each day of the run can bring, asked of the rows themselves, and the sheets that are named for them, on a
//! made-up list of pictures.

use super::*;
use base::tuning::DAY_LENGTH_SECONDS;
use base::{CitySizes, Rect, StreetLattice, Vec2};
use std::rc::Rc;

const DAYS: std::ops::RangeInclusive<i64> = 1..=14;

fn rows() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

fn spec(day: i64) -> DaySpec {
    DaySpec::for_day(day, DAY_LENGTH_SECONDS)
}

fn brought(day: i64) -> Vec<ModelledFigure> {
    who(&rows(), &spec(day))
}

#[test]
fn the_first_day_brings_nobody_who_comes_after_her() {
    let first = brought(1);
    assert!(first.contains(&ModelledFigure::Shouter));
    assert!(first.contains(&ModelledFigure::DogWalker));
    for never in [
        ModelledFigure::Policeman,
        ModelledFigure::Guard,
        ModelledFigure::Robber,
        ModelledFigure::ChargingDog,
    ] {
        assert!(!first.contains(&never), "{never:?}");
    }
}

/// The patrol car drives from the fourth day, and heated it lets its man out in the middle of the picture: no row of that
/// day holds him.
#[test]
fn the_man_a_heated_patrol_car_lets_out_can_come_from_the_day_it_drives() {
    assert!(!brought(2).contains(&ModelledFigure::Policeman));
    assert!(brought(4).contains(&ModelledFigure::Policeman));
}

/// The first task is on the sixth day and whoever has done it is sent a robber, two days before any robber stands in an
/// alley. The package's task, a day later, brings a guard before any guard stands at a barrier.
#[test]
fn whom_a_done_task_sends_can_come_from_the_day_of_the_task() {
    assert!(!brought(5).contains(&ModelledFigure::Robber));
    assert!(brought(6).contains(&ModelledFigure::Robber));
    assert!(!brought(6).contains(&ModelledFigure::Guard));
    assert!(brought(7).contains(&ModelledFigure::Guard));
}

#[test]
fn once_the_guards_walk_the_city_no_policeman_comes() {
    let walk: Vec<i64> = DAYS
        .filter(|&day| spec(day).guards_walk_the_city())
        .collect();
    assert!(!walk.is_empty());
    for day in walk {
        let brought = brought(day);
        assert!(brought.contains(&ModelledFigure::Guard), "day {day}");
        assert!(!brought.contains(&ModelledFigure::Policeman), "day {day}");
    }
}

/// A door under a raised boom sets its guard on her from beside her.
#[test]
fn a_day_with_a_wall_brings_the_doors_guard() {
    for day in DAYS.filter(|&day| spec(day).region_wall_stands()) {
        assert!(brought(day).contains(&ModelledFigure::Guard), "day {day}");
    }
}

#[test]
fn everybody_drawn_from_a_model_is_brought_by_some_day() {
    let all: Vec<ModelledFigure> = DAYS.flat_map(brought).collect();
    let rows = rows();
    for row in rows.all() {
        for figure in modelled(row.look().picture()) {
            assert!(all.contains(figure), "{figure:?} of {}", row.id());
        }
    }
}

fn on_sheet(sheet: u16) -> Region {
    Region {
        sheet: SheetId(sheet),
        rect: Rect::new(0.0, 0.0, 1.0, 1.0),
        at: Vec2::ZERO,
        size: Vec2::new(1.0, 1.0),
        is_by_number: false,
    }
}

/// Every sheet with a picture of him or of his long shadow, each once, and none of somebody who only begins like him.
#[test]
fn the_sheets_of_a_day_are_those_that_hold_its_people_and_their_shadows() {
    let pictures = [
        ("illustrated/shouter/a", on_sheet(1)),
        ("illustrated/shouter/b", on_sheet(1)),
        ("illustrated/shouter/c", on_sheet(2)),
        ("illustrated/long-shadows/shouter_a", on_sheet(3)),
        ("illustrated/shouterer/a", on_sheet(4)),
        ("illustrated/long-shadows/shouterer_a", on_sheet(5)),
        ("illustrated/guard/a", on_sheet(6)),
        ("illustrated/long-shadows/guard_a", on_sheet(7)),
    ];
    let held = |day| {
        let pictures = pictures.iter().map(|(name, region)| (*name, region));
        sheets_of(&rows(), &spec(day), pictures)
    };
    assert_eq!(held(1), [SheetId(1), SheetId(2), SheetId(3)]);
    assert_eq!(held(12), [1, 2, 3, 6, 7].map(SheetId));
}
