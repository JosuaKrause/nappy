//! Where a house may burn and which streets are kept open for its engine, on the drawn city: the old
//! `tests/test_fire_streets.gd`.

use super::*;
use crate::drawn::{City, city, city_with, key, rows, tree_along, tree_with};
use base::tuning::{DAY_LENGTH_SECONDS, RUN_LENGTH_DAYS};
use facts::map::street_network::Segment;
use facts::{FoundCorridor, PrecinctSpan};
use rows::DaySpec;

/// A row of streets running across with houses above it.
const ROW: i32 = 4;

/// The first day on which a house burns.
fn fire_day() -> i64 {
    let rows = rows();
    (1..=RUN_LENGTH_DAYS)
        .find(|&day| a_house_burns_on(&rows, day))
        .expect("a house burns on some day")
}

fn planned(city: &City, walked: &[StreetId], day: i64, region: &RegionPlan) -> FireStreets {
    let spec = DaySpec::for_day(day, DAY_LENGTH_SECONDS);
    let tree = tree_along(city, walked);
    let day = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    crate::plan_fire_streets(day, &rows(), city.now(), region)
}

fn across(x: i32) -> StreetId {
    key(x, ROW, false)
}

fn open(fires: &FireStreets) -> Vec<StreetId> {
    let mut found: Vec<StreetId> = fires.kept_open.iter().copied().collect();
    found.sort_by_key(|street| (street.junction.y, street.junction.x));
    found
}

#[test]
fn a_house_burns_on_a_street_across_her_routes_with_three_in_a_row_kept_open() {
    let city = city();
    let up = key(5, ROW, true);
    let fires = planned(&city, &[across(5), up], fire_day(), &RegionPlan::new());
    assert!(fires.may_burn.has(&across(5)));
    assert!(
        !fires.may_burn.has(&up),
        "no house stands above a street that runs up"
    );
    assert_eq!(open(&fires), [across(4), across(5), across(6)]);
    assert!(!fires.may_burn.has(&across(4)), "no route runs on it");
}

#[test]
fn the_row_kept_opens_the_fewest_streets_more_and_runs_inward_at_the_edge() {
    let city = city();
    let day = fire_day();
    let walked = [across(4), across(5), across(6)];
    assert_eq!(
        open(&planned(&city, &walked, day, &RegionPlan::new())),
        walked
    );
    let at_the_edge = planned(&city, &[across(0)], day, &RegionPlan::new());
    assert_eq!(open(&at_the_edge), [across(0), across(1), across(2)]);
}

#[test]
fn no_row_reaches_over_a_wall_a_door_or_a_precinct() {
    let city = city();
    let day = fire_day();
    let mut region = RegionPlan::new();
    region.add_wall(city.street(4, ROW, false));
    let beside_a_wall = planned(&city, &[across(5)], day, &region);
    assert_eq!(open(&beside_a_wall), [across(5), across(6), across(7)]);
    region.add_door(city.street(6, ROW, false));
    assert!(planned(&city, &[across(5)], day, &region).is_empty());
    let paved = city_with(&[], |draft| {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: i64::from(ROW),
            from_block: 3,
            to_block: 4,
        });
    });
    let precinct: Vec<Segment> = paved
        .map
        .street_network()
        .segments()
        .iter()
        .filter(|segment| paved.map.is_a_precinct(segment))
        .copied()
        .collect();
    let first = precinct.first().expect("a precinct").key();
    let fires = planned(&paved, &[first, across(5)], day, &RegionPlan::new());
    assert!(
        !fires.may_burn.has(&first),
        "no house burns on a pedestrian street"
    );
    for street in open(&fires) {
        assert!(precinct.iter().all(|paved| paved.key() != street));
    }
    assert!(!fires.is_empty());
}

#[test]
fn a_day_without_a_fire_keeps_nothing_open_and_a_route_below_the_houses_alone_counts() {
    let city = city();
    let rows = rows();
    let quiet = (1..=RUN_LENGTH_DAYS)
        .find(|&day| !a_house_burns_on(&rows, day))
        .expect("a day without a fire");
    assert!(planned(&city, &[across(5)], quiet, &RegionPlan::new()).is_empty());
    let top = key(5, 0, false);
    assert!(
        planned(&city, &[top], fire_day(), &RegionPlan::new()).is_empty(),
        "nothing stands above the city's first street"
    );
}

#[test]
fn no_house_burns_on_the_streets_round_her_block_while_they_are_kept_clear() {
    let city = city();
    let rows = rows();
    let beside_home = key(2, 5, false);
    for day in 1..=RUN_LENGTH_DAYS {
        if !a_house_burns_on(&rows, day) {
            continue;
        }
        let clear = DaySpec::for_day(day, DAY_LENGTH_SECONDS).keeps_the_home_streets_clear();
        let fires = planned(&city, &[beside_home], day, &RegionPlan::new());
        assert_eq!(fires.may_burn.has(&beside_home), !clear, "day {day}");
    }
}

#[test]
fn a_route_on_the_sidewalk_away_from_the_houses_burns_none() {
    let city = city();
    let spec = DaySpec::for_day(fire_day(), DAY_LENGTH_SECONDS);
    let tree = tree_with(&city, &[across(5)], true, FoundCorridor::default());
    let day = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    assert!(plan(day, &rows(), city.now(), &RegionPlan::new()).is_empty());
}

#[test]
fn no_house_burns_on_a_pedestrian_street_of_one_block() {
    let paved = city_with(&[], |draft| {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: i64::from(ROW),
            from_block: 3,
            to_block: 3,
        });
    });
    for x in 0..11 {
        let street = paved.street(x, ROW, false);
        if paved.map.is_a_precinct(&street) {
            let fires = planned(&paved, &[street.key()], fire_day(), &RegionPlan::new());
            assert!(!fires.may_burn.has(&street.key()));
        }
    }
}

#[test]
fn an_engine_is_given_no_street_that_ends_in_a_pedestrian_crossing_or_is_gone() {
    // A pedestrian street running up crosses the row at the junction between streets 5 and 6.
    let crossed = city_with(&[], |draft| {
        draft.add_precinct(PrecinctSpan {
            runs_up: true,
            corridor: 6,
            from_block: 3,
            to_block: 4,
        });
    });
    for street in [across(5), across(6)] {
        let fires = planned(&crossed, &[street], fire_day(), &RegionPlan::new());
        assert!(fires.is_empty(), "{street:?}");
    }
    let parted = city_with(&[], |draft| draft.mark_street_absent(across(6)));
    let fires = planned(&parted, &[across(5)], fire_day(), &RegionPlan::new());
    assert_eq!(open(&fires), [across(3), across(4), across(5)]);
}

#[test]
fn a_second_fires_row_shares_what_is_kept_open_already() {
    let city = city();
    let walked = [across(4), across(7)];
    let fires = planned(&city, &walked, fire_day(), &RegionPlan::new());
    assert_eq!(
        open(&fires),
        [across(3), across(4), across(5), across(6), across(7)]
    );
}
