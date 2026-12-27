//! What the tests of the chasers share: the small world of the core's tests, an event put together of the real chasers and
//! stand-ins for what drives or leaves, and rows of the tests' own.

pub(super) use crate::the_event::testing::{STEP, Street, asked, here, row_of};

use super::make_one_that_chases;
use crate::the_event::testing::StandIns;
use crate::{Event, MakesTheOthers};
use base::Vec2;
use ports::{Ability, AbilityKind, LiveEvent, Spawn, Told};
use rows::EventDef;
use std::rc::Rc;

/// The chasers as they are; whoever is over goes at 60 px a second, by a stand-in that moves nobody.
pub(super) struct Chasers;

impl MakesTheOthers for Chasers {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        make_one_that_chases(kind, row).unwrap_or_else(|| StandIns.make(kind, row))
    }
}

pub(super) fn down(px: f64) -> Vec2 {
    here() + Vec2::new(0.0, px)
}

pub(super) fn made(street: &mut Street, row: &Rc<EventDef>) -> Event {
    street.make_with(&asked(row), &Chasers)
}

/// Taken out of the world and brought back as `asked`.
pub(super) fn brought_back(street: &mut Street, event: &Event, asked: &Spawn) -> Event {
    let saved = event.save();
    let mut again = street.make_with(asked, &Chasers);
    street.around(|around| again.restore(&saved, &mut around.on));
    again
}

/// How often this was told.
pub(super) fn told(street: &Street, is: impl Fn(&Told) -> bool) -> usize {
    street.told.iter().filter(|line| is(line)).count()
}

/// The tiles of the rows `rows` from the 20th column to the 30th are shut: a wall across her side of the picture.
pub(super) fn wall_across(street: &mut Street, rows: std::ops::Range<i32>) {
    let cells = rows.flat_map(|row| (20..31).map(move |column| base::Cell::new(column, row)));
    street.ways.shut = cells.collect();
}
