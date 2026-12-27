use super::*;

#[test]
fn a_thing_is_named_by_its_case_and_one_with_no_name_says_nothing() {
    let zero = Cell::new(0, 0);
    let line = line_for("walk_wide", zero, "cross", "yeller");
    assert!(line.starts_with("That guy ") && line.ends_with("I'll cross the street."));
    assert_eq!(line_for("walk_wide", zero, "cross", "nobody"), "");
    assert_eq!(line_for("walk_wide", zero, "", "yeller"), "");
}

#[test]
fn the_wrong_way_says_what_its_arrow_and_its_street_allow() {
    let left = Cell::new(-1, 0);
    let none = line_for("back_to_route", Cell::new(0, 0), SHUT_WAY, "");
    assert_eq!(none, texts::THOUGHT_WRONG_WAY_NO_ARROW);
    assert_eq!(
        line_for("back_to_route", left, SHUT_WAY, ""),
        texts::THOUGHT_WRONG_WAY
    );
    assert_eq!(
        line_for("back_to_route", left, "", ""),
        texts::THOUGHT_OFF_THE_PLAN
    );
}
