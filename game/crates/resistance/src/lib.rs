//! The resistance's tasks of a day, and what happens in the street beside them.
//!
//! **The happenings** ([`ResistanceHappenings`]) are what the story puts in the street that is no task: the neighbor who
//! leaves for work each morning, and the once-only happenings of the last days, each arriving a different way and
//! each leaving something the run keeps. [`NeighborStarts`] says where the neighbor of day 10's task may be drawn.
//!
//! **The tasks themselves are not here yet**: the director that offers them, the contact she touches and the table of the
//! officers' hands are a later change's, in this crate. What they will ask of the happenings is
//! [`ResistanceHappenings::take_the_park`] as she reaches the swing, and of this crate [`NeighborStarts`].

mod happenings;
mod neighbor_starts;
mod raid_vans;
#[cfg(test)]
mod testing;

pub use happenings::{
    BesideHer, COLUMN_DAY, MARKET_DAY, ResistanceHappenings, every_days_pages, pages_of,
};
pub use neighbor_starts::{NeighborStarts, StartsAmong};
