//! Rules of one unit's draw.

use super::*;
use crate::places::tests_support::book_of_two_streets;
use crate::tests::{city, lattice, row_taking};
use crate::units::Units;
use ports::{FakeBag, FakePlaces, UnitId};
use rows::DaySpec;
use std::cell::RefCell;

/// The finished draw of the first of two streets, from a bag of `marbles`, where `row` fits every location.
fn drawn(row: &Rc<EventDef>, marbles: Vec<Option<&'static str>>) -> (Draw, Vec<LocationId>) {
    let book = book_of_two_streets();
    let locations: Vec<_> = book
        .all()
        .into_iter()
        .map(|id| (id, book.place(id)))
        .collect();
    let units = Units::of(&lattice(), &locations, 4242);
    let unit = units.unit(UnitId(0));
    let mut judge = FakePlaces::default();
    let plan = EventPlan::new(row, base::Vec2::new(8.0, 8.0), &[]);
    judge.offers.otherwise(Some(plan));
    let sidewalks: Vec<LocationId> = unit
        .locations
        .iter()
        .copied()
        .filter(|id| book.place(*id).kind() == LocationKind::Sidewalk)
        .collect();
    let heaviest = sidewalks[4];
    judge
        .scales
        .push(((row.id(), book.place(heaviest).tiles()), 2.0));
    let mut settings = Settings {
        rows: OrderedMap::new(),
        spec: DaySpec::for_day(1, 100.0),
    };
    settings.rows.insert(row.id(), Rc::clone(row));
    let bag: Bag = Rc::new(RefCell::new(Box::new(FakeBag { marbles, taken: 0 })));
    let mut job = Job::new(unit, bag, Vec::new(), &book);
    let draft = city(40, &[]);
    job.finish(&mut Asked {
        city: draft.so_far(),
        book: &book,
        judge: &mut judge,
        settings: &settings,
    });
    let order = vec![heaviest];
    (job.finished().expect("finished").clone(), order)
}

#[test]
fn a_drawn_row_stands_where_it_weighs_most_and_no_unit_holds_two_of_one() {
    let row = row_taking(StreetShare::ALocation);
    let (draw, heaviest) = drawn(&row, vec![Some(row.id()), Some(row.id())]);
    assert_eq!(draw.placed.len(), 1);
    assert_eq!(draw.held, vec![(heaviest[0], 0)]);
}

#[test]
fn a_bag_with_nothing_but_empty_marbles_places_nothing() {
    let row = row_taking(StreetShare::ALocation);
    let (draw, _) = drawn(&row, Vec::new());
    assert!(draw.placed.is_empty() && draw.held.is_empty());
}
