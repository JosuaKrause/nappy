//! The abilities of events that come after her or keep somebody back: pursuit, the grab of a passer-by, the man on foot,
//! the flock, the vehicle that investigates and the guards at a barrier.
//!
//! Each keeps its own state and asks the others through the core it is lent. **A chaser's way round to her is lent with its
//! turn** ([`ports::AroundAnEvent::chase`]); whether it has one is the pursuit's to keep.

mod barrier_post;
mod far_guard;
mod flock;
mod grab;
mod investigation;
mod kept;
mod officer;
mod pursuit;
#[cfg(test)]
mod testing;
#[cfg(test)]
mod tests;

use ports::{Ability, AbilityKind};
use rows::EventDef;
use std::rc::Rc;

/// The ability of this kind for `row`, `None` for a kind that is another module's. Who puts an event together
/// ([`crate::MakesTheOthers`]) asks here first.
pub fn make_one_that_chases(kind: AbilityKind, row: &Rc<EventDef>) -> Option<Box<dyn Ability>> {
    match kind {
        AbilityKind::Pursuit => Some(Box::new(pursuit::Pursuit::of(row))),
        AbilityKind::Grab => Some(Box::new(grab::Grab::default())),
        AbilityKind::Officer => Some(Box::new(officer::Officer::default())),
        AbilityKind::Flock => Some(Box::new(flock::Flock::default())),
        AbilityKind::Investigation => Some(Box::new(investigation::Investigation::of(row))),
        AbilityKind::BarrierPost => Some(Box::new(barrier_post::BarrierPost::default())),
        AbilityKind::SeenWarning
        | AbilityKind::Unreachable
        | AbilityKind::Trail
        | AbilityKind::Hold
        | AbilityKind::Bump
        | AbilityKind::SetOffRun
        | AbilityKind::NoticeRun
        | AbilityKind::CarDriving
        | AbilityKind::RouteWalk
        | AbilityKind::Departure => None,
    }
}
