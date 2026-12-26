//! Carries over what `tests/test_shared_bag.gd` holds of a bag by itself, and the rules the draws of the route and the
//! closures lean on.

use super::*;

fn drawn(bag: &mut MarbleBag<char>, count: usize) -> Vec<char> {
    (0..count).filter_map(|_| bag.draw()).collect()
}

#[test]
fn every_bag_gives_each_of_its_marbles_once() {
    let mut bag = MarbleBag::new(&[], &['a', 'b', 'c', 'd'], 3);
    for _ in 0..5 {
        let mut marbles = drawn(&mut bag, 4);
        assert!(bag.ran_empty() && bag.left() == 0);
        marbles.sort();
        assert_eq!(marbles, ['a', 'b', 'c', 'd']);
    }
}

#[test]
fn a_look_does_not_change_what_comes() {
    let mut looked_at = MarbleBag::new(&[], &['a', 'b', 'c', 'd'], 3);
    let mut other = looked_at.clone();
    for _ in 0..9 {
        let seen = looked_at.peek();
        assert_eq!(looked_at.peek(), seen);
        assert_eq!(looked_at.draw(), seen);
        assert_eq!(other.draw(), seen);
    }
    assert_eq!(looked_at.draws_made(), 9);
}

#[test]
fn a_bag_put_in_front_of_the_first_draw_comes_first() {
    for seed in 0..20 {
        let mut bag = MarbleBag::new(&['z'], &['a', 'b'], seed);
        assert_eq!(bag.draw(), Some('z'));
        assert!(drawn(&mut bag, 2).iter().all(|marble| *marble != 'z'));
    }
}

#[test]
fn a_bag_brought_back_to_a_draw_goes_on_the_same() {
    let mut bag = MarbleBag::new(&['z'], &['a', 'b', 'c'], 8);
    let mut later = bag.clone();
    drawn(&mut bag, 5);
    later.skip(5);
    assert_eq!(drawn(&mut bag, 9), drawn(&mut later, 9));
}

/// What a rig brings forward is taken out of the bags that wait, so it is not met twice.
#[test]
fn a_rig_takes_what_it_brings_out_of_the_bags_that_wait() {
    for seed in 0..20 {
        let mut bag = MarbleBag::new(&[], &['a', 'b', 'c', 'd'], seed);
        let first = bag.draw();
        bag.rig(&['!'], 3);
        assert_eq!(bag.left(), 3);
        assert!(bag.bag_in_front().contains(&'!'));
        let mut rest = drawn(&mut bag, 4);
        rest.extend(first);
        rest.sort();
        assert_eq!(rest, ['!', 'a', 'b', 'c', 'd']);
    }
}

/// An empty queue is filled twice at the most, and then the rig is smaller than asked.
#[test]
fn a_rig_takes_no_more_than_two_fills() {
    let mut bag = MarbleBag::new(&[], &['a', 'b'], 1);
    bag.rig(&[], 9);
    assert_eq!(bag.left(), 4);
}

#[test]
fn nothing_to_fill_a_bag_with_gives_nothing_and_counts_as_no_draw() {
    let mut bag = MarbleBag::<char>::new(&[], &[], 1);
    assert_eq!((bag.peek(), bag.draw(), bag.draws_made()), (None, None, 0));
    assert!(!bag.ran_empty());
}

#[test]
fn a_kind_has_its_share_and_never_none() {
    let weights = [("dog", 2.0), ("mime", 0.01), ("van", 1.0)]
        .into_iter()
        .collect();
    let counts = [("van", 2)].into_iter().collect();
    let marbles = in_proportion(&weights, 1.5, &counts);
    assert_eq!(marbles, ["dog", "dog", "dog", "mime", "van", "van"]);
}
