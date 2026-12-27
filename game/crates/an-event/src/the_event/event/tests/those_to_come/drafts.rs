//! Each side of a life that needs both modules is made by its own: what chases by `that_chase`, the rest by
//! `that_drive_or_leave`.

use crate::the_event::MakesTheOthers;
use ports::{Ability, AbilityKind};
use rows::EventDef;
use std::rc::Rc;

pub struct Drafts;

impl MakesTheOthers for Drafts {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        if let Some(real) = crate::that_drive_or_leave::make_one_that_drives_or_leaves(kind, row) {
            return real;
        }
        crate::make_one_that_chases(kind, row).expect("one that chases")
    }
}
