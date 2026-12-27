//! The opening a pacing man's beat leaves.

use super::PacingOpening;
use crate::drawn::{Street, a_street, allows, far_off, key};
use base::{BlockerRole, StreetId};
use facts::{EventPlan, WorldMap};
use std::rc::Rc;

fn said(street: &Street, candidate: &EventPlan, among: &[&EventPlan]) -> bool {
    let mut rule = PacingOpening(Some(Rc::new(street.corridor.clone())));
    allows(&mut rule, street.city(), candidate, among)
}

/// A man pacing a stretch of the upper sidewalk of `on`, whose field leaves no line along it.
fn pacer(street: &Street, on: StreetId) -> EventPlan {
    let at = |along: i32| street.city().tile_to_world(street.tile(on, along, 1));
    let plan_of = |row| EventPlan::new(row, at(3), &[at(3), at(9)]);
    let row = street.rows.all().iter().find(|row| {
        plan_of(row).paces_a_beat() && rows::event_rules::leaves_no_line_along_a_sidewalk(row)
    });
    let mut plan = plan_of(row.expect("a man"));
    plan.give_role(BlockerRole::Friction);
    plan
}

#[test]
fn nothing_shuts_the_end_a_pacing_man_leaves_open_and_he_takes_no_street_without_one() {
    let street = a_street();
    let route = key(3, 3);
    let last = street.map.lattice().across().width() as i32 - 1;
    let man = pacer(&street, route);
    let below = street.plan("skip", street.tile(route, 6, last));
    assert!(said(&street, &man, &[]), "the other side is open to him");
    assert!(said(&street, &below, &[]));
    assert!(
        !said(&street, &below, &[&man]),
        "the other side was her way past him"
    );
    assert!(
        !said(&street, &man, &[&below]),
        "and his beat takes the one that was left"
    );
    let elsewhere = pacer(&street, far_off());
    let there = street.plan("skip", street.tile(far_off(), 6, last));
    assert!(
        said(&street, &there, &[&elsewhere]),
        "it is her route's street that is asked"
    );
}

#[test]
fn what_stands_beside_the_street_counts_where_it_reaches_in() {
    let street = a_street();
    let route = key(3, 3);
    let man = pacer(&street, route);
    let width = street.map.lattice().across().width() as i32;
    let beside = street.plan("busker", street.tile(route, 6, width));
    assert!(said(&street, &man, &[]));
    assert!(!said(&street, &man, &[&beside]));
}
