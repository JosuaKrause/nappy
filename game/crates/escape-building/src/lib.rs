//! The last night's escape: the building she leaves by, and the way through the city after it.
//!
//! **What is apart from what**, each a mechanism of its own:
//!
//! - `layout`: the floor plan, a plain value that is the same every time. Six parts far apart on one grid, joined by doors.
//! - `flights`: the straight edges of a flight of stairs, worked out from the floor plan.
//! - [`Building`]: the ground it gives. It answers as a [`facts::WorldMap`] and a [`ports::HoldsGround`] like the city, so
//!   that she, the camera and the events ask one contract and nobody has an `if` for "inside"; its walls are
//!   [`ports::SolidThings`] like a house's.
//! - `walks`: the ways through it, tile by tile: the way out, the run down the stairs, the basement's corridor.
//! - `inside`: who and what is in it, as plans of the catalogue's rows like any other day's.
//! - [`Doors`]: what a door under her does, once a picture, with the black between two parts.
//! - [`Night`]: when the windows flash.
//! - `light`: the light over each part, and what its ground does to the baby.
//! - [`Rooms`]: what is drawn.
//! - [`city_walk`](EscapeRoute): the two ways from the building's side door to the city's exits. It knows nothing of the
//!   building.
//!
//! **What is kept between steps** is little: the bodies on the ground ([`Building`]), the door's fade and latch
//! ([`Doors`]), the night's clock ([`Night`]) and how long the rooms have moved ([`Rooms`]). None of it is saved: a load
//! begins the building again from her own door.

mod building;
mod city_walk;
mod doors;
mod flights;
mod inside;
mod layout;
mod light;
mod night;
mod rooms;
mod walks;

#[cfg(test)]
mod old_game;

pub use building::Building;
pub use city_walk::{Chain, EscapeRoute};
pub use doors::Doors;
pub use layout::{Door, Part};
pub use light::{ground_for_the_baby, light_over};
pub use night::Night;
pub use rooms::Rooms;
