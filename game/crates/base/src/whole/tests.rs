use super::*;

#[test]
fn what_is_left_has_the_sign_of_what_divides() {
    assert_eq!((posmod(-7, 3), posmod(7, -3), posmod(-6, 3)), (2, -2, 0));
}

/// The engine reports a division by nothing and goes on with 0, where Rust's `%` stops the program.
#[test]
fn nothing_is_left_over_nothing() {
    assert_eq!(posmod(5, 0), 0);
    assert_eq!(wrapi(5, 3, 3), 3);
}

#[test]
fn a_number_comes_round_from_both_ends() {
    let round: Vec<i64> = (-3..4).map(|value| wrapi(value, -1, 2)).collect();
    assert_eq!(round, [0, 1, -1, 0, 1, -1, 0]);
}
