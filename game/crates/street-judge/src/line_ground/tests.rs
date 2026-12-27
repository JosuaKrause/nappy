//! Her line past a box a route crosses, and what counts as ground on the way.

use super::LineGround;
use crate::drawn::{Street, a_street, a_street_starting, a_street_with, far_off, key};
use crate::reads::{Read, Reads};
use base::{BlockerRole, Cell, CellRect, TileType};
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
