use super::*;
use base::hash::hash_text;

fn fit(width: f64, height: f64, has_touch: bool) -> ScreenFit {
    ScreenFit::of(Vec2::new(width, height), has_touch)
}

#[test]
fn only_an_upright_window_with_fingers_is_turned() {
    assert!(fit(1008.0, 1824.0, true).is_turned);
    assert!(
        !fit(1008.0, 1824.0, false).is_turned,
        "a narrow window on a desk"
    );
    assert!(!fit(1824.0, 1008.0, true).is_turned);
    assert!(!fit(900.0, 900.0, true).is_turned);
}

#[test]
fn the_box_is_as_large_as_fits_and_lies_in_the_middle() {
    let on = fit(2400.0, 1080.0, true).on_the_window();
    assert_eq!(on, Rect::new(240.0, 0.0, 1920.0, 1080.0));
    let on = fit(1024.0, 768.0, false).on_the_window();
    assert_eq!(on, Rect::new(0.0, 96.0, 1024.0, 576.0));
}

#[test]
fn the_corners_of_what_is_drawn_are_the_corners_of_the_box() {
    for (width, height) in [(2400.0, 1080.0), (1008.0, 1824.0), (333.0, 777.0)] {
        let fit = fit(width, height, true);
        let on = fit.on_the_window();
        assert!(fit.to_presented(on.position).length() < 0.01);
        assert!(fit.to_presented(on.end()).distance_to(fit.presented()) < 0.01);
    }
}

#[test]
fn a_window_without_a_size_has_no_place_on_it() {
    let fit = fit(0.0, 0.0, true);
    assert_eq!(fit.on_the_window(), Rect::default());
    assert_eq!(fit.to_presented(Vec2::new(5.0, 5.0)), Vec2::ZERO);
}

/// How long each is watched, how finely (the crowd's own step), and how many people.
const WATCHED: f64 = 60.0;
const STEP: f64 = 1.0 / 30.0;
const PEOPLE: usize = 12;
/// Two changes this close together look like one.
const TOGETHER: f64 = 0.05;

/// Which leg, the breath and the head: what of somebody changes.
type How = (StandsOn, bool, LooksTo);

fn somebody(number: usize) -> StandingMotion {
    StandingMotion::of(hash_text(&format!("somebody {number}")))
}

fn how(motion: &StandingMotion) -> How {
    let now = motion.now();
    (now.weight, now.breathes_out, now.looks)
}

fn steps() -> u32 {
    (WATCHED / STEP) as u32
}

fn changes(mut motion: StandingMotion) -> Vec<(f64, How)> {
    let mut found = Vec::new();
    let mut was = how(&motion);
    for step in 1..steps() {
        motion.run_on(STEP);
        let now = how(&motion);
        if now != was {
            found.push((f64::from(step) * STEP, now));
            was = now;
        }
    }
    found
}

#[test]
fn every_stop_begins_in_the_pose_a_walk_stops_in() {
    for number in 0..PEOPLE {
        let mut motion = somebody(number);
        for _ in 0..3 {
            assert_eq!(how(&motion), (StandsOn::Both, false, LooksTo::Ahead));
            assert!(!motion.now().has_its_eyes_shut);
            motion.run_on(WATCHED + number as f64);
            motion.begin();
        }
    }
}

#[test]
fn nobody_is_still_for_as_long_as_a_slow_breath() {
    for number in 0..PEOPLE {
        let mut last = 0.0;
        for (at, _) in changes(somebody(number)) {
            assert!(at - last < park_person_clock::BREATH.y());
            last = at;
        }
        assert!(WATCHED - last < park_person_clock::BREATH.y());
    }
}

#[test]
fn no_two_who_stopped_at_one_moment_move_in_step() {
    let everyone: Vec<_> = (0..PEOPLE).map(|n| changes(somebody(n))).collect();
    for one in 0..PEOPLE {
        for other in one + 1..PEOPLE {
            let shared = everyone[one]
                .iter()
                .filter(|(at, so)| {
                    everyone[other]
                        .iter()
                        .any(|(theirs, how)| how == so && (theirs - at).abs() <= TOGETHER)
                })
                .count();
            assert!(shared * 4 < everyone[one].len(), "{one} and {other}");
        }
    }
}

#[test]
fn the_weight_goes_over_both_legs_to_either_side() {
    for number in 0..PEOPLE {
        let mut motion = somebody(number);
        let mut was = motion.now().weight;
        let mut seen = [false; 3];
        for _ in 0..steps() {
            motion.run_on(STEP);
            let now = motion.now().weight;
            seen[now as usize] = true;
            assert!(now == was || now == StandsOn::Both || was == StandsOn::Both);
            was = now;
        }
        assert_eq!(seen, [true; 3], "{number}");
    }
}

#[test]
fn the_head_turns_to_both_sides_and_never_while_somebody_stops_for_her() {
    for number in 0..PEOPLE * 4 {
        let mut motion = somebody(number);
        let (mut left, mut right) = (false, false);
        for step in 1..steps() {
            motion.run_on(STEP);
            let looks = motion.now().looks;
            if looks != LooksTo::Ahead {
                assert!(f64::from(step) * STEP >= tuning::BUMP_STEP_ASIDE_TIME);
            }
            left |= looks == LooksTo::Left;
            right |= looks == LooksTo::Right;
        }
        assert!(left && right, "{number}");
    }
}

#[test]
fn the_eyes_are_shut_for_a_moment_now_and_then() {
    let mut motion = somebody(3);
    let (mut shut, mut shuts) = (0, 0);
    let mut was = false;
    for _ in 0..steps() {
        motion.run_on(STEP);
        let is = motion.now().has_its_eyes_shut;
        shut += u32::from(is);
        shuts += u32::from(is && !was);
        was = is;
    }
    assert!(shuts >= 10, "{shuts}");
    assert!(f64::from(shut) * STEP <= f64::from(shuts) * (park_person_clock::BLINK + STEP));
}

#[test]
fn whoever_has_no_eyes_to_be_seen_moves_as_if_there_were_none() {
    let mut with = somebody(4);
    let mut without = somebody(4);
    without.eyes_chance = Random::new(99);
    without.eyes_in = f64::INFINITY;
    for _ in 0..steps() {
        with.run_on(STEP);
        without.run_on(STEP);
        assert_eq!(how(&with), how(&without));
    }
}

#[test]
fn the_same_number_is_the_same_motion() {
    for number in 0..PEOPLE {
        assert_eq!(changes(somebody(number)), changes(somebody(number)));
    }
}

#[test]
fn followed_now_and_then_it_is_the_motion_of_every_step() {
    for number in 0..PEOPLE {
        let mut told = somebody(number);
        let mut followed = somebody(number);
        told.begin();
        assert!(followed.follow(true, 100.0));
        for look in 0..40 {
            let at = 100.0 + 1.5 * f64::from(look + 1);
            told.run_on(1.5);
            followed.follow(true, at);
            assert!(!followed.follow(true, at), "a moment already told");
            assert_eq!(how(&told), how(&followed));
        }
        assert!(!followed.follow(false, 161.0));
        assert!(followed.follow(true, 170.0), "after something else");
        assert_eq!(how(&followed), (StandsOn::Both, false, LooksTo::Ahead));
    }
}

#[test]
fn a_head_that_is_kept_still_looks_ahead() {
    let mut motion = somebody(1);
    motion.keep_the_head_still(true);
    for _ in 0..steps() {
        motion.run_on(STEP);
        assert_eq!(motion.now().looks, LooksTo::Ahead);
    }
}
