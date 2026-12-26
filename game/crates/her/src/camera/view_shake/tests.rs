//! Carried over from `tests/test_view_shake.gd`, but for how strong a shake is at a distance.

use super::*;

const STEP: f64 = 1.0 / 30.0;

fn widest(shake: &mut ViewShake, seconds: f64) -> f64 {
    let steps = (seconds / STEP) as usize;
    (0..steps).fold(0.0, |most, _| most.max(shake.step(STEP).length()))
}

#[test]
fn a_shake_swings_the_picture_no_wider_than_it_may_and_is_over() {
    let mut shake = ViewShake::still();
    assert_eq!(shake.step(STEP), Vec2::ZERO);
    shake.start(1.0);
    let wide = widest(&mut shake, SECONDS * 0.5);
    assert!(wide > 0.5 && wide <= tuning::VIEW_SHAKE_PX * 2.0f64.sqrt());
    assert!(widest(&mut shake, SECONDS * 0.4) < wide);
    shake.step(SECONDS);
    assert_eq!(shake.step(STEP), Vec2::ZERO);
}

#[test]
fn half_the_blast_shakes_half_as_wide_and_none_not_at_all() {
    let one_step = |share: f64| {
        let mut shake = ViewShake::still();
        shake.start(share);
        shake.step(STEP).length()
    };
    assert!((one_step(0.5) * 2.0 - one_step(1.0)).abs() < 1e-5);
    assert_eq!(one_step(7.0), one_step(1.0));
    assert_eq!(one_step(0.0), 0.0);
}

#[test]
fn a_weaker_shake_does_not_cut_a_stronger_one_short() {
    let (mut one, mut two) = (ViewShake::still(), ViewShake::still());
    for shake in [&mut one, &mut two] {
        shake.start(1.0);
        shake.step(STEP);
    }
    two.start(0.2);
    assert_eq!(one.step(STEP), two.step(STEP));
    two.start(1.0);
    assert_ne!(one.step(STEP), two.step(STEP));
}

/// Two slow swings of different rate, or it reads as a buzz: across it turns over after 0.071 s, down after 0.053 s and
/// again 0.091 s later.
#[test]
fn it_swings_across_and_down_each_at_its_own_pace() {
    let at = |seconds: f64| {
        let mut shake = ViewShake::still();
        shake.start(1.0);
        shake.step(seconds)
    };
    for (sooner, later) in [(0.070, 0.073), (0.141, 0.144)] {
        assert!(at(sooner).x() * at(later).x() < 0.0);
    }
    for (sooner, later) in [(0.052, 0.055), (0.143, 0.146)] {
        assert!(at(sooner).y() * at(later).y() < 0.0);
    }
}
