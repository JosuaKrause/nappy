use super::{Bag, Marble};
use ports::ViewBag;

const EVEN: &dyn Fn(&str) -> f64 = &|_| 1.0;

fn drawn(bag: &mut Bag, times: usize) -> Vec<Marble> {
    let mut one = || {
        let marble = bag.come_up(EVEN);
        bag.take();
        marble
    };
    (0..times).map(|_| one()).collect()
}

fn count(drawn: &[Marble], marble: Marble) -> usize {
    drawn.iter().filter(|one| **one == marble).count()
}

#[test]
fn one_fill_gives_each_marble_as_often_as_it_holds_it_and_then_begins_anew() {
    let mut bag = Bag::new(&[(Some("dog"), 2), (Some("cat"), 1), (None, 4)], 77);
    for _ in 0..3 {
        let fill = drawn(&mut bag, 7);
        let counts = [Some("dog"), Some("cat"), None].map(|marble| count(&fill, marble));
        assert_eq!(counts, [2, 1, 4]);
    }
}

#[test]
fn a_refused_marble_does_not_come_up_again_in_its_draw_and_stays_for_the_next() {
    let mut bag = Bag::new(&[(Some("dog"), 1), (Some("cat"), 1)], 5);
    let first = bag.come_up(EVEN);
    bag.refuse();
    let second = bag.come_up(EVEN);
    assert_ne!(first, second);
    bag.take();
    assert_eq!(
        bag.come_up(EVEN),
        first,
        "the one refused is all that is left"
    );
}

#[test]
fn a_draw_that_refuses_all_fills_the_bag_once_more_and_then_ends_with_nothing() {
    let mut bag = Bag::new(&[(Some("dog"), 1)], 5);
    assert_eq!(bag.come_up(EVEN), Some("dog"));
    bag.refuse();
    assert_eq!(bag.come_up(EVEN), None);
    let left = bag.left.get(&Some("dog"));
    assert_eq!(left, Some(&2), "the marble refused and one of the new fill");
}

#[test]
fn a_row_with_no_share_never_comes_up_and_the_empty_marble_keeps_a_share_of_one() {
    let mut bag = Bag::new(&[(Some("dog"), 5), (None, 1)], 9);
    assert_eq!(bag.come_up(&|_| 0.0), None);
    assert_eq!(bag.left.get(&Some("dog")), Some(&5));
    assert_eq!(bag.left.get(&None), Some(&0));
}
