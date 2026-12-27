use super::*;

#[test]
fn the_middle_and_the_worst_of_a_hundred_are_told_apart() {
    let mut spread = Spread::default();
    assert_eq!(spread.at(0.5), 0.0, "nothing was taken");
    // 60 quick ones, 39 slow ones, and one that nobody should take for the rule.
    for value in [vec![1.2; 60], vec![7.5; 39], vec![300.0]].concat() {
        spread.take(value);
    }
    assert_eq!(spread.at(0.5), 1.2);
    assert_eq!(spread.at(0.6), 1.2);
    assert_eq!(spread.at(0.61), 7.5);
    assert_eq!(spread.at(0.99), 7.5);
    assert_eq!(spread.at(1.0), 300.0);
}

#[test]
fn what_is_out_of_all_bounds_is_kept_at_the_bound() {
    let mut spread = Spread::default();
    spread.take(-3.0);
    assert_eq!(spread.at(1.0), 0.0);
    spread.take(1.0e9);
    assert_eq!(spread.at(1.0), 1000.0);
}
