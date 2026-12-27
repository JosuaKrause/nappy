//! The hints, from what is live: which thought or sign helps her now, shown in the bubble over her.
//!
//! The root makes one [`HintWatch`], starts it at each walk ([`HintWatch::begin_walk`]) and steps it once a step
//! ([`HintWatch::step`]) with what it lends of the game ([`Around`]); `figures` draws what
//! [`HintWatch::bubble`] answers, and what the cloud says goes on the list of what happened ([`ports::Told`]).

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
mod watch;
mod watcher;
mod watchers;
mod way;
mod way_back;
mod way_to_route;

pub use around::Around;
pub use kind::HintKind;
pub use watch::{HintWatch, Says};

#[cfg(test)]
mod testing;
