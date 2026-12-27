//! The resistance's tasks of a day, and what happens in the street beside them.
//!
//! **The happenings** ([`ResistanceHappenings`]) are what the story puts in the street that is no task: the neighbor who
//! leaves for work each morning, and the once-only happenings of the last days, each arriving a different way and
//! each leaving something the run keeps. [`NeighborStarts`] says where the neighbor of day 10's task may be drawn.
//!
//! **The tasks** ([`ResistanceTasks`]) are the day's one step: which it is, where it stands and who guards it, from the dawn
//! on. What she does to it while she walks is not here yet; it will ask [`ResistanceHappenings::take_the_park`] as she
//! reaches the swing, and [`NeighborStarts`] where day 10's neighbor sets off.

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
pub use tasks::{OnOffer, ResistanceTasks};
