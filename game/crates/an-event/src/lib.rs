//! A live event: its core, its abilities, and what is to be seen of it.
//!
//! One crate, since the abilities and the core ask each other at every step. An ability is still a field of its own
//! beside the core and is handed the core while it runs. The third column of `game/parts-of-the-old-game.tsv` says which
//! old script is whose module.

mod that_chase;
mod that_drive_or_leave;
mod the_event;

pub use that_chase::make_one_that_chases;
pub use that_drive_or_leave::{WayOn, make_one_that_drives_or_leaves};
pub use the_event::{Event, Kit, MakesTheOthers, compose};
