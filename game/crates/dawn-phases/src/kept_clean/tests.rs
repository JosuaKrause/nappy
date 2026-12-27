use super::keep_one_calm_area_clean;
use crate::Made;
use crate::hand::{Day, OTHER_PARK, PARK, THIRD_PARK};
use base::Cell;
use facts::CalmAreas;

/// The area kept clean once a busker stands in each of `spoiled`, once for each time it is named.
fn kept(day: &Day, spoiled: &[Cell]) -> Cell {
    day.lend(|given| {
        let mut made = Made::new(given);
        for &block in spoiled {
            let inside = day.map.calm_area_rect(block).center();
            made.add(day.plan("busker", day.middle_of(inside)));
        }
        keep_one_calm_area_clean(given, &mut made);
        made.kept_clean()
    })
}

/// Day 5 with every park used, `PARK` the last one.
fn all_used() -> Day {
    let mut day = Day::new(5);
    day.used = vec![PARK, OTHER_PARK, THIRD_PARK];
    day
}

#[test]
fn none_is_set_aside_while_a_park_of_the_act_is_unused() {
    let mut day = Day::new(5);
    day.used = vec![PARK, OTHER_PARK];
    assert_eq!(kept(&day, &[]), CalmAreas::NONE);
}

#[test]
fn of_parks_all_used_the_one_used_longest_ago_stays_clean() {
    assert_eq!(kept(&all_used(), &[]), THIRD_PARK);
}

#[test]
fn a_park_something_spoils_already_is_passed_over() {
    assert_eq!(kept(&all_used(), &[THIRD_PARK]), OTHER_PARK);
}

#[test]
fn where_each_is_spoiled_the_least_spoiled_stays() {
    let spoiled = [THIRD_PARK, THIRD_PARK, OTHER_PARK, PARK, PARK];
    assert_eq!(kept(&all_used(), &spoiled), OTHER_PARK);
    let even = [THIRD_PARK, OTHER_PARK, PARK];
    assert_eq!(
        kept(&all_used(), &even),
        THIRD_PARK,
        "of equals the one used longest ago"
    );
}

#[test]
fn a_walk_that_keeps_no_calm_clean_sets_none_aside() {
    let mut day = all_used();
    day.spec = rows::DaySpec::for_section(2, 200.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG);
    assert_eq!(kept(&day, &[]), CalmAreas::NONE);
}
