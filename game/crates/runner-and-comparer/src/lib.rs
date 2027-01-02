//! The game run with no screen: reads recordings and names the first step and thing that differ.
//!
//! **A recorded walk** is one day, written step by step by either game; its form is `game/recordings/steps/README.md`.
//! [`play`] walks one again with a [`Game`] and writes the same form, [`compare`] lays two beside each other. Both go
//! through their files step by step and hold no more than a few steps at once.
//!
//! What this crate gives its command ([`cli`]) is all it gives: no part and nothing of the page names it.

mod answers;
mod bounds;
pub mod cli;
mod compare;
mod drawn;
mod draws;
mod fault;
mod groups;
mod head;
mod left_out;
mod logs;
mod md5;
mod new_game;
mod owed;
mod pairing;
mod reader;
mod recorded;
mod report;
mod runner;
mod step;
#[cfg(test)]
mod toy;
mod writer;

pub use answers::Question;
pub use bounds::Bounds;
pub use compare::{
    Alone, Asked, AskedAt, Ended, Finding, First, Lack, Report, Steps, Tally, Verdict, compare,
};
pub use draws::draws_between;
pub use fault::Fault;
pub use groups::{GROUPS, group_named, head_lines};
pub use head::{Head, MovedBy};
pub use left_out::LeftOut;
pub use logs::{LogReport, compare_logs, lines_of_both};
pub use new_game::NewGame;
pub use reader::WalkReader;
pub use runner::{Game, Given, GivenHer, play};
pub use step::{Kept, Step};
pub use writer::{StepBook, WalkWriter};
