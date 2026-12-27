//! The moments of the swing: a round of who swings and of who pushes, the seat left behind, and the heads by the places
//! the render wrote. Carries `tests/test_park_swing.gd`.

use super::*;
use crate::tests::json;
use std::collections::BTreeSet;

fn poses(round: &[Held]) -> Vec<&'static str> {
    round.iter().map(|held| held.pose).collect()
}

fn seconds(round: &[Held]) -> f64 {
    round.iter().map(|held| held.seconds).sum()
}

/// How far the seat of `pose` hangs from where it rests, in pictures.
fn off(pose: &str) -> i64 {
    let hangs: i64 = seat(pose)
        .rsplit('_')
        .next()
        .expect("a number")
        .parse()
        .expect("a number");
    (hangs - 8).abs()
}

#[test]
fn a_swing_there_and_back_shows_every_picture_once_in_turn_and_evenly() {
    for pace in [0.96, 1.0, 1.06] {
        let round = swinging(pace);
        assert_eq!(poses(&round), SWINGS);
        for held in &round {
            assert!((held.seconds - 2.6 * pace / 32.0).abs() < 1e-12);
        }
        assert!((seconds(&round) - seconds(&pushing(pace))).abs() < 1e-12);
        assert!((seconds(&round) - 2.6 * pace).abs() < 1e-12);
    }
}

#[test]
fn who_pushes_goes_with_the_seat_while_it_is_back_and_hangs_while_it_is_ahead() {
    let round = pushing(1.0);
    assert_eq!(
        poses(&round),
        [
            "pushes_3", "pushes_4", "pushes_5", "pushes_6", "pushes_1", "pushes_0", "pushes_1",
            "pushes_2", "pushes_3"
        ]
    );
    assert!(round.iter().all(|held| held.seconds > 0.0));
    // When each begins, as a share of the swing.
    let mut passed = 0.0;
    let begins: Vec<f64> = round
        .iter()
        .map(|held| {
            let from = passed;
            passed += held.seconds / 2.6;
            from
        })
        .collect();
    // The push lasts until the seat hangs straight, a quarter of the way, and the reach for it begins once it has come
    // back that far; between, the hands hang from just after the push to just before the reach.
    assert!((begins[4] - 0.25).abs() < 1e-12);
    assert!(begins[1] < 0.05 && begins[2] < 0.1 && begins[3] < 0.2);
    assert!((0.28..0.34).contains(&begins[5]), "{}", begins[5]);
    assert!((0.75..0.8).contains(&begins[6]), "{}", begins[6]);
    assert!((0.84..0.9).contains(&begins[7]), "{}", begins[7]);
    assert!((0.94..0.98).contains(&begins[8]), "{}", begins[8]);
}

#[test]
fn the_empty_seat_goes_on_from_where_it_was_left_dies_down_and_hangs_still() {
    for (number, left) in SWINGS.into_iter().enumerate() {
        let out = swinging_out(left);
        let names = poses(&out);
        assert_eq!(seat(names[0]), seat(left), "from {number}");
        let hangs: Vec<i64> = names.iter().map(|pose| number_of(pose)).collect();
        for two in hangs.windows(2) {
            assert!((two[1] - two[0]).abs() <= 2, "{left} jumps: {two:?}");
        }
        for held in &out[1..] {
            assert!(held.seconds > 0.0);
        }
        let half = names.len() / 2;
        let most = |part: &[&str]| part.iter().map(|pose| off(pose)).max().expect("poses");
        assert!(most(&names[half..]) < most(&names[..half]), "{left}");
        let last = out.last().expect("a last");
        assert_eq!((last.pose, last.seconds), ("left_8", f64::INFINITY));
        // It takes about six seconds: a swing of 2.6 s loses two thirds of its way in as long.
        let moves = seconds(&out[..out.len() - 1]);
        assert!((5.9..6.1).contains(&moves), "{left}: {moves}");
    }
    // One whole swing after it was left at the back, two of its eight pictures from rest are left.
    let out = swinging_out("swings_0");
    let mut passed = 0.0;
    let mut farthest = 0;
    for held in &out {
        if passed + held.seconds > 2.3 && passed < 2.9 {
            farthest = farthest.max(off(held.pose));
        }
        passed += held.seconds;
    }
    assert_eq!(farthest, 2);
}

#[test]
fn the_seat_hangs_on_the_way_back_where_it_hung_on_the_way_there() {
    let mut seats = BTreeSet::new();
    for (number, pose) in SWINGS.into_iter().enumerate() {
        let hangs = number.min(32 - number);
        assert_eq!(seat(pose), format!("illustrated/park-swings/seat_{hangs}"));
        assert_eq!(hangs_straight(pose), number == 8 || number == 24, "{pose}");
        seats.insert(seat(pose));
    }
    assert_eq!(seats.len(), 17);
}

#[test]
fn the_heads_are_on_their_shoulders_in_every_picture() {
    let places = json("art/illustrated/park-swings/places.json");
    let heads = places
        .get("heads")
        .and_then(|heads| heads.as_record())
        .expect("heads");
    let mut asked = 0;
    for (pose, at) in heads.iter() {
        let at = at.as_list().expect("a pair");
        let number = |i: usize| at[i].as_f64().expect("a number");
        assert_eq!(head_at(pose), Vec2::new(number(0), number(1)), "{pose}");
        asked += 1;
    }
    assert_eq!(asked, 39);
}
