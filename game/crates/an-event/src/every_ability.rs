//! Which of the crate's modules makes an ability the core does not make itself.

use crate::MakesTheOthers;
use crate::that_chase::make_one_that_chases;
use crate::that_drive_or_leave::make_one_that_drives_or_leaves;
use ports::{Ability, AbilityKind};
use rows::EventDef;
use std::rc::Rc;

/// All of them: what chases, and what drives or leaves. Whoever puts a day's events together hands this one to
/// [`crate::compose`].
pub struct EveryAbility;

impl MakesTheOthers for EveryAbility {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability> {
        make_one_that_chases(kind, row)
            .or_else(|| make_one_that_drives_or_leaves(kind, row))
            .expect("a kind the core does not make is one of the two modules'")
    }
}
