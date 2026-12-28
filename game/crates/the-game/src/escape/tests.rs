//! The two sections as days, planned on the recorded city: a real one, since what is held is what the parts of a dawn make of
//! it together.

use super::*;
use crate::tried::{read, table};
use crate::words::run_config;
use base::CityExit;

fn last_night(prepare: impl FnOnce(&mut RunState)) -> (City, RunState, Rc<Made>) {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let city = City::of_a_file(&text, &run_config(""), &made).expect("the city is read");
    let mut run = crate::run_of(4242, &run_config(""));
    run.header_mut().set_day(base::tuning::RUN_LENGTH_DAYS);
    prepare(&mut run);
    (city, run, made)
}

fn in_the_city(city: &mut City, run: &mut RunState, made: &Made) -> Day {
    day_in_the_city(city, run, &run_config(""), made, &mut RunTrace::new())
}

fn placed(day: &Day) -> Vec<(String, Vec2)> {
    let plans = day.planned.plan().plans().iter();
    plans
        .map(|plan| (plan.row_id().to_string(), plan.placed_at()))
        .collect()
}

/// The number a run's save holds for its section names that section, both ways.
#[test]
fn a_run_says_its_section() {
    let (_, mut run, _) = last_night(|_| {});
    for section in [Section::None, Section::Building, Section::City] {
        run.facts_mut().set_escape_section(section as i64);
        assert_eq!(section_of(&run), section);
    }
}

/// Every try finds the same streets, on the ground another day has held and shut as on a new one.
#[test]
fn a_try_after_another_finds_the_same_streets() {
    let (mut city, mut run, made) = last_night(|_| {});
    let first = placed(&in_the_city(&mut city, &mut run, &made));
    assert_eq!(placed(&in_the_city(&mut city, &mut run, &made)), first);
    let (mut city, mut run, made) = last_night(|_| {});
    Day::dawn(
        &mut city,
        &mut run,
        &run_config(""),
        &made,
        None,
        &mut RunTrace::new(),
    );
    assert_eq!(placed(&in_the_city(&mut city, &mut run, &made)), first);
}

/// The streets of the last night know no task and no mark of the run: neither changes what stands in them.
#[test]
fn what_the_run_has_done_moves_nothing_in_the_streets() {
    let (mut city, mut run, made) = last_night(|_| {});
    let first = placed(&in_the_city(&mut city, &mut run, &made));
    let (mut city, mut run, made) = last_night(|run| {
        run.resistance_mut()
            .set_progress(base::tuning::RESISTANCE_GOAL);
        run.add_scar("impact_crater", Vec2::new(1000.0, 1000.0));
    });
    assert_eq!(placed(&in_the_city(&mut city, &mut run, &made)), first);
}

/// It is won at the two ways out, nobody is in its parks, no street is shut, and no routes are grown.
#[test]
fn the_citys_section_is_a_night_with_two_ways_out() {
    let (mut city, mut run, made) = last_night(|_| {});
    let day = in_the_city(&mut city, &mut run, &made);
    let exits = day.spec.exit_points();
    for exit in [CityExit::Tunnel, CityExit::Bridge] {
        assert_eq!(
            exits.get(&exit),
            EscapeRoute::thresholds(&city.map).get(&exit)
        );
    }
    assert!(day.spec.exit_road_px() > 0.0 && day.spec.exit_row_px() > 0.0);
    day.lay(&mut city, &run, &made, day.planned.plan().plans());
    assert_eq!(city.park_people.places().count(), 0);
    assert!(day.streets.closures().is_empty() && day.streets.routes().is_none());
    assert_eq!(day.left(), 0.0, "it is night all along");
    assert!(!day.planned.plan().belongs_to_a_day());
}

/// The building is planned with everything that lives in it, and she stands where she is put with the baby on her arm.
#[test]
fn the_buildings_section_has_everything_that_lives_in_it() {
    let (mut city, run, _) = last_night(|_| {});
    let config = run_config("");
    let building = Building::new(config.ground_rule().clone());
    let day = day_in_the_building(&mut city, &building, (&run, &config), building.start());
    let plans = building.plans_of_the_building(&city.rows);
    assert_eq!(day.planned.plan().plans().len(), plans.len());
    assert_eq!(day.her.now().place, building.start());
    assert!(day.her.seen().is_carrying);
}

/// What shuts the streets off her two ways is a fixed part of the night's city and none of its events.
#[test]
fn what_shuts_the_streets_stands_as_a_seal() {
    let (mut city, mut run, made) = last_night(|_| {});
    let day = in_the_city(&mut city, &mut run, &made);
    let plans = day.planned.plan().plans().iter();
    let wrecks = plans.filter(|plan| plan.row_id() == "burnt_out_car");
    assert!(wrecks.filter(|plan| plan.is_a_fixed_part()).count() > 10);
}
