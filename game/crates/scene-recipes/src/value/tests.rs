use super::*;

fn json(text: &str) -> Json {
    Json::parse(text).expect("the test writes good JSON")
}

#[test]
fn a_value_is_written_as_the_engine_writes_it() {
    for (value, expected) in [
        ("[1, 2]", "[1.0, 2.0]"),
        (r#""a""#, "a"),
        (r#"["a", true, null]"#, r#"["a", true, <null>]"#),
        (r#"{"a": 1}"#, r#"{ "a": 1.0 }"#),
        ("{}", "{  }"),
    ] {
        assert_eq!(written(Some(&json(value))), expected);
    }
    assert_eq!(written(None), "<null>");
}

#[test]
fn a_tuple_is_as_many_finite_numbers() {
    assert!(is_tuple(Some(&json("[1, 2]")), 2, true));
    assert!(is_tuple(Some(&json("[1.5, 2]")), 2, false));
    assert!(!is_tuple(Some(&json("[1.5, 2]")), 2, true));
    assert!(!is_tuple(Some(&json("[1]")), 2, false));
    assert!(!is_tuple(Some(&json(r#"["1", 2]"#)), 2, false));
    assert!(!is_tuple(Some(&json("[1e999, 2]")), 2, false));
    assert!(!is_tuple(None, 0, false));
}

#[test]
fn a_bound_is_met_at_its_ends_and_refused_past_them() {
    let said = |value: &str, integral: bool| {
        let mut errors = Vec::new();
        within(Some(&json(value)), "a", (1.0, 2.0), integral, &mut errors);
        errors
    };
    assert!(said("1", true).is_empty() && said("2", true).is_empty());
    assert_eq!(said("0.5", false), ["a must be between 1.0 and 2.0"]);
    assert_eq!(said("2.5", false), ["a must be between 1.0 and 2.0"]);
    assert_eq!(
        said("1.5", true),
        ["a must be an integer between 1.0 and 2.0"]
    );
    assert_eq!(said("true", false), ["a must be numeric"]);
}

#[test]
fn what_counts_as_yes_is_what_the_old_game_takes_for_it() {
    let yes = |value: &str| counts_as_yes(&json(&format!(r#"{{"a": {value}}}"#)), "a");
    for value in ["true", "1", "0.5", r#""x""#, "[0]", r#"{"b": 0}"#] {
        assert!(yes(value), "{value}");
    }
    for value in ["false", "0", r#""""#, "[]", "{}", "null"] {
        assert!(!yes(value), "{value}");
    }
    assert!(!counts_as_yes(&json("{}"), "a"));
}

#[test]
fn a_number_is_cut_as_the_old_int_cut_it() {
    let int = |value: &str| int_or(Some(&json(value)), 7);
    assert_eq!((int("2.7"), int("-2.7")), (2, -2));
    assert_eq!((int("1e300"), int("-1e300")), (i64::MIN, i64::MIN));
    assert_eq!((int(r#""2""#), int_or(None, 7)), (7, 7));
}
