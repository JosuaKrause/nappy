//! Which picture a figure shows at which stride.
//!
//! **A look is a table of picture numbers and nothing else.** Every name is asked of the table of the pictures once,
//! when the look is made, so that drawing a figure builds no name and no list: it works out a way, a frame and a
//! place, and writes on the draw list.

mod her_look;
mod picture;

pub use her_look::HerLook;
