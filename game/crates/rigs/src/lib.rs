//! A walk by a script through the whole game.
//!
//! [`script`] is what `--walk` asks for, pressed for its times, [`planner`] finds the way to calm ground and home as the
//! old rig did and [`rig`] walks it. Both say what is held as a [`Press`], which whoever runs the game turns into her keys.
//!
//! [`cost_table`] is another kind of rig: she walks past one event of each row of the catalogue, and what that lands is
//! `docs/COSTS.md`.

pub mod cost_table;
#[cfg(test)]
mod drawn;
mod keys;
pub mod planner;
pub mod rig;
pub mod script;
mod seen;
pub mod weighted;

pub use keys::Press;
pub use planner::Planner;
pub use rig::Rig;
pub use script::{Plan, Step, Walk, Walker};
pub use seen::{Moment, Offer, Seen, Spawns, Tasks};
