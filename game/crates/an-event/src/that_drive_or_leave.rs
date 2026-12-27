//! What drives, parks, lets men out, walks a way or goes when its time is over.
//!
//! Three abilities stand beside the core: the departure, the walk along a route and the car, which is the walk with its
//! driving round it. [`WayOn`] lays the legs of a route that is worked out as it goes.

mod car_berth;
mod car_driving;
mod departure;
mod door_queue;
mod route_walk;
mod station_way;
#[cfg(test)]
mod testing;
mod trailing_back;
mod way_on;

use ports::{Ability, AbilityKind};
use rows::EventDef;
use std::rc::Rc;

pub use way_on::WayOn;

/// The ability of this kind where it is one of these three, `None` for the chasing ones.
pub fn make_one_that_drives_or_leaves(
    kind: AbilityKind,
    row: &Rc<EventDef>,
) -> Option<Box<dyn Ability>> {
    match kind {
        AbilityKind::Departure => Some(Box::new(departure::Departure::default())),
        AbilityKind::RouteWalk => Some(Box::new(route_walk::RouteWalk::default())),
        AbilityKind::CarDriving => Some(Box::new(car_driving::CarDriving::of(row))),
        AbilityKind::SeenWarning
        | AbilityKind::Unreachable
        | AbilityKind::Trail
        | AbilityKind::Hold
        | AbilityKind::Bump
        | AbilityKind::SetOffRun
        | AbilityKind::NoticeRun
        | AbilityKind::Pursuit
        | AbilityKind::Investigation
        | AbilityKind::Grab
        | AbilityKind::Officer
        | AbilityKind::Flock
        | AbilityKind::BarrierPost => None,
    }
}
