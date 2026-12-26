//! The city's regions, and the closures, walls and doors of a day.
//!
//! The regions are made once with the city (`assign_regions()`). What a day does with them (the walls and doors, the
//! closed streets, the fire engine's street, the narrow task's places) comes with `seals` in step 3, and the heads of
//! those stand in `day` with no body.

mod day;
mod regions;

pub use day::{narrow_target_tiles, plan_closures, plan_fire_streets, plan_walls_and_doors};
pub use regions::assign_regions;
