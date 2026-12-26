//! A walker's step, and the body walkers and cars share.
//!
//! [`Body`] is a body of the crowd whatever it is: its lane, its look ahead, its held step, its placements and its plan. It
//! holds its kind in a box and asks it at the points where a walker and a car differ. [`Walker`] is the kind on foot.
//! Beside them stand what the keeper owns and lends: the places at the curbs, the lines at the huts, the field round her,
//! and what of a street is clear of everything.

mod body;
mod clear_ground;
mod curb_ground;
mod curb_wait;
mod curbs;
mod field;
mod huts;
mod kit;
mod lane_plan;
mod places;
mod walker;

#[cfg(test)]
mod tests;

pub use body::{Body, is_out_of_view};
pub use clear_ground::ClearGround;
pub use curb_ground::CurbGrounds;
pub use curbs::Curbs;
pub use field::Field;
pub use huts::Huts;
pub use kit::Kit;
pub use places::Places;
pub use walker::Walker;
