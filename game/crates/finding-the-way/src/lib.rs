//! **Ways on a map**: where a body may stand and go, the ways between two places, where a thing may start, how a chaser
//! follows her round the buildings, how far it is on foot to the places a task stands, and what she means to a vehicle
//! on the way it will drive.
//!
//! **Nothing here holds the world.** Every question names the ground it is asked of, since what stands on it changes
//! inside a step. What is kept between steps is three things, and each is dropped at a dawn: the day's region a
//! [`SpawnSiting`] asks its ground rules with, the sweeps of one chaser's [`ChaseWay`], and the sweep of one
//! [`SweptWalk`].
//!
//! Where a car gives way (`src/world/give_way.gd`) is in the contracts, `base::crowd_numbers` and
//! `facts::TrafficSignals`, and the repair of a walk's field (`walk_field_repair.gd`) is `facts::walk_repair`.
mod chase_way;
mod navigator;
mod past_her;
mod spawn_siting;
mod walk_field;

pub use chase_way::ChaseWay;
pub use navigator::Navigator;
pub use past_her::WayPastHer;
pub use spawn_siting::SpawnSiting;
pub use walk_field::SweptWalk;

#[cfg(test)]
mod drawn_ground;
