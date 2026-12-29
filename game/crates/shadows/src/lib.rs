//! The outlines of the shadows of houses and roofs.
//!
//! **Everything here follows from where the houses stand and what stands on their roofs**, and neither changes in a run. So
//! [`HousesShade`] is made once for a city, works each roof and each patch of ground out when it is first asked for, and
//! keeps it: a step asks nothing of it, a picture reads what is kept, and nothing is cut twice. What lies near is worked
//! out ahead, a few pieces at a time ([`HousesShade::work_ahead`]), so that no picture waits for it.

mod falls;
mod ground;
mod houses_shade;
mod roofs;

pub use houses_shade::HousesShade;
