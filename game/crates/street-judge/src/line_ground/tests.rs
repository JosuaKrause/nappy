//! Her line past a box a route crosses, and what counts as ground on the way.

use super::LineGround;
use crate::drawn::{
    Street, a_street, a_street_crossing, a_street_routed, a_street_starting, a_street_with,
    far_off, key,
};
use crate::reads::{Read, Reads};
use base::{BlockerRole, Cell, CellRect, StreetId, TileType, Vec2};
use facts::{CityNow, EventPlan, WorldMap};
use std::rc::Rc;

fn lines(street: &Street) -> LineGround {
    LineGround::new(Some(Rc::new(street.corridor.clone())))
}

/// Whether her line survives `candidate` standing among `among`, at every box it reaches.
fn kept(
    lines: &mut LineGround,
    reads: &mut Reads,
    city: CityNow<'_>,
    candidate: &EventPlan,
    among: &[&EventPlan],
) -> bool {
    reads.ask_among(None, among);
    let candidate: Rc<Read> = reads.read_anew(candidate);
    lines
        .pieces_touched_by(city, &candidate)
        .into_iter()
        .all(|piece| lines.keeps_her_line(city, piece, &candidate, reads.among()))
}

/// The tile `along` and `down` from the corner of the box at the east end of her route's street.
fn at_the_box(street: &Street, along: i32, down: i32) -> Cell {
    street.map.lattice().box_rect(Cell::new(4, 3)).position + Cell::new(along, down)
}

#[test]
fn what_costs_nothing_on_the_line_reaches_no_box() {
    let street = a_street();
    let robbery = street.plan("alley_robbery", at_the_box(&street, 0, 0));
    assert!(!robbery.counts_against_the_line());
    let mut reads = Reads::default();
    let read = reads.read_anew(&robbery);
    assert!(
        lines(&street)
            .pieces_touched_by(street.city(), &read)
            .is_empty()
    );
}

#[test]
fn the_boxes_at_both_ends_of_her_own_street_are_crossed() {
    let street = a_street_starting(Some(far_off()), |_| {});
    // Heard no further than it stands, so that it reaches its own box and no other.
    let row = street.row("homeless_yeller");
    let mut draft = row.redraft();
    draft.field = row.field().holding_to(10.0).reaching(40.0);
    let quiet = draft.build();
    let mut reads = Reads::default();
    for junction in [Cell::new(7, 7), Cell::new(8, 7)] {
        let tile = street.map.lattice().box_rect(junction).position + Cell::new(3, 3);
        let at = street.city().tile_to_world(tile);
        let read = reads.read_anew(&EventPlan::new(&quiet, at, &[]));
        let touched = lines(&street).pieces_touched_by(street.city(), &read);
        assert_eq!(touched.len(), 1, "{junction:?}");
    }
}

#[test]
fn a_way_across_may_be_on_the_far_sidewalk_just_past_the_box() {
    let street = a_street();
    let box_rect = street.map.lattice().box_rect(Cell::new(4, 3));
    let pieces = super::pieces_of(street.city(), &street.corridor);
    let past_it = pieces[1]
        .lines
        .iter()
        .flat_map(|line| &line.far)
        .filter(|tile| !box_rect.has_cell(**tile));
    assert!(past_it.count() > 0);
}

#[test]
fn what_stood_among_the_plans_asked_before_is_forgotten_with_them() {
    let street = a_street();
    let city = street.city();
    let shuts = street.plan("leaf_blower", street.tile(key(3, 3), 6, 0));
    let second = street.plan("busker", at_the_box(&street, 3, 3));
    let (mut ground, mut reads) = (lines(&street), Reads::default());
    assert!(!kept(&mut ground, &mut reads, city, &second, &[&shuts]));
    assert!(kept(&mut ground, &mut reads, city, &second, &[]));
}

#[test]
fn her_line_joins_a_way_off_the_street_beside_the_box_too() {
    // A way a route goes along, out of the box's north side into the block.
    let mouth = |street: &Street| {
        let corner = at_the_box(street, 0, 0);
        CellRect::new(corner.x + 6, corner.y, 3, 1)
    };
    let plain = a_street();
    let strip = mouth(&plain);
    let street = a_street_with(|draft| draft.fill_rect(strip, TileType::Forest));
    let city = street.city();
    let on_it = street.plan("busker", strip.position + Cell::new(1, 0));
    let (mut ground, mut reads) = (lines(&street), Reads::default());
    assert!(!kept(&mut ground, &mut reads, city, &on_it, &[]));
    let (mut ground, mut reads) = (lines(&plain), Reads::default());
    assert!(kept(&mut ground, &mut reads, plain.city(), &on_it, &[]));
}

#[test]
fn a_man_pacing_the_street_opens_its_far_sidewalk_to_her_line() {
    let street = a_street();
    let city = street.city();
    let shuts = street.plan("skip", street.tile(key(3, 3), 6, 0));
    let at = |along: i32| city.tile_to_world(street.tile(key(3, 3), along, 1));
    // A man on a beat who is heard no further than his own sidewalk, so he takes none of the other.
    let row = street.row("homeless_yeller");
    let mut draft = row.redraft();
    draft.field = row.field().holding_to(10.0).reaching(40.0);
    let mut pacer = EventPlan::new(&draft.build(), at(8), &[at(8), at(9)]);
    pacer.give_role(BlockerRole::Friction);
    assert!(pacer.walks_a_beat() && pacer.counts_against_the_line());
    let (mut ground, mut reads) = (lines(&street), Reads::default());
    assert!(!kept(&mut ground, &mut reads, city, &shuts, &[]));
    assert!(kept(&mut ground, &mut reads, city, &shuts, &[&pacer]));
}

/// Somebody heard no further than `reach` round where he stands, so that he denies that ground and no more.
fn quiet(street: &Street, at: Vec2, reach: f64, route: &[Vec2]) -> EventPlan {
    let row = street.row("homeless_yeller");
    let mut draft = row.redraft();
    draft.field = row.field().holding_to(reach / 4.0).reaching(reach);
    let mut plan = EventPlan::new(&draft.build(), at, route);
    plan.give_role(BlockerRole::Friction);
    assert!(plan.counts_against_the_line() && plan.line_reach() > 0.0);
    plan
}

fn kept_now(street: &Street, candidate: &EventPlan, among: &[&EventPlan]) -> bool {
    let (mut ground, mut reads) = (lines(street), Reads::default());
    kept(&mut ground, &mut reads, street.city(), candidate, among)
}

#[test]
fn her_line_ends_where_her_route_leaves_the_street() {
    // The route leaves the sidewalk and comes back to it further on, so the stretch between is none of her line's.
    let street = a_street_routed(
        None,
        |_| {},
        |map| {
            let run = map.street_network().by_key(key(3, 3)).expect("a street");
            let from = run.tile_rect().position;
            vec![(CellRect::new(from.x + 6, from.y, 6, 2), false)]
        },
    );
    let shut = |along: i32| street.plan("skip", street.tile(key(3, 3), along, 0));
    assert!(
        !street
            .corridor
            .carries_a_route(street.tile(key(3, 3), 8, 0))
    );
    assert!(
        street
            .corridor
            .carries_a_route(street.tile(key(3, 3), 14, 0))
    );
    assert!(kept_now(&street, &shut(9), &[]));
    assert!(!kept_now(&street, &shut(2), &[]));
}

#[test]
fn her_line_joins_a_street_her_route_turns_into_and_does_not_walk() {
    let turns = |map: &facts::CityMap| {
        let corner = map.lattice().box_rect(Cell::new(4, 3)).position;
        vec![(CellRect::new(corner.x, corner.y - 3, 2, 3), true)]
    };
    let street = a_street_routed(None, |_| {}, turns);
    let mouth = at_the_box(&street, 0, -2);
    let at = street.city().tile_to_world(mouth) + Vec2::new(16.0, 0.0);
    let across_it = quiet(&street, at, 60.0, &[]);
    assert!(!kept_now(&street, &across_it, &[]));
    assert!(kept_now(&a_street(), &across_it, &[]));
}

#[test]
fn a_man_whose_beat_only_ends_on_the_street_opens_its_far_sidewalk_too() {
    let street = a_street();
    let city = street.city();
    let shuts = street.plan("skip", street.tile(key(3, 3), 6, 0));
    let in_the_box = city.tile_to_world(at_the_box(&street, 3, 1));
    let on_the_street = city.tile_to_world(at_the_box(&street, -6, 1));
    let beat = [in_the_box, on_the_street];
    let man = quiet(&street, in_the_box, 40.0, &beat);
    assert!(man.walks_a_beat());
    assert!(!kept_now(&street, &shuts, &[]));
    assert!(kept_now(&street, &shuts, &[&man]));
}

#[test]
fn a_way_across_may_be_joined_over_the_second_tile_past_the_box() {
    let street = a_street();
    let city = street.city();
    let size = street.map.lattice().box_rect(Cell::new(4, 3)).size.x;
    let width = street.map.lattice().across().width() as i32;
    let on = |along: i32| {
        let at = city.tile_to_world(at_the_box(&street, along, width - 1));
        quiet(&street, at, 12.0, &[])
    };
    // The tiles against the buildings across the street: the four of the box's corners, and the two before it.
    let corners = [0, 1, size - 2, size - 1].map(on);
    let among: Vec<&EventPlan> = corners.iter().collect();
    let keeps = |candidate: &EventPlan, among: &[&EventPlan]| {
        let (mut ground, mut reads) = (lines(&street), Reads::default());
        reads.ask_among(None, among);
        let candidate = reads.read_anew(candidate);
        ground
            .pieces_touched_by(city, &candidate)
            .into_iter()
            .all(|piece| ground.keeps_the_ways_across(city, piece, &candidate, reads.among()))
    };
    let first = on(-1);
    let second = on(-2);
    assert!(keeps(&first, &among), "the second tile is a way across");
    let with_the_first: Vec<&EventPlan> = among.iter().copied().chain([&first]).collect();
    assert!(!keeps(&second, &with_the_first), "and it was the last");
}

/// Somebody in the middle column of the box heard over three of its six rows, the upper ones or the lower.
fn across_half_the_box(street: &Street, is_the_lower: bool) -> EventPlan {
    let at_box = street.map.lattice().box_rect(Cell::new(4, 3));
    assert_eq!(at_box.size, Cell::new(7, 6), "the case this asks about");
    let row = if is_the_lower { 4 } else { 1 };
    let middle = street
        .city()
        .tile_to_world(at_box.position + Cell::new(3, row));
    quiet(street, middle, 50.0, &[])
}

#[test]
fn two_that_split_a_box_between_two_route_streets_are_refused() {
    let street = a_street_crossing(&[(key(4, 3), 0)]);
    let upper = across_half_the_box(&street, false);
    let lower = across_half_the_box(&street, true);
    assert!(kept_now(&street, &upper, &[]));
    assert!(kept_now(&street, &lower, &[]));
    assert!(!kept_now(&street, &lower, &[&upper]));
}

#[test]
fn three_route_streets_stay_joined_through_their_box_and_none_is_cut_from_it() {
    let south = StreetId {
        junction: Cell::new(4, 3),
        runs_up: true,
    };
    let street = a_street_crossing(&[(key(4, 3), 0), (south, 1)]);
    let at_box = street.map.lattice().box_rect(Cell::new(4, 3));
    assert!(kept_now(&street, &across_half_the_box(&street, false), &[]));
    // On the two tiles of the box that the southern street's eastern sidewalk opens from.
    let at = |from_the_end: i32| {
        let tile = at_box.end() - Cell::new(from_the_end, 1);
        street.city().tile_to_world(tile)
    };
    let on_the_corner = quiet(&street, (at(1) + at(2)) * 0.5, 24.0, &[]);
    assert!(!kept_now(&street, &on_the_corner, &[]));
    let two_streets = a_street_crossing(&[(key(4, 3), 0)]);
    assert!(kept_now(&two_streets, &on_the_corner, &[]));
}

#[test]
fn the_sidewalk_she_does_not_walk_ends_where_the_walked_one_does() {
    // The route leaves the upper sidewalk six tiles from the west box.
    let street = a_street_routed(
        None,
        |_| {},
        |map| {
            let run = map.street_network().by_key(key(3, 3)).expect("a street");
            let from = run.tile_rect().position;
            vec![(CellRect::new(from.x + 6, from.y, 6, 2), false)]
        },
    );
    let width = street.map.lattice().across().width() as i32;
    let between = |along: i32, across: i32| {
        let tile = street.tile(key(3, 3), along, across);
        let at = street.city().tile_to_world(tile) + Vec2::new(0.0, 16.0);
        quiet(&street, at, 24.0, &[])
    };
    // A man on a beat opens the other sidewalk to her line, and her own is shut.
    let at = |along: i32| {
        let tile = street.tile(key(3, 3), along, 1);
        street.city().tile_to_world(tile)
    };
    let pacer = quiet(&street, at(3), 40.0, &[at(3), at(4)]);
    let shut = street.plan("skip", street.tile(key(3, 3), 2, 0));
    let among = [&pacer, &shut];
    assert!(!kept_now(&street, &between(3, width - 2), &among));
    assert!(kept_now(&street, &between(9, width - 2), &among));
}
