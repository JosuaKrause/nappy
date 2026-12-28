//! What each part of the building is like to be in: its light, and what its ground does to the baby. Replaces
//! `_lighting_at()` and `decay_multiplier()` of `src/interior/interior_scene.gd`.

use crate::layout::Part;
use base::{Color, palette};
use ports::GroundForTheBaby;

/// The light over everything while she is in `part`, which the root lays over the picture
/// ([`paint::PictureNow::light`]). There is no power on this night: each room has a gloom of its own and the stairs the
/// red of the emergency lamps. No part is seen from another, so one light for the whole picture is right, and it changes
/// in the black of a door. A flash behind the windows lights a hallway and the lobby.
pub fn light_over(part: Option<Part>, windows_flash: bool) -> Color {
    match part {
        Some(Part::StairwellLeft | Part::StairwellRight) => palette::ESCAPE_EMERGENCY_RED,
        Some(Part::Basement) => palette::ESCAPE_BASEMENT_GLOOM,
        Some(Part::HallwaySecond | Part::HallwayFirst | Part::Lobby) if windows_flash => {
            palette::ESCAPE_FLASH_LIGHT
        }
        Some(Part::HallwaySecond | Part::HallwayFirst) => palette::ESCAPE_HALLWAY_GLOOM,
        Some(Part::Lobby) | None => palette::ESCAPE_GLOOM,
    }
}

/// What the ground of `part` does to the baby. The basement gives nothing back, so what the steam costs her stays; the
/// lobby before it gives back the most, so she comes to the steam with an empty meter.
pub fn ground_for_the_baby(part: Option<Part>) -> GroundForTheBaby {
    match part {
        Some(Part::Lobby) => GroundForTheBaby::LOBBY,
        Some(Part::Basement) => GroundForTheBaby::BASEMENT,
        Some(
            Part::HallwaySecond | Part::HallwayFirst | Part::StairwellLeft | Part::StairwellRight,
        )
        | None => GroundForTheBaby::ORDINARY,
    }
}

#[cfg(test)]
mod tests;
