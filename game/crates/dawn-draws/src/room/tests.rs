//! Rules of the room left in a unit.

use super::*;
use crate::places::Book;
use crate::places::tests_support::{ON, book_of, book_of_a_lot};
use StreetShare::{ALocation, ASection};
use facts::PlanId;
use ports::{LocationId, PlaceBook as _};

fn room_of(kind: Kind, book: &Book) -> Room {
    let count = if kind == Kind::Street { 9 } else { 3 };
    let places: Vec<&Location> = (0..count).map(|at| book.place(LocationId(at))).collect();
    Room::of(kind, &places)
}

/// How many marbles of one share a room takes.
fn draws(mut room: Room, share: StreetShare) -> usize {
    let mut times = 0;
    while room.fits(share) {
        room.take(share);
        times += 1;
    }
    times
}

#[test]
fn a_street_takes_three_sections_or_six_small_rows_and_a_half_filled_section_only_small_ones() {
    let mut room = room_of(Kind::Street, &book_of(1, false));
    assert_eq!((draws(room, ASection), draws(room, ALocation)), (3, 6));
    room.take(ASection);
    assert_eq!((draws(room, ASection), draws(room, ALocation)), (2, 4));
    room.take(ALocation);
    assert_eq!((draws(room, ASection), draws(room, ALocation)), (0, 3));
    room.take(ALocation);
    assert_eq!((draws(room, ASection), draws(room, ALocation)), (1, 2));
    room.take(ASection);
    assert!(!room.is_open() && !room.fits(ALocation) && !room.fits(ASection));
}

#[test]
fn what_dawn_holds_of_a_street_is_not_there_to_draw() {
    // A sidewalk held leaves the other of its section open to a small row alone.
    let mut held = book_of(1, false);
    held.assign(LocationId(3), PlanId(0));
    let room = room_of(Kind::Street, &held);
    assert_eq!((draws(room, ASection), draws(room, ALocation)), (0, 5));
    // One her walk took leaves the section itself open, and it is no whole one either.
    let mut walked = book_of(1, false);
    walked.take_for_her_walk(LocationId(3), PlanId(0));
    assert!(walked.place(LocationId(0)).is_open());
    let room = room_of(Kind::Street, &walked);
    assert_eq!((draws(room, ASection), draws(room, ALocation)), (0, 5));
    // A section that is spoken for itself is no whole one, though both its sidewalks are open: her walk took it, or a
    // phase drew it with nothing.
    let mut beat = book_of(1, false);
    beat.take_for_her_walk(LocationId(1), PlanId(0));
    let mut empty = book_of(1, false);
    empty.record(LocationId(1), None);
    for book in [&beat, &empty] {
        let room = room_of(Kind::Street, book);
        assert_eq!((draws(room, ASection), draws(room, ALocation)), (0, 6));
    }
    // A section held takes both of its sidewalks.
    let mut section = book_of(1, false);
    section.assign(LocationId(1), PlanId(0));
    let room = room_of(Kind::Street, &section);
    assert_eq!((draws(room, ASection), draws(room, ALocation)), (2, 4));
    let mut all = book_of(1, false);
    for at in 0..9 {
        all.record(LocationId(at), None);
    }
    assert!(!room_of(Kind::Street, &all).is_open());
}

#[test]
fn off_the_streets_every_open_place_takes_one_row_and_no_section() {
    let mut lot = book_of_a_lot(&[ON; 3]);
    for kind in [Kind::Open, Kind::Alley, Kind::Junction] {
        let room = room_of(kind, &lot);
        assert_eq!((draws(room, ASection), draws(room, ALocation)), (0, 3));
    }
    lot.assign(LocationId(1), PlanId(0));
    assert_eq!(draws(room_of(Kind::Open, &lot), ALocation), 2);
}
