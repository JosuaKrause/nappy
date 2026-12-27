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

/// The two rows of tiles of her street's road, across it: its upper lane's and its lower lane's.
fn lanes(street: &Street) -> [i32; 2] {
    let lanes = street.map.lattice().across().road_lanes();
    let ends = [lanes.first(), lanes.last()];
    ends.map(|lane| *lane.expect("a road has lanes") as i32)
}

#[test]
fn a_roadblock_leaves_the_far_sidewalk_and_shuts_the_street_across_from_a_stall() {
    let street = a_street();
    let route = key(3, 3);
    let stall = on(&street, "market_stall", route, 6, 0);
    let roadblock = on(&street, "roadblock", route, 6, lanes(&street)[1]);
    assert!(said(&street, &roadblock, &[]));
    assert!(!said(&street, &roadblock, &[&stall]));
    assert!(!said(&street, &stall, &[&roadblock]));
    // Read where it stands, on its curb: a crew against the front beside it leaves her the other row.
    let crew = on(&street, "poster_crew", route, 6, 0);
    assert!(crew.obstructs(), "a body to read it beside");
    assert!(said(&street, &roadblock, &[&crew]));
    // Where its guard hunts, the ground it blocks with is still its band and no more.
    let row = street.rows.heated(&street.row("roadblock"), 4);
    assert!(row.ends_the_day(), "the case this asks about");
    let hunting = EventPlan::new(&row, roadblock.placed_at(), &[]);
    assert!(said(&street, &hunting, &[]));
    assert!(!said(&street, &stall, &[&hunting]));
}

#[test]
fn a_body_is_read_where_it_stands_and_not_on_the_tile_it_was_drawn_on() {
    let street = a_street();
    let route = key(3, 3);
    // Drawn on the outer row of the lower sidewalk, it stands on the middle of it and takes both rows.
    let blower = on(&street, "leaf_blower", route, 6, last(&street));
    let above = on(&street, "market_stall", route, 6, 0);
    assert!(blower.obstructs());
    assert!(said(&street, &blower, &[]));
    assert!(!said(&street, &blower, &[&above]));
}

#[test]
fn a_roadblock_that_takes_the_whole_street_stands_only_off_her_routes() {
    let street = a_street();
    for lane in lanes(&street) {
        let closing = on(&street, "closing_roadblock", key(3, 3), 6, lane);
        assert!(!said(&street, &closing, &[]), "{lane}");
        let elsewhere = on(&street, "closing_roadblock", far_off(), 6, lane);
        assert!(said(&street, &elsewhere, &[]), "{lane}");
    }
}

#[test]
fn a_body_in_the_box_at_the_streets_end_shuts_its_last_sidewalk() {
    let street = a_street();
    let route = key(3, 3);
    let above = on(&street, "market_stall", route, 6, 0);
    let in_the_box = on(&street, "barricade", route, -1, last(&street) - 1);
    let network = street.map.street_network();
    let tile = street.tile(route, -1, last(&street) - 1);
    assert!(network.segment_containing(tile).is_none(), "on no street");
    assert!(said(&street, &in_the_box, &[]));
    assert!(!said(&street, &in_the_box, &[&above]));
}
