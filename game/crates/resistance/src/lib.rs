//! The resistance's tasks of a day, and what happens in the street beside them.
//!
//! **The happenings** ([`ResistanceHappenings`]) are what the story puts in the street that is no task: the neighbor who
//! leaves for work each morning, and the once-only happenings of the last days, each arriving a different way and
//! each leaving something the run keeps. [`NeighborStarts`] says where the neighbor of day 10's task may be drawn.
//!
//! **The tasks** ([`ResistanceTasks`]) are the day's one step: which it is, where it stands and who guards it, the mark
//! while she walks and the touch that completes a place. A task with rules of its own hangs in as a module of its own;
//! day 12's asks [`ResistanceHappenings::take_the_park`], day 10's [`NeighborStarts`].
//!
//! **The warnings** of both are answered for by one, [`ResistanceWarnings`].

mod happenings;
mod neighbor_starts;
mod raid_vans;
mod tasks;
#[cfg(test)]
mod testing;

pub use happenings::{
    BesideHer, COLUMN_DAY, MARKET_DAY, ResistanceHappenings, every_days_pages, pages_of,
};
pub use neighbor_starts::{NeighborStarts, StartsAmong};
pub use tasks::{
    ForTheTask, MARK_GUARD_WITHIN, OnOffer, PinnedTask, ResistanceTasks, ResistanceWarnings, Touch,
};
