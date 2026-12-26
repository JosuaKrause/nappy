//! The curve the waits between two far flashes are drawn from.

use super::*;
use base::tuning;

#[test]
fn a_wait_keeps_its_bounds_and_the_mean_it_was_solved_for() {
    let draws = 10_000;
    let mut sum = 0.0;
    for draw in 0..draws {
        let wait = distant_flash_wait((f64::from(draw) + 0.5) / f64::from(draws));
        assert!(wait >= FINALE_DISTANT_FLASH_MIN_SECONDS);
        assert!(wait <= FINALE_DISTANT_FLASH_MAX_SECONDS);
        sum += wait;
    }
    let mean = sum / f64::from(draws);
    let wanted = tuning::FINALE_DISTANT_FLASH_MEAN_SECONDS;
    assert!((mean - wanted).abs() < 1e-4, "{mean} for {wanted}");
}

/// Short waits are the common ones and a long one is rare.
#[test]
fn a_higher_draw_waits_longer_and_half_of_all_waits_are_short() {
    let waits: Vec<f64> = (0..100)
        .map(|draw| distant_flash_wait(f64::from(draw) / 100.0))
        .collect();
    assert!(waits.windows(2).all(|two| two[0] < two[1]));
    assert_eq!(waits[0], FINALE_DISTANT_FLASH_MIN_SECONDS);
    assert!(waits[50] < tuning::FINALE_DISTANT_FLASH_MEAN_SECONDS);
}
