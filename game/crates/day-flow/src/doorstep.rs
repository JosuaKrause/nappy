//! The ground before her door, kept from the crowd while she comes out and until she has walked off it: everybody goes
//! round by the lane beside it. Given back as play begins, they would step back into the lane she stands in and walk
//! into her before she has taken a step. Replaces `src/day/doorstep_hold.gd`.

use base::{Cell, Vec2};
use facts::{BodyOwner, CityMap, Today};

#[derive(Clone, Debug, PartialEq)]
pub struct DoorstepHold {
    tiles: Vec<Cell>,
    is_held: bool,
}

impl DoorstepHold {
    /// Keeps the doorstep's tiles from now on.
    pub fn over(map: &CityMap, today: &mut Today) -> Self {
        let tiles = map.doorstep_tiles();
        today.obstruct_tiles(BodyOwner::Doorstep, &tiles, false);
        Self {
            tiles,
            is_held: true,
        }
    }

    pub fn is_held(&self) -> bool {
        self.is_held
    }

    /// Where she stands: the first time that finds her off the ground gives it back, for good.
    pub fn watch_her(&mut self, map: &CityMap, today: &mut Today, at: Vec2) {
        if self.is_held && !self.tiles.contains(&map.grid().tile_at(at)) {
            self.give_back(today);
        }
    }

    /// Gives the ground back now, wherever she is; nothing the second time.
    pub fn give_back(&mut self, today: &mut Today) {
        if self.is_held {
            self.is_held = false;
            today.release_obstruction(BodyOwner::Doorstep);
        }
    }
}

#[cfg(test)]
mod tests;
