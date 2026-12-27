//! Which piece of a house stands where.
//!
//! [`Houses`] are all houses of a city: put up on its map once ([`put_up`]), dressed by the day, drawn. A [`house::House`] is
//! one of them: what covers it, what was rolled for it, and what its block has come to; its [`front::Front`] says which part
//! of the kit is laid where, [`stone::Stone`] what of stone a public building wears, [`roof_units`] what stands on its roof.
//! A house can lose a wall into the street: `house::falls` says which of its walls can and what is left of it.
//! What it has on the draw list is [`kept`] until something of it changes. [`home_door`] is her own street door, [`rooms`]
//! says which rooms run, and [`RoofSilhouettes`] what each thing on a roof throws.

#[cfg(test)]
mod a_city;
mod front;
mod home_door;
mod house;
mod houses;
mod kept;
mod laid;
#[cfg(test)]
mod old_answers;
mod put_up;
mod roof_outlines;
mod roof_units;
mod rooms;
mod stone;

pub use houses::Houses;
pub use roof_outlines::{RoofSilhouettes, traced_pictures};
