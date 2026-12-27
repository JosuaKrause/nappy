use super::*;

#[test]
fn a_day_runs_out_once_its_seconds_are_gone() {
    let mut clock = Clock::starting(10.0, 0.5);
    assert_eq!((clock.seconds_left(), clock.seconds_total()), (5.0, 10.0));
    assert!(!clock.run(4.0, false));
    assert_eq!(clock.fraction_left(), 0.1);
    assert_eq!(clock.seconds_lasted(), 9.0);
    assert!(clock.run(1.0, false));
    assert_eq!(clock.fraction_left(), 0.0);
}

#[test]
fn an_invincible_clock_stands_and_never_runs_out() {
    let mut clock = Clock::starting(10.0, 1.0);
    assert!(!clock.run(20.0, true));
    assert_eq!(clock.seconds_left(), 10.0);
    let mut none_left = Clock::starting(10.0, 0.0);
    assert!(!none_left.run(1.0, true));
    assert_eq!(none_left.seconds_left(), 0.0);
}

#[test]
fn the_light_and_the_shown_hundredths_stay_within_the_day() {
    let mut clock = Clock::starting(10.0, 1.0);
    clock.run(11.0, false);
    assert_eq!((clock.fraction_left(), clock.seconds_lasted()), (0.0, 10.0));
    assert_eq!(clock.seconds_shown(0.5), 0.0);
    assert_eq!(Clock::starting(10.0, 1.0).seconds_shown(0.25), 9.75);
    assert_eq!(Clock::starting(0.0, 1.0).fraction_left(), 1.0);
}
