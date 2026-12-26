//! How five parts of the events write against the contract: the event with its abilities, those that chase, dawn's draw, the
//! manager with its own events, and the resistance. Written by a reviewer from the old scripts; **no line may be taken out
//! of it**, since each stands for a call some part makes. It runs nothing: that it compiles is what it holds.
#![allow(
    dead_code,
    unused_variables,
    unused_mut,
    unused_imports,
    reason = "callers that nobody calls"
)]

pub mod chase;
pub mod dawn;
pub mod event;
pub mod happenings;
pub mod manager;
