//! No body and no cost on the ground a route runs along off the streets.

use super::RouteGround;
use crate::drawn::{a_street, a_street_with, allows, far_off, key};
use base::{Cell, CellRect, TileType};
use facts::{EventPlan, WorldMap};
use std::rc::Rc;

#[test]
fn what_is_loud_on_a_routes_way_off_the_street_is_refused() {
    let way = CellRect::new(70, 62, 2, 2);
    let street = a_street_with(|draft| draft.fill_rect(way, TileType::Forest));
    let mut rule = RouteGround::new(Some(Rc::new(street.corridor.clone())), None);
    let loud = street.plan("leaf_blower", way.position + base::Cell::new(-2, 0));
    assert!(!allows(&mut rule, street.city(), &loud, &[]));
    let away = street.plan("leaf_blower", street.tile(key(2, 2), 4, 1));
    assert!(allows(&mut rule, street.city(), &away, &[]));
}

#[test]
fn beside_the_rows_no_body_stands_on_a_route_or_on_her_own_street() {
    let street = a_street();
    let home = street
        .map
        .street_network()
        .by_key(far_off())
        .expect("a street")
        .tile_rect();
    let mut rule = RouteGround::new(Some(Rc::new(street.corridor.clone())), Some(home));
    let mut said = |id: &str, on, along| {
        let plan = street.plan(id, street.tile(on, along, 0));
        allows(&mut rule, street.city(), &plan, &[])
    };
    assert!(!said("food_cart", key(3, 3), 5), "on the route");
    assert!(!said("food_cart", far_off(), 5), "on her street");
    assert!(said("food_cart", key(2, 2), 5));
    assert!(said("pigeon_flock", key(3, 3), 5), "no body");
}

#[test]
fn a_man_pacing_beside_a_routes_way_is_heard_over_it_and_is_not_asked_beside_the_rows() {
    let way = CellRect::new(70, 62, 2, 6);
    let street = a_street_with(|draft| draft.fill_rect(way, TileType::Forest));
    let at = |tile| street.city().tile_to_world(tile);
    let beat = |from: Cell| {
        let ends = [at(from), at(from + Cell::new(0, 5))];
        EventPlan::new(&street.row("homeless_yeller"), ends[0], &ends)
    };
    let beside = beat(way.position + Cell::new(3, 0));
    assert!(!beside.obstructs(), "he has no body");
    let routes = Some(Rc::new(street.corridor.clone()));
    let mut rule = RouteGround::new(routes.clone(), None);
    assert!(!allows(&mut rule, street.city(), &beside, &[]));
    let away = beat(way.position + Cell::new(14, 0));
    assert!(allows(&mut rule, street.city(), &away, &[]));
    let home = CellRect::new(0, 0, 1, 1);
    let mut counting = RouteGround::new(routes, Some(home));
    assert!(allows(&mut counting, street.city(), &beside, &[]));
}
