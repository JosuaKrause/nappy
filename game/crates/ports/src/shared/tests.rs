use super::WarningClock;

#[test]
fn a_warning_that_is_held_is_over_as_much_later() {
    let mut clock = WarningClock::default();
    assert!(!clock.has_run(100.0), "one that never began is never over");
    clock.start(10.0, 2.0);
    clock.hold(0.5);
    assert!(!clock.has_run(12.25));
    assert!((clock.left(12.25) - 0.25).abs() < 1e-12);
    assert!(clock.has_run(12.5));
}
