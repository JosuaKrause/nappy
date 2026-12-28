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

/// Whether the day of `spec` asks for this very row.
fn asks_for(rows: &EventCatalogue, spec: &DaySpec, wanted: &Rc<EventDef>) -> bool {
    met(rows, spec).iter().any(|row| Rc::ptr_eq(row, wanted))
}

fn row(rows: &EventCatalogue, id: &str) -> Rc<EventDef> {
    rows.by_id(id).expect("the catalogue has it")
}

/// Once a crew has pasted, a torn poster sends the man on foot after her. No day's streets hold him and no task sends
/// him, so the tear is why days 4 to 6 bring a policeman, whatever a patrol car of those days could do when heated.
#[test]
fn whom_a_torn_poster_sends_can_come_from_the_day_the_crews_paste() {
    let rows = rows();
    let crew = row(&rows, "poster_crew");
    let first = DAYS.clone().find(|&day| crew.available_on(day));
    let first = first.expect("a crew pastes on some day");
    assert!(first > 1);
    for day in DAYS {
        let spec = spec(day);
        let man = rows.on_foot_on(&spec);
        assert_eq!(asks_for(&rows, &spec, &man), day >= first, "day {day}");
    }
}

/// The escape shows the posters and sends nobody for one.
#[test]
fn a_walk_that_sends_nobody_for_a_poster_does_not_ask_for_him() {
    let rows = rows();
    let spec = DaySpec::for_section(2, 60.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG);
    assert!(!spec.sends_a_pursuer_for_a_torn_poster());
    assert!(!asks_for(&rows, &spec, &rows.on_foot_on(&spec)));
}

#[test]
fn every_vehicle_of_a_day_that_lets_somebody_out_has_its_man_asked_for() {
    let rows = rows();
    let mut asked = 0;
    for day in DAYS {
        let spec = spec(day);
        for heat in 0..=EventCatalogue::heat_levels() {
            let vehicles = rows.available_on(day, heat).into_iter();
            for vehicle in
                vehicles.filter(|one| one.investigates() || one.takes_a_passer_by_by().is_some())
            {
                let man = rows.man_out_of(&vehicle, &spec);
                assert!(
                    asks_for(&rows, &spec, &man),
                    "{} on day {day}",
                    vehicle.id()
                );
                asked += 1;
            }
        }
    }
    assert!(asked > 0);
}

/// The first task is on the sixth day: a robber waits at its chalk mark, two days before any robber stands in an alley
/// of himself, and whoever has done it is sent one. The package's task, a day later, brings a guard before any guard
/// stands at a barrier, and day 13's guarded roadblock its own man, waiting and sent.
#[test]
fn whom_a_task_brings_can_come_from_the_day_of_the_task() {
    let rows = rows();
    for (who, from) in [
        (rows.mark_guard(), 6),
        (row(&rows, "robber_giving_chase"), 6),
        (row(&rows, "van_guard_giving_chase"), 7),
        (Rc::clone(rows.task_guard()), 13),
        (Rc::clone(rows.task_guard_sent()), 13),
    ] {
        for day in DAYS {
            let is_asked = asks_for(&rows, &spec(day), &who);
            assert_eq!(is_asked, day >= from, "{} on day {day}", who.id());
        }
    }
    assert!(!brought(5).contains(&ModelledFigure::Robber));
    assert!(brought(6).contains(&ModelledFigure::Robber));
    assert!(!brought(6).contains(&ModelledFigure::Guard));
    assert!(brought(7).contains(&ModelledFigure::Guard));
}

/// The region wall's doors have a hut with a guard in it, and one who walks under a raised boom has a guard set on her
/// from beside her.
#[test]
fn a_day_with_a_wall_and_no_other_asks_for_the_hut_and_the_doors_guard() {
    let rows = rows();
    let walls = DAYS.filter(|&day| spec(day).region_wall_stands()).count();
    assert!(walls > 0 && walls < DAYS.count());
    for who in [rows.door_guard(), row(&rows, "checkpoint_hut")] {
        for day in DAYS {
            let spec = spec(day);
            let is_asked = asks_for(&rows, &spec, &who);
            assert_eq!(
                is_asked,
                spec.region_wall_stands(),
                "{} on day {day}",
                who.id()
            );
        }
    }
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

/// A row nobody asks brings somebody whose pictures are not fetched: whoever comes after her, lets somebody out or is
/// drawn from a model is asked for on some day of the run.
#[test]
fn every_row_that_brings_somebody_is_asked_for_on_some_day() {
    // The escape's building alone has the masked man, and the page has no escape yet.
    const OF_THE_ESCAPE: [&str; 1] = ["masked_pursuer"];
    let rows = rows();
    let asked: BTreeSet<&str> = DAYS
        .flat_map(|day| met(&rows, &spec(day)))
        .map(|row| row.id())
        .collect();
    for row in rows.all() {
        let brings = row.pursues()
            || row.investigates()
            || row.takes_a_passer_by_by().is_some()
            || !modelled(row.look().picture()).is_empty();
        if brings && !OF_THE_ESCAPE.contains(&row.id()) {
            assert!(asked.contains(row.id()), "{}", row.id());
        }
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
