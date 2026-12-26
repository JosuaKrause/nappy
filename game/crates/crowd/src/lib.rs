//! The crowd: a walker's step, a car's step, and who is kept where.
//!
//! One crate, since a walker and a car share one body (the old `LaneMover`) and the keeper steps both. Three modules,
//! so that they can be written side by side: the third column of `game/parts-of-the-old-game.tsv` says which old script
//! is whose. What one asks of another is asked here, by whoever writes the crate; `ports` holds what others ask.

mod cars;
mod keeper;
pub mod kind;
mod walkers;
