//! Carries over `tests/test_ground_rule.gd`: which share each length is asked by, and the words a run may ask a rule
//! in. That a map hands out its lattice's rule is the map's, in `facts`.

use super::*;
use crate::Vec2;
use crate::floats::is_equal_approx;

/// Rules whose two shares are the same, and rules whose two are apart, so a reader that asks the wrong one is wrong on
/// one of them.
fn of_every_kind() -> [GroundRule; 7] {
    [
        (1.0, 1.0),
        (0.643, 0.643),
        (0.8, 0.8),
        (0.643, 1.0),
        (1.0, 0.643),
        (0.4, 0.9),
        (0.53, 1.0),
    ]
    .map(|(speeds, distances)| GroundRule::new(speeds, distances))
}

#[test]
fn each_length_has_its_own_share() {
    let drawn = GroundRule::new(1.0, 1.0).drawn().pace(Vec2::UP);
    for rule in of_every_kind() {
        let words = rule.words();
        let speeds: f64 = words.split(' ').next().unwrap().parse().unwrap();
        assert!(
            is_equal_approx(rule.travel().pace(Vec2::UP), speeds),
            "{words}"
        );
        assert!(
            is_equal_approx(rule.drawn().pace(Vec2::UP), drawn),
            "the pictures show what they show under {words}"
        );
        for other in of_every_kind() {
            assert_eq!(rule.same_as(&other), words == other.words());
        }
    }
}

#[test]
fn the_shares_asked_for_are_the_rule_and_the_shipped_one_is_the_answer_to_nothing() {
    let asked = |said: &str| {
        let words = [("up-the-screen".to_owned(), said.to_owned())]
            .into_iter()
            .collect();
        GroundRule::read(&words)
    };
    let rule = asked("0.643,0.8");
    assert!(rule.same_as(&GroundRule::new(0.643, 0.8)) && rule.refusal().is_empty());
    assert!(
        asked(&format!("{LEAST},1")).refusal().is_empty(),
        "both ends of the range are taken"
    );
    let nothing = GroundRule::read(&OrderedMap::new());
    assert!(nothing.same_as(&GroundRule::shipped()) && nothing.refusal().is_empty());
}

#[test]
fn words_that_are_no_shares_leave_the_shipped_rule_and_are_refused_by_name() {
    for said in ["0.39,1", "1,1.01", "fast,1", "0.8", "", "0.8,0.8,0.8"] {
        let words = [("up-the-screen".to_owned(), said.to_owned())]
            .into_iter()
            .collect();
        let refused = GroundRule::read(&words);
        assert!(refused.same_as(&GroundRule::shipped()), "{said}");
        assert!(
            refused
                .refusal()
                .starts_with(&format!("up-the-screen '{said}'")),
            "{said}: {}",
            refused.refusal()
        );
    }
}
