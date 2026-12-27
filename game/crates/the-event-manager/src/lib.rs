//! The live events, the order in which their parts are stepped, and which event is sent to her while she walks.
//!
//! One crate, since what sends an event and what holds it ask each other at every step. The third column of
//! `game/parts-of-the-old-game.tsv` says which old script is whose module.

mod manager;
mod sent_to_her;

pub use manager::{
    AroundTheEvents, AroundTheWalls, BeforeTheRows, Blackout, EventManager, Living, Pastes,
    PlannedBy, PosterWalls, StreamsBy, WalkPlans, before_the_rows, hold_the_streets,
};
pub use sent_to_her::Director;
