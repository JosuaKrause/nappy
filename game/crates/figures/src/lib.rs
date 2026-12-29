//! Which picture a figure shows at which stride.
//!
//! **A look is a table of picture numbers and nothing else.** Every name is asked of the table of the pictures once,
//! when the look is made, so that drawing a figure builds no name and no list: it works out a way, a frame and a
//! place, and writes on the draw list. The bubble over her is the one that asks by name, since what it holds changes with
//! the thought. The cars of an opening shot are laid out here as well ([`PanTimetable`]).

mod car_look;
mod crowd_look;
mod her_look;
#[cfg(test)]
mod modelled_old_game;
#[cfg(test)]
mod old_game;
mod pan_timetable;
mod picture;
mod thought_look;
mod walker_look;

pub use crowd_look::CrowdLook;
pub use her_look::HerLook;
pub use pan_timetable::PanTimetable;
pub use thought_look::{CloudStand, ThoughtLook, ThoughtOverHer};
