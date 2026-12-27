//! The root: puts the parts together and owns the order of a step.
//!
//! [`Made`] is what is there once for the page (the table of the pictures, their sizes, every look), [`City`] one city with
//! all that stands in it, [`Day`] a day in it with her, and [`Play`] the three of them and the only place that says who
//! steps before whom ([`ports::CITY_STEP`]) and who draws before whom. [`Page`] hands it to the browser's page.

mod city;
mod day;
mod edge_walls;
mod made;
mod page;
mod play;
#[cfg(test)]
mod tried;
mod words;

pub use city::City;
pub use day::Day;
pub use edge_walls::EdgeWalls;
pub use made::Made;
pub use page::{FILES, Page};
pub use play::{Play, run_of};
pub use words::run_config;
