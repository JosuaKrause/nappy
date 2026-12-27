//! A street of her routes keeps a sidewalk past bodies.

use super::OneSidewalkOpen;
use crate::drawn::{Street, a_street, allows, far_off, key};
use base::StreetId;
use facts::EventPlan;
use std::rc::Rc;

fn on(street: &Street, id: &str, of: StreetId, along: i32, across: i32) -> EventPlan {
    street.plan(id, street.tile(of, along, across))
}

fn said(street: &Street, candidate: &EventPlan, among: &[&EventPlan]) -> bool {
    let mut rule = OneSidewalkOpen(Rc::new(street.corridor.clone()));
    allows(&mut rule, street.city(), candidate, among)
}

/// The last tile across a street that runs along the screen: the front of its lower sidewalk.
fn last(street: &Street) -> i32 {
    street.map.lattice().across().width() as i32 - 1
}

#[test]
fn a_second_body_across_the_street_is_refused_and_only_on_a_street_of_her_routes() {
    let street = a_street();
    let route = key(3, 3);
    let above = on(&street, "skip", route, 6, 0);
    let below = on(&street, "skip", route, 9, last(&street));
    assert!(said(&street, &below, &[]));
    assert!(!said(&street, &below, &[&above]));
    let there = on(&street, "skip", far_off(), 9, last(&street));
    let across = on(&street, "skip", far_off(), 6, 0);
    assert!(
        said(&street, &there, &[&across]),
        "no route asks for one there"
    );
}

#[test]
fn a_street_something_shuts_already_refuses_nothing() {
    let street = a_street();
    let route = key(3, 3);
    let above = on(&street, "skip", route, 6, 0);
    let below = on(&street, "skip", route, 9, last(&street));
    let third = on(&street, "skip", route, 12, 0);
    assert!(said(&street, &third, &[&above, &below]));
}

#[test]
fn a_row_with_no_body_shuts_no_sidewalk() {
    let street = a_street();
    let route = key(3, 3);
    let above = on(&street, "skip", route, 6, 0);
    let half = on(&street, "food_cart", route, 9, last(&street));
    let flock = on(&street, "pigeon_flock", route, 9, last(&street) - 1);
    assert!(!flock.obstructs(), "the row this asks about");
    assert!(said(&street, &half, &[&above]), "a lane is left beside it");
    let other = on(&street, "food_cart", route, 9, last(&street) - 1);
    assert!(
        !said(&street, &other, &[&above, &half]),
        "two abreast leave none"
    );
    assert!(said(&street, &flock, &[&above, &half]));
}
