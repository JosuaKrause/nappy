use super::*;

#[test]
fn they_wait_unseen_and_come_in_after_a_moment() {
    let mut arrival = SoftArrival::default();
    arrival.hold_back();
    arrival.pass(5.0);
    let unseen = arrival.share();
    assert!(unseen > 0.0 && unseen < 0.02, "drawn, and seen by nobody");
    arrival.come_in();
    arrival.pass(WAITS);
    assert_eq!(arrival.share(), unseen);
    arrival.pass(COMES_IN / 2.0);
    assert!((arrival.share() - 0.5).abs() < 1.0e-9);
    arrival.pass(COMES_IN);
    assert_eq!(arrival.share(), 1.0);
}

#[test]
fn what_was_not_held_back_is_there_at_once() {
    let mut arrival = SoftArrival::default();
    arrival.come_in();
    arrival.pass(0.1);
    assert_eq!(arrival.share(), 1.0);
}

#[test]
fn a_second_day_waits_as_long_as_the_first() {
    let mut arrival = SoftArrival::default();
    for _ in 0..2 {
        arrival.hold_back();
        arrival.come_in();
        arrival.pass(WAITS + COMES_IN / 2.0);
        assert!((arrival.share() - 0.5).abs() < 1.0e-9);
    }
}

/// The old game's times, written out, since this game is held to them: 0.35 s unseen, then 0.6 s to come in.
#[test]
fn they_are_half_there_after_the_old_games_times_and_whole_a_little_later() {
    let mut arrival = SoftArrival::default();
    arrival.hold_back();
    arrival.come_in();
    arrival.pass(0.65);
    assert!((arrival.share() - 0.5).abs() < 1.0e-9);
    arrival.pass(0.29);
    assert!(arrival.share() < 1.0);
    arrival.pass(0.02);
    assert_eq!(arrival.share(), 1.0);
}
