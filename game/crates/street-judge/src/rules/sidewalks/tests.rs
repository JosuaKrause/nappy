//! A street of her routes keeps a sidewalk past bodies.

use super::{OneSidewalkOpen, RouteSidewalk};
use crate::drawn::{Street, a_street, allows, far_off, key};
use base::{StreetId, Vec2};
use facts::{EventPlan, WorldMap};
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
    let third = on(&street, "skip", route, 3, 0);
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
    let mut door = other.clone();
    door.stand_as_a_door();
    assert!(
        said(&street, &door, &[&above, &half]),
        "a door shuts no sidewalk"
    );
}

#[test]
fn the_sidewalk_her_route_is_walked_along_keeps_a_free_line_but_past_a_man_who_paces() {
    let street = a_street();
    let route = key(3, 3);
    let loud = on(&street, "leaf_blower", route, 5, 0);
    let mut rule = RouteSidewalk::new(Some(Rc::new(street.corridor.clone())));
    assert!(!allows(&mut rule, street.city(), &loud, &[]));
    let off_it = on(&street, "leaf_blower", far_off(), 5, 0);
    assert!(allows(&mut rule, street.city(), &off_it, &[]));
    let at = |along: i32| street.city().tile_to_world(street.tile(route, along, 0));
    let pacing = EventPlan::new(&street.row("homeless_yeller"), at(3), &[at(3), at(7)]);
    assert!(pacing.paces_a_beat(), "the case this asks about");
    assert!(allows(&mut rule, street.city(), &pacing, &[]));
}

#[test]
fn her_routes_sidewalk_is_shut_by_noise_alone_and_by_bodies_that_are_hardly_heard() {
    let street = a_street();
    let route = key(3, 3);
    let mut rule = RouteSidewalk::new(Some(Rc::new(street.corridor.clone())));
    let noise = street.rows.all().iter().find(|row| {
        let plan = EventPlan::new(row, base::Vec2::ZERO, &[]);
        !row.moves()
            && !plan.paces_a_beat()
            && !plan.obstructs()
            && row.line_reach() > 100.0
            && plan.counts_against_the_line()
    });
    let noise = on(
        &street,
        noise.expect("a row of noise alone").id(),
        route,
        5,
        0,
    );
    assert!(!allows(&mut rule, street.city(), &noise, &[]));
    let row = street.row("food_cart");
    let mut draft = row.redraft();
    draft.field = row.field().holding_to(1.0).reaching(2.0);
    let quiet = draft.build();
    // Between the two rows of tiles, where its noise takes neither and its body both.
    let tile = street.city().tile_to_world(street.tile(route, 9, 0));
    let below = street.city().tile_to_world(street.tile(route, 9, 1));
    let cart = EventPlan::new(&quiet, (tile + below) * 0.5, &[]);
    assert!(!allows(&mut rule, street.city(), &cart, &[]));
}

#[test]
fn a_body_beside_a_street_reaches_it_where_her_own_radius_does() {
    let street = a_street();
    let city = street.city();
    let run = city
        .map
        .street_network()
        .by_key(far_off())
        .expect("a street");
    let top = city.tile_rect_to_world(run.tile_rect()).position.y();
    let cart = street.row("food_cart");
    let reached = |short: f64| {
        let y = top - cart.obstructs_within() - short;
        let x = city.tile_to_world(street.tile(far_off(), 5, 0)).x();
        let plan = EventPlan::new(&cart, Vec2::new(x, y), &[]);
        let streets = super::streets_reached_by(city, &plan);
        streets.iter().any(|one| one.key() == far_off())
    };
    assert!(reached(base::tuning::PLAYER_BODY_RADIUS - 2.0));
    assert!(!reached(40.0));
}
