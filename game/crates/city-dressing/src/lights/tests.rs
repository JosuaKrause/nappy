use super::*;

#[test]
fn a_light_changes_after_two_to_six_minutes_and_is_counted_from_the_days_change() {
    let turns = LightTurns::new(3);
    let first = Random::new(3).randf_range(0.0, LONGEST_WAIT);
    assert!(!turns.is_changed(false, first - 0.001));
    assert!(
        turns.is_changed(false, first),
        "the change counts from its moment on"
    );
    assert!(
        !turns.is_changed(true, first),
        "the day's light changed over: counted anew"
    );
    assert!(!turns.is_changed(true, first + LEAST_WAIT - 1.0));
    assert!(turns.is_changed(true, first + LONGEST_WAIT));
}
