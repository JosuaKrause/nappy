use super::*;
use base::Random;
use rows::distant_flash::distant_flash_wait;

const STEP: f64 = 1.0 / 60.0;

/// When the windows went from dark to lit within `seconds`, by the step.
fn flashes(night: &mut Night, seconds: f64) -> Vec<i64> {
    let mut began = Vec::new();
    let mut was_lit = night.windows_flash();
    for step in 0..(seconds / STEP) as i64 {
        night.step(STEP);
        if night.windows_flash() && !was_lit {
            began.push(step);
        }
        night.picture(STEP);
        was_lit = night.windows_flash();
    }
    began
}

#[test]
fn the_same_seed_is_the_same_night_and_another_is_another() {
    let of = |seed| {
        let mut night = Night::new(0.0);
        night.begin(seed);
        flashes(&mut night, 60.0)
    };
    assert_eq!(of(5), of(5));
    assert_ne!(of(5), of(6));
    assert!(
        of(5).len() > 20,
        "about one every 1.3 seconds: {}",
        of(5).len()
    );
}

#[test]
fn nothing_far_off_flashes_before_she_is_there_or_once_she_has_left() {
    let mut night = Night::new(0.0);
    assert!(flashes(&mut night, 20.0).is_empty());
    night.begin(5);
    night.end();
    assert!(flashes(&mut night, 20.0).is_empty());
}

#[test]
fn a_flash_lasts_an_eighth_of_a_second_of_pictures_and_none_while_the_game_is_stopped() {
    let mut night = Night::new(0.0);
    night.flash();
    night.picture(0.11);
    assert!(night.windows_flash());
    night.picture(0.02);
    assert!(!night.windows_flash());
}

#[test]
fn a_flash_inside_the_gap_waits_for_it_and_several_wait_as_one() {
    let mut night = Night::new(0.5);
    night.flash();
    night.picture(0.2);
    night.step(0.2);
    night.flash();
    night.flash();
    assert!(!night.windows_flash());
    night.step(0.2);
    assert!(!night.windows_flash());
    night.step(0.2);
    assert!(night.windows_flash());
    night.picture(0.2);
    night.step(1.0);
    assert!(!night.windows_flash(), "the second of the two is gone");
}

#[test]
fn a_flash_the_whole_gap_after_the_last_is_at_once() {
    let mut night = Night::new(0.5);
    night.flash();
    night.picture(0.2);
    night.step(0.5);
    night.flash();
    assert!(night.windows_flash());
}

/// The distant ones fall on the steps their waits run out, drawn one after the other from the night's seed.
#[test]
fn the_distant_flashes_fall_where_the_seeds_waits_run_out() {
    let mut draws = Random::new(5);
    let mut left = distant_flash_wait(draws.randf());
    let mut expected = Vec::new();
    for step in 0..(30.0 / STEP) as i64 {
        left -= STEP;
        if left <= 0.0 {
            expected.push(step);
            left = distant_flash_wait(draws.randf());
        }
    }
    let mut night = Night::new(0.0);
    night.begin(5);
    let mut fell = Vec::new();
    for step in 0..(30.0 / STEP) as i64 {
        night.step(STEP);
        if night.windows_flash() {
            fell.push(step);
        }
        // A picture long enough that no flash is still lit at the next step.
        night.picture(1.0);
    }
    assert_eq!(fell, expected);
}
