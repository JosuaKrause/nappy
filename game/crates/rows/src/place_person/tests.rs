//! Somebody who stays at one place, and which of their pictures shows when, carried over from
//! `tests/test_place_person.gd`.

use super::*;

const STEP: f64 = 0.1;
const ROUND: &[i64] = &[0, 0, 1, 2, 1];

fn somebody(begins: i64) -> PlacePerson {
    PlacePerson::new("somebody".to_owned(), Vec2::ZERO, ROUND, STEP, begins)
}

#[test]
fn a_picture_shows_for_its_step_and_the_round_begins_again() {
    let one = somebody(0);
    for around in [0, 1, 7] {
        for (step, shown) in ROUND.iter().enumerate() {
            for within in [0.02, 0.08] {
                let now = (around * ROUND.len() + step) as f64 * STEP + within;
                assert_eq!(
                    one.picture(now),
                    format!("somebody_{shown:03}"),
                    "round {around}, step {step}"
                );
            }
        }
    }
}

#[test]
fn who_begins_later_is_that_many_steps_ahead() {
    let (first, ahead) = (somebody(0), somebody(3));
    for step in 0..ROUND.len() * 2 {
        let now = (step as f64 + 0.5) * STEP;
        assert_eq!(
            ahead.picture(now),
            first.picture(now + 3.0 * STEP),
            "three steps ahead at step {step}"
        );
    }
}

/// Somebody who begins before the round is so many steps behind, and shows its end while the others show its
/// start.
#[test]
fn who_begins_before_the_round_is_that_many_steps_behind() {
    let (first, behind) = (somebody(0), somebody(-2));
    for step in 0..ROUND.len() * 2 {
        let now = (step as f64 + 0.5) * STEP;
        assert_eq!(
            behind.picture(now + 2.0 * STEP),
            first.picture(now),
            "two steps behind at step {step}"
        );
    }
    assert_eq!(behind.picture(0.5 * STEP), "somebody_002");
}

#[test]
fn every_picture_of_the_round_is_listed_once() {
    assert_eq!(
        somebody(0).pictures(),
        ["somebody_000", "somebody_001", "somebody_002"]
    );
}

#[test]
fn a_shadow_is_the_pictures_own() {
    let one = somebody(0);
    assert!(
        !one.has_shadows(),
        "nobody has a shadow of their own unless it is said"
    );
    let one = one.with_shadows(Vec2::new(3.0, 4.0));
    assert!(one.has_shadows());
    assert_eq!(
        one.shadow(2.5 * STEP),
        "somebody_001_shadow",
        "the shadow of the picture that shows"
    );
}
