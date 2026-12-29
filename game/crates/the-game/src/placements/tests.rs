//! The placement probe over the game's own cities, since what it measures is what the whole game places: the
//! measurement itself, left out of a run of the tests, and one day of one city that keeps it working.

use super::*;
use crate::tried::table;
use base::BlockerRole;
use rows::event_rules::role_for;

fn made() -> Rc<Made> {
    Rc::new(Made::of(&table()).expect("the table is read"))
}

#[test]
fn a_day_is_counted_whole_the_units_drawn_after_dawn_included() {
    let mut count = DayCount::default();
    count.take(&made(), 3, BASE);
    assert!(count.drawn > 0, "the units are drawn");
    assert!(count.placed > count.drawn / 2, "{}", count.placed);
    assert_eq!(count.by_view.values().sum::<u32>(), count.placed);
    assert_eq!(count.by_kind.values().sum::<u32>(), count.placed);
    let lines = count.lines(3, 1);
    assert_eq!(
        lines[0],
        format!("RD 3 1 {} {}", count.placed, count.moments)
    );
    assert_eq!(lines.len(), 1 + count.by_view.len() + count.by_kind.len());
}

#[test]
fn each_city_draws_its_events_on_a_stream_of_its_own() {
    let made = made();
    let stream = |city_seed| {
        let (_, run, today) = planned(&made, 3, city_seed);
        run.day_rng(3, today.spec.events_stream()).seed()
    };
    assert_ne!(stream(BASE), stream(BASE + STEP));
}

/// `tools/game.sh placements [CITIES]`: every day of the run in that many cities, then the role of each row on each day.
#[test]
#[ignore = "a measurement and no rule: tools/game.sh placements"]
fn what_each_day_places() {
    let cities: i64 = std::env::var("PLACEMENT_CITIES")
        .map_or(Ok(18), |said| said.parse())
        .expect("PLACEMENT_CITIES is a number");
    let made = made();
    // The test's own name is printed without a line's end, and the comparer reads whole lines.
    println!();
    let days = base::tuning::RUN_LENGTH_DAYS;
    for day in 1..=days {
        let mut count = DayCount::default();
        for city in 0..cities {
            count.take(&made, day, BASE + city * STEP);
        }
        println!("{}", count.lines(day, cities).join("\n"));
    }
    let config = words::run_config("");
    let city = City::of_a_seed(BASE, &config, &made, &mut RunTrace::new()).expect("a city");
    for day in 1..=days {
        for row in city.rows.all() {
            let role = match role_for(row, day) {
                BlockerRole::Wall => 1,
                BlockerRole::Friction => 2,
                BlockerRole::SetPiece | BlockerRole::None => continue,
            };
            println!("ROLE {day} {} {role}", row.id());
        }
    }
}

mod fields;
