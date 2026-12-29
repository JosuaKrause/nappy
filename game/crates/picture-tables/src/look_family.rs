//! **Which look draws a row**: the family its picture belongs to. The one place a row's picture picks how it is drawn,
//! as the abilities are the one place its data picks what it does. The root makes the look the family names.
//!
//! Replaces `src/events/simulation/views/event_looks.gd`.

use rows::event_def::Look;

/// The families of looks there are, each a way of laying pictures.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum LookFamily {
    /// One figure or thing, turned the way it faces.
    Figure,
    Rat,
    Steam,
    DogWalker,
    LooseDog,
    ChargingDog,
    LeafBlower,
    /// A vehicle, driving or standing.
    Vehicle,
    /// A man who comes after her on foot.
    Pursuer,
    /// Birds or beasts that scatter.
    Flock,
    /// Segments repeated across what they shut.
    Spread,
    Crash,
    SidewalkFilling,
    StreetLoop,
    /// People standing in a row.
    Rank,
    /// Barriers with a guard posted at them. Who stands there is [`crate::roadblock_man`]'s answer.
    Roadblock,
    Fire,
    Checkpoint,
    Boom,
    /// Nothing of its own in the street.
    Plain,
}

/// The family that draws a row whose picture is `look`.
pub fn look_family(look: Look) -> LookFamily {
    match look {
        Look::Cat
        | Look::Mouse
        | Look::Yeller
        | Look::Neighbor
        | Look::Busker
        | Look::Cyclist
        | Look::ChattingMother
        | Look::PosterCrew
        | Look::PosterCrewSquare
        | Look::ImpactCrater
        | Look::LaneCrater
        | Look::LoudspeakerMast
        | Look::Schoolchildren
        | Look::StreetChase
        | Look::FoodCart => LookFamily::Figure,
        Look::Rat => LookFamily::Rat,
        Look::Steam => LookFamily::Steam,
        Look::DogWalker => LookFamily::DogWalker,
        Look::LooseDog => LookFamily::LooseDog,
        Look::ChargingDog => LookFamily::ChargingDog,
        Look::LeafBlower => LookFamily::LeafBlower,
        Look::DeliveryVan
        | Look::FireEngine
        | Look::IceCreamVan
        | Look::Lorry
        | Look::PoliceCar
        | Look::UnmarkedVan
        | Look::RiotVan
        | Look::ArmyTruck
        | Look::MovingVan
        | Look::BurntOutCar
        | Look::RepairVan => LookFamily::Vehicle,
        Look::Robber
        | Look::RobberGivingChase
        | Look::MaskedPursuer
        | Look::DoorGuard
        | Look::VanGuardGivingChase
        | Look::GuardsmanGivingChase
        | Look::PolicemanGivingChase => LookFamily::Pursuer,
        Look::Birds | Look::Squirrels => LookFamily::Flock,
        Look::Barricade | Look::FallenTree => LookFamily::Spread,
        Look::CarAccident => LookFamily::Crash,
        Look::Cafe | Look::Skip | Look::Scaffolding | Look::Roadworks | Look::Stall => {
            LookFamily::SidewalkFilling
        }
        Look::BurstMain | Look::WorksFence | Look::CollapsedFrontage => LookFamily::StreetLoop,
        Look::Protest | Look::Firefight => LookFamily::Rank,
        Look::Roadblock | Look::ClosingRoadblock => LookFamily::Roadblock,
        Look::BurningBuilding => LookFamily::Fire,
        Look::CheckpointHut => LookFamily::Checkpoint,
        Look::CheckpointGate => LookFamily::Boom,
        // A burnt shell is drawn on the building it stands against, and the explosion nowhere: its badge alone shows it.
        Look::None | Look::BurntShell | Look::Explosion => LookFamily::Plain,
    }
}

#[cfg(test)]
mod tests;
