//! Which event is sent to her while she walks, and where.
//!
//! What stands here is asked by the manager through [`ports::SendsToHer`]; each question has a file of its own.

mod down_her_line;
mod encounters;
mod queue;
mod siting;
