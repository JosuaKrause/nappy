//! The sea wall and the water at the city's edge, drawn: where the two ways out, the quay's rail and lanterns stand,
//! what of them is drawn each picture and what of them hangs over the street, and the water of a park's fountain.
//!
//! The harbor's water and the splash up the wall are [`paint::Harbor`]'s, laid by the ground.

mod fountain;
mod look;
mod places;

pub use fountain::FountainWater;
pub use look::EdgeLook;
pub use places::{Edge, RailRun};
