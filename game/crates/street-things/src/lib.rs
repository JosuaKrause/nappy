//! What stands on a street and in a park, drawn: props, lamps, lights, closure markers, trees.
//!
//! **What it holds, and when it is made.** [`StreetThings`] is a list of what stands, made from the map and the day's
//! results: what is fixed for the run at [`StreetThings::new`], the props of a day at [`StreetThings::dress`], what shuts
//! its streets at [`StreetThings::close_streets`], and the litter and sacks at [`StreetThings::lay`]. A picture is looked up
//! once, when a thing is made. Each picture drawn asks only what can change in a step: the lamps of the signals, the
//! strength of the street lamps, the scenery's clock, and the view.
//!
//! **What is not here.** Houses, her door and yards' front pictures are `houses`'; the tunnel, the bridge, the quay and
//! the fountain's water are `water-and-edge`'s; the ground is `atlas-and-ground`'s; heaps stop her by `city-dressing`'s
//! solids; who sits on a bench or swings is `park-people`'s. Replaces the parts of `src/city/city.gd` that put these up,
//! with `src/city/prop.gd`, `fixture_sprite.gd`, `traffic_light.gd`, `walk_light.gd`, `crossing_light.gd`,
//! `traffic_light_drawer.gd`, `street_filling_sprite.gd`, `crane_load_sprite.gd`, `city_decals.gd`, `park_thing.gd`,
//! `park_trees.gd`, `src/routes/closure_marker.gd` and `park_fence_marker.gd`.
//!
//! **The order of a day** is the root's, as in `City.start_day()`: `dress`, then [`roads_dug_up`] and
//! `Today::close_streets`, then `close_streets`, then `refresh_street_trees`; after the day's plan `lay`, `seat` and
//! `record_the_monuments`, and `refresh_street_trees` once more when the seals are planned.

mod closures;
mod draw;
mod dress;
mod fixed;
mod litter;
mod park_trees;
mod solids;
mod thing;

pub use closures::roads_dug_up;
pub use park_trees::{Planted, planted};

use base::{Rect, Vec2};
use facts::Today;
use thing::Thing;

/// Everything that stands on the streets and in the parks of one city, and what of it is shut or solid.
#[derive(Debug, Default)]
pub struct StreetThings {
    /// Fixed for the run: street trees, lamps, lights.
    fixed: Vec<Thing>,
    /// Her yards' shadow, flat on the ground.
    ground_marks: Vec<Thing>,
    /// The beds of the street trees, and the tile of each, to hide one whose tree has fallen.
    pits: Vec<(base::Cell, Thing)>,
    /// The props of today: the parks' things and trees, monuments, posts.
    day: Vec<Thing>,
    /// What shuts today's streets.
    closures: Vec<Thing>,
    /// Today's litter, flat.
    litter: Vec<Thing>,
    /// Today's sacks and heaps.
    sacks: Vec<Thing>,
    /// The bodies of what stands today.
    solids: Vec<solids::Body>,
    /// How many of `solids` are the day's props', the rest the closures'.
    day_solids: usize,
    /// The ground under today's barriers, dug up roads and cranes, which the garbage keeps off.
    shut_off: Vec<Rect>,
    /// The fountains, statues and slides of today's parks, which whoever chases her comes round: their tiles.
    chaser_stops: Vec<Vec<base::Cell>>,
    /// The pictures asked for that the table does not have, each once.
    missing: Vec<String>,
}

impl StreetThings {
    /// The ground under today's barriers, roads dug up and cranes, which the garbage keeps off (`City._ground_shut_off`).
    pub fn ground_shut_off(&self) -> &[Rect] {
        &self.shut_off
    }

    /// The names of pictures that were asked for and are not in the table: the root logs them.
    pub fn missing_pictures(&self) -> &[String] {
        &self.missing
    }

    /// Hides the street tree and its bed in every pit today's plan emptied, and shows every other. Replaces
    /// `City.refresh_street_trees()`.
    pub fn refresh_street_trees(&mut self, today: &Today) {
        for thing in &mut self.fixed {
            if let Some(tile) = thing.pit {
                thing.is_hidden = today.is_tree_pit_emptied(tile);
            }
        }
        for (tile, thing) in &mut self.pits {
            thing.is_hidden = today.is_tree_pit_emptied(*tile);
        }
    }

    /// Whoever came to a bench or a swing this morning: the bench is not drawn, and the swings are drawn without that seat.
    /// `seats` is `ports::ParkFolk::seats_taken`'s answer; who has sat there keeps the seat after getting up. Replaces
    /// `ParkThing.seat_somebody()`.
    pub fn seat(&mut self, seats: &[Vec2]) {
        for thing in &mut self.day {
            thing.seat(seats);
        }
    }
}

#[cfg(test)]
mod tests;
