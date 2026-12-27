//! What of a row's footprint only the map answers. The rest is `rows::event_boxes`, and a row's solid pieces where it
//! stands are [`facts::BodyStance::pieces_at`], round the origin.
//!
//! Replaces `EventFootprints.hut_doorway()`.

use base::{Cell, Vec2};
use facts::WorldMap;

/// The way a checkpoint hut standing at `at` has its doorway: facing the carriageway, read off the sidewalk it stands on
/// and not stored, since the placement never turns. South off a sidewalk or with no map, as open ground has it.
pub fn hut_doorway(world: Option<&dyn WorldMap>, at: Vec2) -> Cell {
    let inward = world.map_or(Cell::ZERO, |world| {
        world.sidewalk_inward(world.world_to_tile(at))
    });
    if inward == Cell::ZERO {
        Cell::new(0, 1)
    } else {
        Cell::new(-inward.x, -inward.y)
    }
}

#[cfg(test)]
mod tests;
