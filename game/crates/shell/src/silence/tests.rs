use super::*;

/// How many looks until the fetch is given up.
fn looks_until_given_up(silence: &mut Silence) -> usize {
    1 + (0..10_000)
        .position(|_| silence.look())
        .expect("it is given up")
}

#[test]
fn a_fetch_that_says_nothing_is_given_up_after_a_while_and_not_at_once() {
    let looks = looks_until_given_up(&mut Silence::default());
    assert_eq!(
        looks as i64 * i64::from(LOOK_EVERY_MS),
        Silence::seconds() * 1000
    );
    assert!(
        looks > 1,
        "one look alone, after the page stood still for whatever time, gives nothing up"
    );
}

#[test]
fn each_piece_that_comes_begins_the_wait_anew() {
    let mut silence = Silence::default();
    let whole = looks_until_given_up(&mut Silence::default());
    for _ in 1..whole {
        assert!(!silence.look());
    }
    silence.is_broken();
    assert_eq!(looks_until_given_up(&mut silence), whole);
}
