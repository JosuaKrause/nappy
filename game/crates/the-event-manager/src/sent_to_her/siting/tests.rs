//! Where her walk lays a place, on a drawn street whose judge says yes to the places it is given.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use ports::DaysPlans;

const CREW: &str = "poster_crew";

fn lay(street: &mut Street, siting: &mut Siting, it: &ToLay) -> Option<PlanId> {
    let her = street.her.place;
    siting.begin_look(her, Vec2::RIGHT);
    let laid = siting.lay_ahead(it, &mut street.around());
    siting.end_look();
    laid
}

fn new(row: &Rc<EventDef>) -> ToLay {
    ToLay::New(Box::new(EventPlan::new(row, Vec2::INF, &[])))
}

/// A row of her walk that stands on the sidewalk, whatever its own ground is: the fake ground offers it the same tiles.
fn row(street: &Street) -> Rc<EventDef> {
    let row = street.row("dog_walker");
    assert!(!row.stands_at_a_front() && !row.is_a_mast());
    row
}

#[test]
fn nothing_is_laid_where_it_could_be_in_the_world_already() {
    let mut street = Street::new();
    let row = row(&street);
    let near = street.a_place_for(&row, 10, false);
    let far = street.a_place_for(&row, 50, false);
    let laid = lay(&mut street, &mut Siting::default(), &new(&row)).expect("there is room");
    assert_eq!(street.plans.plan(laid).placed_at(), at(Cell::new(50, 2)));
    let held = [near, far].map(|place| street.book.places[place.0 as usize].1);
    assert_eq!(held, [None, Some(laid)]);
}

#[test]
fn a_place_no_unit_has_drawn_goes_before_a_nearer_one_left_empty() {
    let mut street = Street::new();
    let row = row(&street);
    street.a_place_for(&row, 40, true);
    street.a_place_for(&row, 60, false);
    let laid = lay(&mut street, &mut Siting::default(), &new(&row)).expect("there is room");
    assert_eq!(street.plans.plan(laid).placed_at(), at(Cell::new(60, 2)));
}

#[test]
fn a_plan_laid_again_gives_its_old_place_back() {
    let mut street = Street::new();
    let row = row(&street);
    let first = street.a_place_for(&row, 36, false);
    let mut siting = Siting::default();
    let id = lay(&mut street, &mut siting, &new(&row)).expect("there is room");
    street.her.place = at(Cell::new(40, 2));
    let second = street.a_place_for(&row, 75, false);
    siting = Siting {
        rows: Vec::new(),
        ..siting
    };
    assert_eq!(lay(&mut street, &mut siting, &ToLay::Listed(id)), Some(id));
    let held = [first, second].map(|place| street.book.places[place.0 as usize].1);
    assert_eq!(held, [None, Some(id)]);
}

#[test]
fn a_row_the_judge_refuses_everywhere_is_laid_nowhere_and_says_why() {
    let mut street = Street::new();
    let row = row(&street);
    let place = street.a_place_for(&row, 50, false);
    let tiles = street.book.places[place.0 as usize].0.tiles();
    street.judge.offers.say((row.id(), tiles), None);
    let mut siting = Siting::default();
    assert_eq!(lay(&mut street, &mut siting, &new(&row)), None);
    let why: Vec<&str> = siting.waits().keys().copied().collect();
    assert_eq!(why, [BROKE_A_RULE]);
    assert!(street.plans.ids().is_empty());
}

#[test]
fn a_street_with_no_ground_of_the_row_lays_nothing() {
    let mut street = Street::new();
    let row = street.row(CREW);
    assert_eq!(lay(&mut street, &mut Siting::default(), &new(&row)), None);
}
