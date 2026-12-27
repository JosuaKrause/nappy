//! Rules of the book of places.

use super::*;
use crate::tests::{city, street};

fn book() -> Book {
    let draft = city(40, &[]);
    let mut book = Book::default();
    book.add_street(draft.so_far(), &street(), PlacementView::OnTheRoute);
    book
}

#[test]
fn a_street_is_three_sections_the_middle_longer_each_with_two_sidewalks() {
    let book = book();
    let kinds: Vec<LocationKind> = book.all().iter().map(|id| book.place(*id).kind()).collect();
    assert_eq!(&kinds[..3], &[LocationKind::Section; 3]);
    assert_eq!(&kinds[3..], &[LocationKind::Sidewalk; 6]);
    let lengths: Vec<i32> = (0..3)
        .map(|at| book.place(LocationId(at)).tiles().size.x)
        .collect();
    assert!(lengths[1] > lengths[0] && lengths[0] == lengths[2]);
    // Who may still be filled is asked sidewalks first.
    assert_eq!(book.open()[0], LocationId(3));
}

#[test]
fn a_section_takes_its_sidewalks_and_a_sidewalk_closes_its_section() {
    let mut taken = book();
    taken.assign(LocationId(1), PlanId(7));
    for id in [1, 5, 6] {
        assert_eq!(taken.held_by(LocationId(id)), Some(PlanId(7)));
    }
    assert_eq!(taken.held_by(LocationId(3)), None);

    let mut closed = book();
    closed.assign(LocationId(3), PlanId(2));
    assert!(closed.place(LocationId(0)).is_drawn());
    assert!(!closed.place(LocationId(0)).is_taken());
    assert!(closed.place(LocationId(4)).is_open());
}

#[test]
fn only_the_plan_that_holds_a_place_gives_it_back_and_a_draw_is_no_write() {
    let mut book = book();
    book.take_for_her_walk(LocationId(3), PlanId(1));
    book.give_back(LocationId(3), PlanId(9));
    assert_eq!(book.held_by(LocationId(3)), Some(PlanId(1)));
    book.give_back(LocationId(3), PlanId(1));
    assert!(book.place(LocationId(3)).is_open());
    assert_eq!(book.standing_writes(), 3);
    book.record(LocationId(3), None);
    assert_eq!(book.standing_writes(), 3);
}
