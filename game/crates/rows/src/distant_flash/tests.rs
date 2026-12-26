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
    assert!((mean - wanted).abs() < 0.01, "{mean} for {wanted}");
}
