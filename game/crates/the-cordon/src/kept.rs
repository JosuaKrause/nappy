//! The walk home swept once and only made over as more ground shuts. **What it hands is always what a sweep over
//! `shut` and `also` lays now**, tile for tile: a field it cannot make over (another door, another day's record, ground
//! opened again) is swept afresh.
//!
//! Replaces `src/resistance/kept_walk_field.gd` and `park_cordon_ground.gd`.

use base::OrderedSet;
use base::{Cell, CellRect};
use facts::{CityNow, walk_repair};
use ports::KeptWalk;

#[derive(Clone, Debug, Default)]
pub struct KeptWalkField {
    /// Ground shut for every sweep this lays, whatever else is: day 10's neighbor's carriageways.
    also: OrderedSet<Cell>,
    door: Cell,
    /// [`facts::WorldMap::day_record_version`] the held field was laid under.
    version: Option<i64>,
    shut: OrderedSet<Cell>,
    field: Vec<i32>,
}

impl KeptWalkField {
    pub fn new(also: OrderedSet<Cell>) -> Self {
        Self {
            also,
            ..Self::default()
        }
    }

    /// Gives the held field up, so that the next ask sweeps afresh.
    pub fn forget(&mut self) {
        self.field = Vec::new();
        self.shut = OrderedSet::default();
        self.version = None;
    }

    /// The sweep from `door` over `shut` and the ground this was made with.
    pub fn lay(&mut self, city: CityNow<'_>, door: Cell, shut: &OrderedSet<Cell>) -> &[i32] {
        let version = city.today.record_version();
        if !self.field.is_empty() && door == self.door && self.version == Some(version) {
            let size = city.map.size_in_tiles();
            let mut more = Vec::new();
            let mut held = 0;
            for &tile in shut.iter() {
                if self.shut.has(&tile) {
                    held += 1;
                } else if tile.x >= 0
                    && tile.y >= 0
                    && tile.x < size.x
                    && tile.y < size.y
                    && !self.also.has(&tile)
                {
                    more.push((tile.y * size.x + tile.x) as usize);
                }
            }
            // A tile of the held ground shut no longer is a way opened: the field is swept afresh.
            if held == self.shut.len() {
                if more.is_empty() {
                    return &self.field;
                }
                if let Some(made_over) = walk_repair::shut_more(&self.field, size.x as usize, &more)
                {
                    for &tile in shut.iter() {
                        self.shut.insert(tile);
                    }
                    self.field = made_over;
                    return &self.field;
                }
            }
        }
        let mut blocked = shut.clone();
        for &tile in self.also.iter() {
            blocked.insert(tile);
        }
        self.door = door;
        self.version = Some(version);
        self.shut = shut.clone();
        self.field = city.walk_field(door, &blocked);
        &self.field
    }

    /// The sweep from home with `blocked` and every tile of `ground` shut: what day 12's last gap is chosen from.
    pub fn outside(
        &mut self,
        city: CityNow<'_>,
        ground: CellRect,
        blocked: &OrderedSet<Cell>,
    ) -> &[i32] {
        let mut shut = blocked.clone();
        for tile in city.map.rect_tiles(ground) {
            shut.insert(tile);
        }
        let door = city.map.home_tile_rect().position;
        self.lay(city, door, &shut)
    }
}

impl KeptWalk for KeptWalkField {
    fn forget(&mut self) {
        Self::forget(self);
    }

    fn lay(&mut self, city: CityNow<'_>, door: Cell, shut: &[Cell]) -> &[i32] {
        Self::lay(self, city, door, &shut.iter().copied().collect())
    }

    fn outside(&mut self, city: CityNow<'_>, ground: CellRect, shut: &[Cell]) -> &[i32] {
        Self::outside(self, city, ground, &shut.iter().copied().collect())
    }
}

#[cfg(test)]
mod tests;
