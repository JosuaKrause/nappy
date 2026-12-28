//! The run log, line for line.
//!
//! The mechanisms, each with what it keeps, who asks it and when:
//!
//! - [`keeps_a_log`]: whether this page logs at all, asked by the root before it opens the book.
//! - [`Book`]: the lines, the day's clock and the attempts at each day. Whoever writes a line writes it here; the root
//!   takes the lines out and hands each to the page.
//! - [`session`]: what heads a walk, what stands there once it is planned, and how it ended. The root asks it as the
//!   run flow gets there: a world stands, a day is planned, a day ends.
//! - [`Observer`]: what is seen by itself, asked once after each step with a [`Walk`], a value of borrows. Each watch is
//!   a small struct with its own state, and the observer calls them in the old game's order in one place. They are no
//!   boxed list: two of them are read at dusk (the trail and the events met) and one tells another (a turn names the
//!   barrier just seen).
//!
//! - [`Keeping`]: the runs in the browser's store, handed every line as it is taken from the book.
//! - The picture of a day's grid: the session draws it at dawn and at dusk and hands it to the page.
//!
//! Nothing here draws, sets or orders anything of the game: every input is a shared borrow.

mod book;
mod gate;
mod keeping;
mod map;
mod observer;
pub mod session;
#[cfg(test)]
mod testing;
#[cfg(test)]
mod tests;

pub use book::Book;
pub use gate::keeps_a_log;
pub use keeping::Keeping;
pub use observer::{BadgeSeen, Observer, Strands, Walk};
