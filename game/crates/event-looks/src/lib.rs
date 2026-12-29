//! The look of an event, from a value.
//!
//! One crate, since the picker of a look (the old `EventLook`) names looks of both kinds. The third column of
//! `game/parts-of-the-old-game.tsv` says which old script is whose module. What both need stands once, in `common`.

mod common;
mod people_and_animals;
mod vehicles_and_barriers;

pub use people_and_animals::*;
pub use vehicles_and_barriers::*;

#[cfg(test)]
mod tests;
