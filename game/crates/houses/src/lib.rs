//! Which piece of a house stands where.
//!
//! [`house::House`] is one house: what covers it, what was rolled for it once, and what its block has come to. Its
//! [`front::Front`] says which part of the kit is laid where, [`stone::Stone`] what of stone a public building wears, and
//! [`roof_units`] what stands on its roof.
#![allow(
    dead_code,
    reason = "nothing puts the houses up yet, so nothing outside asks them"
)]

mod front;
mod house;
mod laid;
mod roof_units;
mod stone;
