//! What the tests of this crate's modules share: a city drawn by hand, the catalogue's rows and a book over one or two
//! of its streets.

use super::*;
use base::{CitySizes, StreetLattice};
use facts::Segment;
use facts::map::city_draft::CityDraft;
use rows::EventCatalogue;
use rows::event_def::StreetShare;

pub(crate) fn lattice() -> Rc<StreetLattice> {
    Rc::new(StreetLattice::new(
        &CitySizes::read(&OrderedMap::new()),
        None,
    ))
}

/// A square of sidewalk `side` tiles wide, with `walls` drawn into it.
pub(crate) fn city(side: i32, walls: &[(i32, i32)]) -> CityDraft {
    let rows: Vec<String> = (0..side)
        .map(|y| {
            (0..side)
                .map(|x| if walls.contains(&(x, y)) { '#' } else { '.' })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    CityDraft::drawn(&lattice(), &rows).expect("a map of sidewalk")
}

/// The first street that runs across the screen.
pub(crate) fn street() -> Segment {
    Segment::new(&lattice(), base::Cell::new(0, 0), true)
}

pub(crate) fn rows() -> EventCatalogue {
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice())
}

/// The first row of the catalogue drawn on a street that takes `share` of it and goes to nobody's walk.
pub(crate) fn row_taking(share: StreetShare) -> Rc<EventDef> {
    let rows = rows();
    let row = rows.all().iter().find(|row| {
        row.takes_of_a_street() == share
            && !row.is_handed_to_her_walk()
            && row.weight_on(rows::placement_ground::Kind::Street) > 0.0
    });
    Rc::clone(row.expect("the catalogue has one of each"))
}
