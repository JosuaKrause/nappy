//! The crowd as a set of sources: every body in the list's order, and what landed goes to the body it came of.

use super::*;
use crate::walkers::Kit;
use crate::{Curbs, Keeper};
use base::{CitySizes, StreetLattice};
use facts::{CityDraft, Moves};
use ports::{CrowdId, FakeLaneBody, WalkerId};
use rows::EventCatalogue;

#[test]
fn every_body_is_a_source_and_keeps_what_landed_of_it() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let map = CityDraft::new(&lattice, lattice.ground_rule()).finish();
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(lattice.clone()),
    );
    let boom = rows.by_id("checkpoint_gate").expect("the gate's row");
    let kit = Kit::new(&map, &rows::PictureSizes::default());
    let mut keeper = Keeper::new(&map, boom, Curbs::new(&map, kit.curb_grounds()));
    let mut moves = Moves::default();
    for number in [4, 2] {
        let id = CrowdId::Walker(WalkerId(number));
        let body = FakeLaneBody::standing(id, Vec2::new(100.0, 100.0), Vec2::DOWN, &mut moves);
        keeper.bodies.push(Box::new(body));
    }
    let of = |number| SourceId::Crowd(CrowdId::Walker(WalkerId(number)));
    assert_eq!(keeper.sources(), [of(4), of(2)]);
    keeper.take_what_landed(of(2), 3.0, &mut Vec::new());
    assert_eq!(keeper.landed(of(2)).ever, 3.0);
    assert_eq!(keeper.landed(of(4)).ever, 0.0);
    // Asked in the list's order, out of it and from its end back to its start: always the body with that number.
    keeper.take_what_landed(of(4), 1.0, &mut Vec::new());
    for number in [4, 2, 2, 4, 2, 4] {
        let ever = if number == 4 { 1.0 } else { 3.0 };
        assert_eq!(keeper.landed(of(number)).ever, ever, "{number}");
    }
    assert_eq!(
        keeper.landed(of(9)),
        Landed::default(),
        "nobody has that number"
    );
}
