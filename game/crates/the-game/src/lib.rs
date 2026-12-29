//! The root: puts the parts together and owns the order of a step.
//!
//! [`Made`] is what is there once for the page (the table of the pictures, their sizes, every look), [`City`] one city with
//! all that stands in it, [`People`] who walks and drives there, [`Day`] a day in it with her, a section of the escape too, and [`Play`] all of them and the only place that says who
//! steps before whom ([`ports::CITY_STEP`]) and who draws before whom. [`Page`] hands it to the browser's page.

mod chalk_marks;
mod city;
mod comers;
mod cordon;
mod dawn;
mod day;
mod debug_view;
mod edge_walls;
mod escape;
mod evening;
mod events;
mod front;
mod ground;
mod indoors;
mod kept_run;
mod last_puffs;
mod looks;
mod made;
mod no_streets;
mod page;
mod papered;
mod people;
#[cfg(test)]
mod placements;
mod play;
mod run_log;
mod tasks_ask;
mod tried;
mod words;

pub use city::{Checks, City};
pub use dawn::Planned;
pub use day::Day;
pub use edge_walls::EdgeWalls;
pub use events::{Events, StandsStill};
pub use front::Shown;
pub use made::Made;
pub use page::{FILES, Page};
pub use people::{Counted, People};
pub use play::{
    Actor, CrowdOfAScene, OnAScene, Opens, Placed, Play, Plays, STEPS_BEFORE_THE_FIRST_DAY,
    SceneBegins, SceneDawn, Staged, StagedEvent, Stages, run_of,
};
pub use run_log::RunLog;
pub use tried::table as table_of_the_checkout;
pub use words::run_config;
