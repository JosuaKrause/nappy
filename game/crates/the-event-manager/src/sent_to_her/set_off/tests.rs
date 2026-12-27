//! Which plans wait at a place, and how she has to come to one for its badge to go up.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use base::Cell;
use base::Rect;
use facts::EventPlan;
use ports::EventsAtHand;
use std::rc::Rc;

fn a_row(street: &Street, is_it: impl Fn(&EventDef) -> bool) -> Rc<EventDef> {
    let mut rows = street.rows.all().iter();
    rows.find(|row| is_it(row))
        .expect("a row of the catalogue")
        .clone()
}

fn waiting_at(street: &mut Street, row: &Rc<EventDef>, place: Vec2) -> PlanId {
    let plan = EventPlan::new(row, place, &[]);
    let id = street.plans.add(plan);
    street.events.may_set_off.push(id);
    id
}

#[test]
fn only_what_a_place_sets_off_waits_for_her() {
    let mut street = Street::new();
    let row = street.row("dog_walker");
    assert!(!row.is_set_off_by_a_place());
    waiting_at(&mut street, &row, at(Cell::new(3, 2)));
    let mut set_off = SetOff::default();
    set_off.step(&mut street.around());
    assert!(street.warnings.badges().is_empty());
}

/// A plan that comes whenever she steps onto its ground, its ground round `place`.
fn stepped_onto(street: &mut Street) -> (PlanId, Vec2) {
    let row = a_row(street, |row| {
        row.is_set_off_by_a_place() && !row.comes_all_at_once()
    });
    let place = at(Cell::new(20, 2));
    let mut plan = EventPlan::new(&row, place, &[]);
    let door = Rect::at(
        at(Cell::new(10, 2)) - Vec2::new(16.0, 16.0),
        Vec2::new(32.0, 32.0),
    );
    plan.come_whenever_she_steps_on(door);
    let id = street.plans.add(plan);
    street.events.may_set_off.push(id);
    (id, door.center())
}

#[test]
fn one_she_steps_onto_the_ground_of_sends_each_time_and_lets_go_of_the_last() {
    let mut street = Street::new();
    let (id, door) = stepped_onto(&mut street);
    let mut set_off = SetOff::default();
    let beside = door - Vec2::new(32.0, 0.0);
    for _ in 0..2 {
        street.her.place = beside;
        set_off.step(&mut street.around());
        street.her.place = door;
        set_off.step(&mut street.around());
        assert_eq!(set_off.warned, [id], "its badge is up");
        assert!(street.events.of_plan(id).is_none(), "the last is let go");
        let came = set_off.comes(id, &mut street.around());
        assert!(matches!(came, Comes::Came(_)), "{came:?}");
        assert!(street.events.of_plan(id).is_some());
    }
}

#[test]
fn one_set_down_on_its_ground_from_far_off_has_not_stepped_onto_it() {
    let mut street = Street::new();
    let (_, door) = stepped_onto(&mut street);
    let mut set_off = SetOff::default();
    street.her.place = door - Vec2::new(100.0, 0.0);
    set_off.step(&mut street.around());
    street.her.place = door;
    set_off.step(&mut street.around());
    assert!(set_off.warned.is_empty());
}

#[test]
fn what_comes_all_at_once_is_warned_of_from_as_far_as_its_row_says() {
    let mut street = Street::new();
    let row = a_row(&street, |row| {
        row.is_set_off_by_a_place() && row.comes_all_at_once()
    });
    // Just inside the row's own distance, which is further than out of her sight and the way her view can come.
    let far = row.sets_off_within() - 8.0;
    let place = Vec2::new(street.her.place.x() + far, street.her.place.y());
    let id = waiting_at(&mut street, &row, place);
    let mut set_off = SetOff::default();
    set_off.step(&mut street.around());
    assert_eq!(set_off.warned, [id], "{far} px off");
}
