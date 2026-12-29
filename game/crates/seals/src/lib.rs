//! The seals of a day from a map and its routes: which streets and sidewalks a day shuts beside its routes, with what,
//! and the house fronts that fall among them.
//!
//! Replaces `src/routes/seal_planner.gd`. The bodies of a wall and of an alley's mouth, which the regions ask too, stand
//! in `facts::plan::barriers`.
//!
//! **Every street off the day's routes is sealed**: a hard seal takes the whole street, a soft seal one body on each
//! sidewalk and leaves the road. The routes, her doorstep's street and, on most days, the main road stay open. What is
//! sealed is checked as it is placed and never taken away to repair a guarantee; the one pass that removes bodies only
//! adds ground she can reach.

mod alleys;
#[cfg(test)]
mod drawn;
mod ground;
mod mouths;
mod pictures;
mod place;
mod plan;
mod sited;
mod sites;
mod ways;

pub use ground::{SealGround, may_seal};
pub use mouths::named_mouth_notes;
pub use pictures::{Candidate, Strength, candidate_named, has_a_fall_on, offers};
pub use plan::{DayToSeal, plan_day};
pub use sited::{SealMarks, SitedSeal};
pub use sites::seal_street;
