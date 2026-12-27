//! The core of a live event, and what is to be seen of it.
//!
//! [`Event`] is what the manager holds: a [`core::Core`] (place, phase, clocks, charge, what landed) and the abilities
//! beside it, each in a slot of its own. For its turn an ability is taken out of its slot and lent the core through a
//! [`turn::Turn`], which finds the others by asking them in order. **The one whose turn it is does not hear what is asked
//! meanwhile**: it is out of its slot, and what the others ask of it in that moment gets the answer of an event without it.
//! What takes an event away has to ask whoever ended it, so it begins once everybody is back in his slot.
//!
//! What pursues, drives or leaves is made by the other two modules and handed in by [`MakesTheOthers`].

mod bump;
mod charge_record;
mod compose;
mod core;
mod drawn_box;
mod event;
mod figure;
mod hold;
mod landed;
mod noise;
mod notice_run;
mod seen_warning;
mod set_off_run;
#[cfg(test)]
pub(crate) mod testing;
mod trail;
mod turn;
mod unreachable;

pub use compose::{MakesTheOthers, compose};
pub use event::{Event, Kit};
/// What one was moved by, for whatever drives or leaves.
pub(crate) use turn::moved_by;
