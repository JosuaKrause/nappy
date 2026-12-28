//! The city's regions, and the closures, walls and doors of a day.
//!
//! The regions are made once with the city (`assign_regions()`). What a day does with them, the walls and doors, the
//! streets kept open for a fire engine and the closed streets, is planned at each dawn (`day`).

mod day;
#[cfg(test)]
mod drawn;
mod regions;

pub use day::{
    DayToPlan, NotClosed, PinnedClosures, pin_closures, plan_closures, plan_fire_streets,
    plan_walls_and_doors, stand_a_door,
};
pub use regions::assign_regions;
