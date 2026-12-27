//! The day's routes from a map: the tree of ways from her door to the calm areas, the ground round it, and the walks of
//! the lesson days.
//!
//! What is read of them is a value of `facts` (`RouteTree`, `Corridor`, `TutorialRoute`); this crate makes the values. It
//! reads the finished city, and the city drawn so far where `city-making` asks for the run's reference tree. All that is
//! drawn comes from a stream of its own, by the city's seed and the day.

mod area_bars;
#[cfg(test)]
mod drawn;
mod found_corridor;
mod growing;
mod growth_graph;
mod lesson_line;
mod lesson_walk;
mod lesson_walks;
mod tree_so_far;

pub use growing::{routes_for_day, routes_for_the_run};
pub use lesson_walk::lesson_route;
pub use lesson_walks::LaidWalks;
