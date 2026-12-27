//! The look of an event's people and animals, and of what lies across a street or rises from a floor. Each is a
//! [`paint::Look`] of one [`ports::EventSeen`] and keeps nothing of it: what goes on from step to step is in
//! [`ports::Carried`]. The root makes the look a row's family names.

mod dogs;
mod figure;
mod flock;
mod leaf_blower;
mod leash;
mod pursuer;
mod rank;
mod spread;
mod vents_and_rats;

#[cfg(test)]
pub(crate) mod testing;
#[cfg(test)]
mod tests;

pub use dogs::{ChargingDogLook, DogWalkerLook, LooseDogLook};
pub use figure::{FigureLook, PartLayer};
pub use flock::FlockLook;
pub use leaf_blower::LeafBlowerLook;
pub use pursuer::{PoseOf, PursuerLook};
pub use rank::RankLook;
pub use spread::SpreadLook;
pub use vents_and_rats::{RatLook, SteamLook, steam_puffs};
