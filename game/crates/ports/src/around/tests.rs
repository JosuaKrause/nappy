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
fn a_stop_of_a_moment_is_only_a_stop() {
    // A second of the crowd's steps less one.
    let a_moment = (1.0 / STEP) as u32 - 1;
    let mut shifted_soon_after = 0;
    for number in 0..PEOPLE * 16 {
        let mut motion = somebody(number);
        for stop in 0..3 {
            motion.begin();
            for _ in 0..a_moment {
                motion.run_on(STEP);
                assert_eq!(motion.now().weight, StandsOn::Both, "{number}, stop {stop}");
            }
            motion.run_on(0.5);
            shifted_soon_after += u32::from(motion.now().weight != StandsOn::Both);
        }
    }
    // And a stand that goes on is soon more than a stop.
    assert!(shifted_soon_after > 0);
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

/// What a stand begins with, for many people.
fn everybody() -> impl Iterator<Item = StandingMotion> {
    (0..PEOPLE * 16).map(somebody)
}

#[test]
fn everybody_breathes_at_a_pace_of_their_own_and_blinks_by_no_part_of_it() {
    let paces: Vec<f64> = everybody().map(|motion| motion.breath).collect();
    let range = park_person_clock::BREATH;
    let least = paces.iter().copied().fold(f64::INFINITY, f64::min);
    let most = paces.iter().copied().fold(0.0, f64::max);
    assert!(least >= range.x() && most <= range.y());
    assert!(most - least > 0.9 * (range.y() - range.x()));
    // A wait for the eyes that stood at the same share of its range as the pace would be drawn off the same row.
    let apart = everybody()
        .filter(|motion| {
            let pace = (motion.breath - range.x()) / (range.y() - range.x());
            let blinks = park_person_clock::BETWEEN_BLINKS;
            let eyes = (motion.eyes_in - blinks.x()) / (blinks.y() - blinks.x());
            (pace - eyes).abs() > 0.1
        })
        .count();
    assert!(apart * 2 > PEOPLE * 16, "{apart}");
}

#[test]
fn a_stand_begins_with_waits_within_their_bounds_and_to_either_side() {
    let (mut legs, mut sides) = ([false; 2], [false; 2]);
    for mut motion in everybody() {
        for _ in 0..3 {
            motion.begin();
            legs[usize::from(motion.next_leg == StandsOn::Right)] = true;
            sides[usize::from(motion.next_side == LooksTo::Right)] = true;
            let breath_in = motion.breath * park_person_clock::BREATH_IN_SHARE;
            assert!(motion.breath_in >= 0.0 && motion.breath_in <= breath_in);
            assert!(motion.weight_in <= park_person_clock::ON_ONE_LEG.y());
            assert!(motion.look_in <= park_person_clock::BETWEEN_TURNS.y());
        }
    }
    assert_eq!((legs, sides), ([true; 2], [true; 2]));
}

/// How long each state that `shown` tells lasted, for the states between the first change and the last, watched finely.
fn lasted<T: PartialEq + Copy>(
    mut motion: StandingMotion,
    shown: impl Fn(StandsNow) -> T,
) -> Vec<(T, f64)> {
    const FINE: f64 = 0.002;
    let mut found = Vec::new();
    let mut was = shown(motion.now());
    let mut since = None;
    for step in 1..(WATCHED / FINE) as u32 {
        motion.run_on(FINE);
        let now = shown(motion.now());
        if now != was {
            let at = f64::from(step) * FINE;
            if let Some(since) = since {
                found.push((was, at - since));
            }
            (was, since) = (now, Some(at));
        }
    }
    found
}

fn is_about(seconds: f64, wanted: f64) -> bool {
    (seconds - wanted).abs() < 0.005
}

fn is_within(seconds: f64, ends: Vec2) -> bool {
    seconds > ends.x() - 0.005 && seconds < ends.y() + 0.005
}

#[test]
fn the_chest_is_up_and_out_for_their_shares_of_one_breath() {
    for number in 0..PEOPLE {
        let breath = somebody(number).breath;
        for (is_out, seconds) in lasted(somebody(number), |now| now.breathes_out) {
            let share = if is_out {
                1.0 - park_person_clock::BREATH_IN_SHARE
            } else {
                park_person_clock::BREATH_IN_SHARE
            };
            assert!(is_about(seconds, breath * share), "{is_out} {seconds}");
        }
    }
}

#[test]
fn from_one_leg_to_the_other_goes_by_way_of_both_for_a_set_while() {
    for number in 0..PEOPLE {
        let weights = lasted(somebody(number), |now| now.weight);
        assert!(weights.len() > 4);
        for (weight, seconds) in weights {
            if weight == StandsOn::Both {
                assert!(
                    is_about(seconds, park_person_clock::ON_BOTH_LEGS),
                    "{seconds}"
                );
            } else {
                assert!(
                    is_within(seconds, park_person_clock::ON_ONE_LEG),
                    "{seconds}"
                );
            }
        }
        let legs: Vec<StandsOn> = lasted(somebody(number), |now| now.weight)
            .into_iter()
            .map(|one| one.0)
            .filter(|&weight| weight != StandsOn::Both)
            .collect();
        assert!(legs.windows(2).all(|two| two[0] != two[1]), "{legs:?}");
    }
}

#[test]
fn a_turned_head_is_held_a_while_and_goes_to_the_other_side_next() {
    for number in 0..PEOPLE {
        let looks = lasted(somebody(number), |now| now.looks);
        let mut sides = Vec::new();
        for (to, seconds) in looks {
            if to == LooksTo::Ahead {
                assert!(
                    is_within(seconds, park_person_clock::BETWEEN_TURNS),
                    "{seconds}"
                );
            } else {
                assert!(
                    is_within(seconds, park_person_clock::HELD_TURN),
                    "{seconds}"
                );
                sides.push(to);
            }
        }
        assert!(sides.windows(2).all(|two| two[0] != two[1]), "{sides:?}");
    }
}

#[test]
fn from_one_blink_to_the_next_is_one_wait() {
    let mut intervals = 0;
    for number in 0..PEOPLE {
        let eyes = lasted(somebody(number), |now| now.has_its_eyes_shut);
        for two in eyes.as_chunks::<2>().0 {
            let whole = two[0].1 + two[1].1;
            assert!(
                is_within(whole, park_person_clock::BETWEEN_BLINKS),
                "{whole}"
            );
            intervals += 1;
        }
    }
    assert!(intervals > 50);
}

#[test]
fn a_clock_that_goes_back_lets_no_time_pass() {
    for number in 0..PEOPLE {
        let mut told = somebody(number);
        let mut followed = somebody(number);
        told.begin();
        followed.follow(true, 100.0);
        assert!(!followed.follow(true, 50.0));
        told.run_on(10.0);
        followed.follow(true, 60.0);
        assert_eq!(how(&told), how(&followed));
        told.run_on(1.0);
        followed.follow(true, 61.0);
        assert_eq!(
            (how(&told), told.breath_in),
            (how(&followed), followed.breath_in)
        );
    }
}
