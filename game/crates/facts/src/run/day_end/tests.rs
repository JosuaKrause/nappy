//! What a lost day is called, carried over from `tests/test_loss_cause.gd`.

use super::*;

fn landed(entries: &[(&str, f64)]) -> OrderedMap<String, f64> {
    entries
        .iter()
        .map(|&(name, points)| (name.to_owned(), points))
        .collect()
}

fn hard_fail(reason: &str, struck_by: &str) -> String {
    LossCause::of(DayResult::LostHardFail, reason, struck_by, &landed(&[]))
}

fn crying(entries: &[(&str, f64)]) -> String {
    LossCause::of(DayResult::LostCrying, "", "", &landed(entries))
}

#[test]
fn a_hard_fail_is_named_by_what_struck_her() {
    assert_eq!(hard_fail("car_strike", ""), "car");
    assert_eq!(hard_fail("charging_dog", ""), "charging-dog");
    assert_eq!(hard_fail("roadblock", ""), "roadblock");
    assert_eq!(hard_fail("night_raid", ""), "night-raid");
    assert_eq!(hard_fail("alley_robbery", ""), "alley-robbery");
}

#[test]
fn a_crying_day_is_named_by_the_group_that_landed_the_most() {
    assert_eq!(
        crying(&[("homeless_yeller", 12.0), ("crowd", 4.0)]),
        "homeless-yeller"
    );
    assert_eq!(crying(&[("crowd", 6.0), ("traffic", 9.0)]), "traffic");
    assert_eq!(crying(&[("leaf_blower", 3.0)]), "leaf-blower");
    assert_eq!(
        crying(&[("crowd", 5.0), ("construction", 5.0)]),
        "construction",
        "a tie takes the alphabetically first"
    );
    assert_eq!(crying(&[]), "self", "an empty window is her own share");
}

#[test]
fn the_pelican_is_named_and_not_its_row() {
    assert_eq!(hard_fail("cyclist", "pelican"), "pelican");
    assert_eq!(hard_fail("cyclist", "cyclist"), "cyclist");
    assert_eq!(hard_fail("cyclist", ""), "cyclist");
}

#[test]
fn only_the_inputs_of_its_result_are_read() {
    let groups = landed(&[("crowd", 2.0), ("traffic", 7.0)]);
    for result in [DayResult::Won, DayResult::LostTimeout] {
        assert_eq!(LossCause::of(result, "car_strike", "x", &groups), "");
    }
    assert_eq!(
        LossCause::of(DayResult::LostHardFail, "car_strike", "", &groups),
        "car"
    );
    assert_eq!(
        LossCause::of(DayResult::LostCrying, "car_strike", "pelican", &groups),
        "traffic"
    );
}

#[test]
fn only_a_car_or_a_row_is_one_thing_to_show() {
    for named in ["car", "pelican", "charging-dog", "night-raid"] {
        assert!(LossCause::names_one_thing(named), "{named}");
    }
    for named in ["crowd", "traffic", "self", ""] {
        assert!(!LossCause::names_one_thing(named), "'{named}'");
    }
}
