use super::*;

/// A day is said by what ended it, and one that nothing ended but her door by its number.
#[test]
fn a_days_end_is_about_its_cause_or_else_the_day() {
    let ended = |cause: &str| Told::DayEnded {
        day: 3,
        result: base::DayResult::Won,
        cause: cause.to_owned(),
        elapsed: 60.0,
    };
    assert_eq!(ended("car").about(), "car");
    assert_eq!(ended("").about(), "3");
}
