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
