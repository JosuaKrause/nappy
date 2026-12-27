//! What is left of a unit for its draw to speak for, counted and not yet tied to a place.
//!
//! Replaces `src/events/model/unit_room.gd`.

use facts::{Location, LocationKind};
use rows::event_def::StreetShare;
use rows::placement_ground::Kind;

/// A street counts its sections that are whole (the section and both its sidewalks open) and the open halves of the
/// others; every other unit is all halves. A section fits only while no section is half filled and one is whole, so a
/// half-open section admits small marbles until it is full.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(crate) struct Room {
    whole: i64,
    halves: i64,
}

impl Room {
    /// The room of a unit of `kind` over `locations`, as they stand.
    pub(crate) fn of(kind: Kind, locations: &[&Location]) -> Self {
        if kind != Kind::Street {
            let halves = locations.iter().filter(|place| place.is_open()).count();
            return Self {
                whole: 0,
                halves: halves as i64,
            };
        }
        let mut room = Self::default();
        let sections = locations
            .iter()
            .filter(|place| place.kind() == LocationKind::Section);
        for section in sections {
            let sidewalks: Vec<_> = locations
                .iter()
                .filter(|place| {
                    place.kind() == LocationKind::Sidewalk && section.shares_a_section_with(place)
                })
                .collect();
            let open = sidewalks.iter().filter(|place| place.is_open()).count();
            if section.is_open() && !sidewalks.is_empty() && open == sidewalks.len() {
                room.whole += 1;
            } else {
                room.halves += open as i64;
            }
        }
        room
    }

    pub(crate) fn is_open(self) -> bool {
        self.halves > 0 || self.whole > 0
    }

    pub(crate) fn fits(self, share: StreetShare) -> bool {
        match share {
            StreetShare::ASection => self.halves == 0 && self.whole > 0,
            StreetShare::ALocation => self.is_open(),
        }
    }

    /// Takes `share` out of what is left; the empty marble takes a location. Anything smaller than a section takes a
    /// half where one is left, else halves a whole section.
    pub(crate) fn take(&mut self, share: StreetShare) {
        match share {
            StreetShare::ASection => self.whole -= 1,
            StreetShare::ALocation if self.halves > 0 => self.halves -= 1,
            StreetShare::ALocation => {
                self.whole -= 1;
                self.halves += 1;
            }
        }
    }
}

#[cfg(test)]
mod tests;
