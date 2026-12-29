//! The park's cordon and its officers: day 12's park, closed round the edge by police once she has reached its swing.
//!
//! **What holds what.** [`ParkCordon`] is the whole of it, built of pieces with one decision each:
//! `line` (the edge cut into stretches), `walks` (how an officer's walk is laid round what stands), `plan` (the last
//! gap, who tapes what, where they come from and when the gap closes), `officer` (one man's walk), `trail` (where he
//! stands while his round goes on), `taping` (which stretch is taped when), `strung` (poles, the loose tape and the arm
//! that carries them), `leaving` (who is walked out) and `kept` (the walk home swept once and repaired).
//!
//! Replaces `src/resistance/park_cordon.gd`, `park_cordon_ground.gd`, `kept_walk_field.gd`, `cordon_officer.gd`,
//! `cordon_trail.gd`, `cordon_stringer.gd`, `cordon_ribbon.gd`, `cordon_pole.gd`, `cordon_tape.gd`,
//! `dropping_arm.gd`, `carried_poles.gd` and `park_leaver.gd`.

mod cordon;
mod kept;
mod leaving;
mod line;
mod look;
mod officer;
#[cfg(test)]
mod old_game;
mod plan;
#[cfg(test)]
mod rig;
mod strung;
mod taping;
#[cfg(test)]
mod tests;
mod trail;
mod walks;

pub use cordon::ParkCordon;
pub use kept::KeptWalkField;
pub use look::{CordonHands, CordonLook};
