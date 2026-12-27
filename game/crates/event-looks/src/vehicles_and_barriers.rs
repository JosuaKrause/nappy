//! The look of what is no figure and no animal: vehicles and their lamps, roadblocks, huts and booms, a crash, works and
//! what fills a sidewalk, what shuts a whole street, and fire. Each is a [`paint::Look`] of one [`ports::EventSeen`] and
//! keeps nothing of it: what goes on from step to step is in the value. The root makes the look a row's family names.

mod boom;
mod checkpoint;
mod crash;
mod fire;
mod lamps;
mod roadblock;
mod sidewalk_filling;
mod street_loop;
mod vehicle;

pub use boom::BoomLook;
pub use checkpoint::CheckpointLook;
pub use crash::CrashLook;
pub use fire::FireLook;
pub use roadblock::{PieceLaid, PiecesOf, RoadblockLook};
pub use sidewalk_filling::SidewalkFillingLook;
pub use street_loop::StreetLoopLook;
pub use vehicle::VehicleLook;

#[cfg(test)]
mod tests;
