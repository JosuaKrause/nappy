use super::*;

/// How many pictures, `apart` milliseconds apart, until it gives up.
fn pictures_until_given_up(away: &mut Away, apart: f64) -> u32 {
    (0..10_000)
        .find(|line| away.wait(f64::from(*line) * apart))
        .expect("it gives up")
}

#[test]
fn a_surface_that_stays_away_is_given_up_after_a_while_and_not_at_once() {
    let mut away = Away::default();
    let apart = 100.0;
    let pictures = pictures_until_given_up(&mut away, apart);
    assert_eq!(f64::from(pictures) * apart, GIVES_UP_AFTER_MS);
    assert!(pictures > 1);
}

#[test]
fn a_tab_that_was_not_seen_does_not_use_up_the_wait() {
    let mut away = Away::default();
    assert!(!away.wait(0.0));
    assert!(!away.wait(60_000.0), "a minute with no picture");
    assert!(!away.wait(60_016.0));
}

#[test]
fn a_surface_that_came_back_is_waited_for_anew() {
    let mut away = Away::default();
    let first = pictures_until_given_up(&mut away, 100.0);
    away.is_back();
    assert_eq!(pictures_until_given_up(&mut away, 100.0), first);
}
