//! **How cooling machines are dealt to the houses' fronts**: how many columns of windows have them, on how many
//! of a column's floors, whether in the windows or through the wall under them, and which cage a house has
//! round those of its ground floor. `CityKit` has the pictures and says where each may stand.
//!
//! **One column has one kind of machine and one house one kind of cage.** Homes over each other are cooled
//! alike, and one smith made a house's bars. Only what can be reached from the street is caged: the windows of
//! the ground floor and, of the machines through the wall, the ones right over it.
//!
//! **Data, with no roll of its own**: a house deals its machines from here with its own rolls, since the deal
//! reads what else stands in a bay.
//!
//! Replaces `src/city/cooling_machines.gd`.

use crate::city_kit;

/// How a column is cooled: by machines in its windows, or by ones through the wall under them.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Kind {
    InTheWindow,
    ThroughTheWall,
}

/// The share of a house's columns of windows that have machines, and of such a column's floors that have one.
pub const COLUMNS: f64 = 0.25;

pub const FLOORS: f64 = 0.75;

/// The shares of the houses by cage, and of the cooled columns by kind; each table adds up to 1. The box of
/// bars and the mesh are the two the player likes most (inbox #2631 in grassy-walrus).
const CAGES: &[(city_kit::Cage, f64)] = &[
    (city_kit::Cage::Box, 0.43),
    (city_kit::Cage::Mesh, 0.43),
    (city_kit::Cage::Belly, 0.14),
];

const KINDS: &[(Kind, f64)] = &[(Kind::InTheWindow, 0.85), (Kind::ThroughTheWall, 0.15)];

/// The cage of every caged window of a house, by the house's one `roll` for it, from 0 to 1.
pub fn cage(roll: f64) -> city_kit::Cage {
    let mut roll = roll;
    for &(which, share) in CAGES {
        roll -= share;
        if roll < 0.0 {
            return which;
        }
    }
    city_kit::Cage::Box
}

/// The kind of a cooled column's machines, by the column's one `roll` for it, from 0 to 1.
pub fn kind(roll: f64) -> Kind {
    let in_the_window = KINDS[0].1;
    if roll < in_the_window {
        Kind::InTheWindow
    } else {
        Kind::ThroughTheWall
    }
}

#[cfg(test)]
mod tests;
