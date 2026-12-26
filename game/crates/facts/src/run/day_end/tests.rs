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
    assert_eq!(
        hard_fail("car_strike", "pelican"),
        "car",
        "a car strike is a car whatever is named as having struck her"
    );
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

/// What a `DayEnd` can be asked beside what it began with, each a yes or no, in the order: shows its cause, a cause
/// in view, a section, the escape, the run sent back, the run over.
fn marked(end: &DayEnd) -> [bool; 6] {
    [
        end.shows_its_cause(),
        end.has_a_cause_in_view(),
        end.ends_a_section(),
        end.continues_into_the_escape(),
        end.sends_the_run_back(),
        end.ends_the_run(),
    ]
}

#[test]
fn a_days_end_holds_what_it_ended_with_and_has_nothing_marked() {
    let end = DayEnd::new(DayResult::LostCrying, "too loud", 71.5, 2);
    assert_eq!(end.outcome(), DayResult::LostCrying);
    assert_eq!(end.loss_reason(), "too loud");
    assert_eq!(end.lasted_seconds(), 71.5);
    assert_eq!(end.exit_taken(), 2);
    assert_eq!(marked(&end), [false; 6]);
    assert_eq!(end.cause_body(), None);
}

#[test]
fn each_mark_sets_its_own_question_and_no_other() {
    type Mark = fn(&mut DayEnd);
    let marks: [(Mark, usize); 5] = [
        (DayEnd::mark_to_show_its_cause, 0),
        (DayEnd::mark_a_section, 2),
        (DayEnd::mark_continuing_into_the_escape, 3),
        (DayEnd::mark_sending_the_run_back, 4),
        (DayEnd::mark_ending_the_run, 5),
    ];
    for (mark, asked) in marks {
        let mut end = DayEnd::new(DayResult::Won, "", 0.0, -1);
        mark(&mut end);
        let mut expected = [false; 6];
        expected[asked] = true;
        assert_eq!(marked(&end), expected, "mark {asked}");
    }
}

#[test]
fn a_cause_stands_where_it_was_marked_with_its_body_where_it_has_one() {
    let mut end = DayEnd::new(DayResult::LostHardFail, "", 3.0, -1);
    let at = Vec2 { x: 40.0, y: 8.0 };
    end.mark_caused_at(at, Some(&CauseBody::Car(12)));
    assert_eq!(marked(&end), [false, true, false, false, false, false]);
    assert_eq!(end.cause_stands_at(), at);
    assert_eq!(end.cause_body(), Some(CauseBody::Car(12)));
    end.mark_caused_at(at, None);
    assert_eq!(end.cause_body(), None);
}

#[test]
fn a_group_that_landed_nothing_is_still_the_one_named() {
    assert_eq!(crying(&[("crowd", 0.0)]), "crowd");
}

#[test]
fn a_name_of_two_words_is_hyphenated_whichever_way_it_came() {
    assert_eq!(hard_fail("cyclist", "snow_plow"), "snow-plow");
    assert_eq!(hard_fail("snow_plow", ""), "snow-plow");
}
