//! What is laid on a made city: street trees, fixtures, sacks, litter, graffiti, the ground's pieces, and what is dealt
//! behind the windows.
//!
//! The fixtures are laid once, when the city is finished (`fixtures_for()`). The rest is laid each day or asked of
//! one object: `Dressing` holds the day's sacks, litter and the run's tags, `WindowDeals` the rooms of every house.

mod dressing;
mod fixtures;
mod graffiti;
mod ground;
mod lights;
mod litter;
mod sacks;
mod spots;
mod taken;
mod trees;
mod windows;

pub use dressing::Dressing;
pub use fixtures::fixtures_for;
pub use graffiti::GraffitiPlaces;
pub use ground::ground_of;
pub use windows::WindowDeals;
