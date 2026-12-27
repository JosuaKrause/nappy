//! Finished results: the map and its questions, the street network, closures, the day's routes, an event's plan, where a body stands, the run's state.
//!
//! **What is a value here and what is not.** A dawn is a chain in which each piece makes a result the next one reads:
//! the city, its regions, the day's ground, the routes, the closures, the walls and doors, the day's plan (`dawn`). Each
//! is one value here. None of them makes itself: the making is a part's, which fills the value through a constructor or a
//! writer that stands beside it. What is *asked while the game runs of something that runs* (the live events, the
//! way-finder, a place judged and taken) is a trait in `ports`.
//!
//! **A few values here are changed by the steps of the walk** and are no finished result: `Moves`, `TrafficSignals`,
//! `GateState`, `PlanToday`, the bodies on `Today` and the `RunState`. They are plain records that many read and one
//! changes, so they stand beside the results they are read with.
//!
//! **The map is one box that is only read** (`CityMap`); what a day changes on it is `Today`; the two together, borrowed
//! for one call, are `CityNow`, which answers everything the old `CityMap` answered.
//!
//! | Folder | Holds |
//! |---|---|
//! | `map`, `moves` | the city, its ground today, its parks and fixtures; who means to step where |
//! | `ways` | what can be reached, closures, the regions' walls and doors, the day's routes |
//! | `plan`, `run`, `record` | an event's plan, where a body stands, the run's state, and the form of each result in a file |
//!
//! **A dawn writes the day's ground in one order, and `Today` has it**, in its own doc: what each step lays, and what it
//! finds of the day before still standing. It is listed there alone. Round it:
//!
//! - **Before**: `RunState` begins the day (`begin_day()`) and brings the blocks' arcs to it (`CityState::begin_day()`).
//!   From these two comes what `Today::repaint()` is handed: the arcs, and `DawnWishes` (the day, its act, the calm areas
//!   she has used in it, the park that is fenced).
//! - **What is made of the day's ground, and by whom**: `ChalkMarks::of()`, the marks as the ground painted has them.
//!   `ReachabilityGrid::build()`, that ground contracted, and the routes grown on it, `RouteTree` with its `Corridor` (a
//!   lesson day's walk is a `TutorialRoute`). The walls and doors (`RegionPlan`) and the closures, both kept off the
//!   routes, which `DayStreets` holds together with the walk. `CalmAreas` and `DayEvents`, which take the day's
//!   `EventPlan`s, each put down where the ground lets it (`is_legal_ground()`, `target_ground()`). `PlanToday` is what
//!   the walk then changes of each.
//! - **After**: on a day that shuts the used calm (`DaySpec::shuts_the_spent_calm()`), the run is told of the fence
//!   (`RunFacts::remember_fenced_park()`), or the next dawn chooses another.
//!
//! `tests/old_game/a_whole_dawn.rs` plays two days of a run through all of it.
// A place on a street is told by what the old code tells it by.
#![allow(clippy::too_many_arguments)]

mod below;
mod ids;

/// The city and its ground.
pub mod map {
    pub mod blocks;
    pub mod city_draft;
    pub mod city_map;
    pub mod crowd_lanes;
    pub mod fixtures;
    pub mod held_streets;
    pub mod marks_and_lights;
    pub mod mover;
    pub mod park_furniture;
    pub mod park_layout;
    pub mod route_cells;
    pub mod station_way;
    pub mod street_network;
    pub mod tiles;
    pub mod today;
    pub mod tutorial_ground;
    pub mod walk_repair;
    pub mod world_map;
}

/// Who means to step where.
pub mod moves {
    pub mod all_moves;
    pub mod proposed_moves;
    pub mod roads_shared;
    pub mod separation;
}

/// What can be reached and what is shut.
pub mod ways {
    pub mod calm_edge;
    pub mod corridor;
    pub mod day_streets;
    pub mod dug_up;
    pub mod reach;
    pub mod region_plan;
    pub mod road_closure;
    pub mod route_tree;
    pub mod tutorial_route;
}

/// The day's events as they were decided.
pub mod plan {
    pub mod barriers;
    pub mod body_stance;
    pub mod day_events;
    pub mod day_plan;
    pub mod event_plan;
    pub mod fall_places;
    pub mod location;
    pub mod placing;
    pub mod plan_today;
    pub mod shut_ground;
    pub mod standing;
}

/// The run from one day to the next.
pub mod run {
    pub mod attempt;
    pub mod calendar;
    pub mod day_end;
    pub mod header;
    pub mod news;
    pub mod run_state;
    pub mod shown;
}

pub mod record;

pub use ids::*;
pub use map::walk_repair;
pub use map::{
    blocks::*, city_draft::*, city_map::*, crowd_lanes::*, fixtures::*, held_streets::*,
    marks_and_lights::*, mover::*, park_furniture::*, park_layout::*, route_cells::*,
    station_way::*, street_network::*, tiles::*, today::*, tutorial_ground::*, world_map::*,
};
pub use moves::{all_moves::*, proposed_moves::*, roads_shared::*, separation::*};
pub use plan::{
    barriers::*, body_stance::*, day_events::*, day_plan::*, event_plan::*, fall_places::*,
    location::*, placing::*, plan_today::*, shut_ground::*, standing::*,
};
pub use run::calendar::*;
pub use run::{attempt::*, day_end::*, header::*, news::*, run_state::*, shown::*};
pub use ways::{
    calm_edge::*, corridor::*, day_streets::*, dug_up::*, reach::*, region_plan::*,
    road_closure::*, route_tree::*, tutorial_route::*,
};
