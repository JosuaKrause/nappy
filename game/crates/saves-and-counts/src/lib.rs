//! The save, and the names sent to the page counter.
//!
//! Two mechanisms that share nothing:
//!
//! - **The save** ([`save`] the text, [`keeper`] where and when it is kept, [`resume`] what taking a run up again
//!   costs): the run as the old game's JSON, field for field.
//! - **The page's counts** ([`counter`] which name is sent for what happens, [`gate`] whether this page may count at
//!   all and what holds a name until the counter's script is there).

pub mod counter;
pub mod gate;
pub mod keeper;
pub mod resume;
pub mod save;

#[cfg(test)]
mod old_game;

pub use counter::{Counted, VisitCounter};
pub use gate::{Gate, Outbox, THE_NEW_GAME_HAS_TAKEN_OVER, old_file_to_ask_for};
pub use keeper::{GameSave, key_of, name_of_the_old_file};
pub use resume::{TakenUp, take_up, take_up_after_a_fault};
pub use save::{FORMAT_VERSION, Resumed, Walk, file_text, read};
