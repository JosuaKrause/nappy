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

#[test]
fn the_same_seed_draws_the_same_and_the_kept_maker_makes_the_same_bags() {
    let fill = [
        (Some("dog"), 3),
        (Some("cat"), 3),
        (Some("mouse"), 3),
        (None, 3),
    ];
    let of = |maker: &dyn ports::MakesBags, seed| {
        let mut bag = maker.bag(&fill, seed);
        let drawn: Vec<Marble> = (0..12)
            .map(|_| {
                let marble = bag.come_up(EVEN);
                bag.take();
                marble
            })
            .collect();
        drawn
    };
    let kept = ports::MakesBags::kept(&super::Bags);
    assert_eq!(of(&super::Bags, 4), of(&*kept, 4));
    assert!((5..12).any(|seed| of(&super::Bags, seed) != of(&super::Bags, 4)));
    for marble in [Some("dog"), Some("cat"), Some("mouse"), None] {
        assert_eq!(count(&of(&super::Bags, 4), marble), 3);
    }
}

#[test]
fn a_places_share_makes_a_marble_come_up_as_much_more_often() {
    let dogs = (0..2000)
        .filter(|&seed| {
            let mut bag = Bag::new(&[(Some("dog"), 1), (Some("cat"), 1)], seed);
            bag.come_up(&|row| if row == "dog" { 3.0 } else { 1.0 }) == Some("dog")
        })
        .count();
    assert!((1420..1580).contains(&dogs), "{dogs} of 2000");
}

#[test]
fn the_empty_marble_ends_the_draw_and_comes_once_everything_else_is_refused() {
    let mut bag = Bag::new(&[(Some("dog"), 1), (None, 1)], 2);
    let mut first = bag.come_up(EVEN);
    if first.is_some() {
        bag.refuse();
        first = bag.come_up(EVEN);
    }
    assert_eq!(first, None);
    assert_eq!(bag.left.get(&None), Some(&0));
    assert_eq!(
        bag.left.get(&Some("dog")),
        Some(&1),
        "the refused one stays"
    );
}

#[test]
fn a_bag_drawn_empty_is_filled_before_the_draw_which_may_fill_it_once_more() {
    let mut bag = Bag::new(&[(Some("dog"), 1)], 5);
    drawn(&mut bag, 1);
    assert_eq!(bag.come_up(EVEN), Some("dog"));
    bag.refuse();
    assert_eq!(bag.come_up(EVEN), None);
    assert_eq!(bag.left.get(&Some("dog")), Some(&2));
}
