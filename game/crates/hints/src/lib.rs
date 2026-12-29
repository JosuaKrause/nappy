//! The hints, from what is live: which thought or sign helps her now, shown in the bubble over her.
//!
//! The root makes one [`HintWatch`] for the whole game. At each walk's start it calls
//! [`HintWatch::begin_walk`], and [`HintWatch::get_ready`] once the day's plan is laid, since what a watcher works
//! out there reads the plan's soft seals. It steps it once a step, at `ports::StepPart::Hints`, with what it
//! lends of the game ([`Around`]), and calls [`HintWatch::leave`] as the world she walks is left. `figures` draws
//! what [`HintWatch::bubble`] answers, and what the cloud says goes on the list of what happened
//! ([`ports::Told`]).
//!
//! **The hints are not stepped behind the title, nor before the day begins at her door**: until then she does not
//! walk, and no second on her doorstep counts.
//!
//! **Today's chalk mark is the resistance's to hand in** ([`Around::mark`]): the root asks the resistance's tasks
//! where the mark on offer is and lends it each step. It is `None` while none is on offer, and until a part
//! answers it the chalk mark's thought never comes.

mod around;
mod far_sidewalk;
mod frame;
mod her_way;
mod kind;
mod nearest_crossing;
mod pictures;
mod seen;
mod shut_streets;
mod sign;
#[cfg(test)]
mod testing;
mod watch;
mod watcher;
mod watchers;
mod way;
mod way_back;
mod way_to_route;

pub use around::Around;
pub use kind::HintKind;
pub use pictures::CHALK_DRAWING;
pub use watch::{HintWatch, Says};
