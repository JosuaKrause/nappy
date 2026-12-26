use super::Pair::{self, Both, OnlyLeft, OnlyRight};
use super::{TOO_MANY, pair_up};

/// Pairs two words by their letters: a letter and its capital are one thing that has changed, a digit is never another.
fn paired(left: &str, right: &str) -> Vec<Pair> {
    let (left, right): (Vec<char>, Vec<char>) = (left.chars().collect(), right.chars().collect());
    pair_up(left.len(), right.len(), 10, |one, two| {
        let (one, two) = (left[one], right[two]);
        if one == two {
            Some(0)
        } else if one.is_ascii_digit() || two.is_ascii_digit() {
            None
        } else if one.eq_ignore_ascii_case(&two) {
            Some(1)
        } else {
            Some(9)
        }
    })
}

#[test]
fn what_is_missing_or_extra_is_found_where_it_is() {
    assert_eq!(paired("abc", "abc"), [Both(0, 0), Both(1, 1), Both(2, 2)]);
    assert_eq!(paired("abc", "bc"), [OnlyLeft(0), Both(1, 0), Both(2, 1)]);
    assert_eq!(paired("abc", "ac"), [Both(0, 0), OnlyLeft(1), Both(2, 1)]);
    assert_eq!(paired("abc", "ab"), [Both(0, 0), Both(1, 1), OnlyLeft(2)]);
    assert_eq!(paired("ac", "abc"), [Both(0, 0), OnlyRight(1), Both(1, 2)]);
    assert_eq!(paired("", "a"), [OnlyRight(0)]);
    assert_eq!(paired("", ""), []);
}

#[test]
fn one_that_equals_its_neighbor_is_missing_once() {
    assert_eq!(paired("aaa", "aa"), [Both(0, 0), Both(1, 1), OnlyLeft(2)]);
}

#[test]
fn a_changed_one_is_one_beside_a_missing_one_too() {
    assert_eq!(paired("ab", "aB"), [Both(0, 0), Both(1, 1)]);
    assert_eq!(
        paired("abcd", "Abd"),
        [Both(0, 0), Both(1, 1), OnlyLeft(2), Both(3, 2)]
    );
    assert_eq!(
        paired("abcd", "xAbcD"),
        [OnlyRight(0), Both(0, 1), Both(1, 2), Both(2, 3), Both(3, 4)]
    );
    assert_eq!(
        paired("ab", "xy"),
        [Both(0, 0), Both(1, 1)],
        "nothing alike"
    );
}

/// Two that are the same are found though what stands before and behind them is not in both.
#[test]
fn what_is_the_same_is_paired_before_what_is_only_alike() {
    assert_eq!(paired("ab", "bc"), [OnlyLeft(0), Both(1, 0), OnlyRight(1)]);
}

#[test]
fn two_that_can_never_be_one_are_a_missing_and_an_extra_one() {
    assert_eq!(
        paired("a1c", "a2c"),
        [Both(0, 0), OnlyLeft(1), OnlyRight(1), Both(2, 2)]
    );
    assert_eq!(paired("1a", "a"), [OnlyLeft(0), Both(1, 0)]);
}

#[test]
fn lists_too_long_to_try_are_paired_by_place() {
    let long = TOO_MANY.isqrt() + 1;
    // Each is like the next one of the other list, which only a try at every pair would find.
    let differs = |one, two| Some(if one == two + 1 { 0 } else { 9 });
    let pairs = pair_up(long, long + 1, 10, differs);
    let mut by_place: Vec<Pair> = (0..long).map(|at| Both(at, at)).collect();
    by_place.push(OnlyRight(long));
    assert!(pairs == by_place);
}
