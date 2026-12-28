//! What the resistance's tasks ask with that lives longer than a day's events: the walks swept over the city for the red
//! arrow and for day 10's neighbor, and who says that a place can be reached.

use base::{Cell, CellRect, TileType};
use dawn_phases::WayConfirmation;
use facts::CityNow;
use finding_the_way::SweptWalk;
use ports::KeptWalk;

/// One for a city, kept from day to day as the old director kept its own.
#[derive(Clone, Debug, Default)]
pub(crate) struct TasksAsk {
    pub confirms: WayConfirmation,
    /// Every tile's walk home, along sidewalks and crossings alone and over the roads too.
    pub neighbors_walks: [WalksHome; 2],
    /// Two sweeps from every place of the task and two from the one it points at.
    pub sweeps: [[SweptWalk; 2]; 2],
}

impl TasksAsk {
    pub fn new() -> Self {
        Self {
            neighbors_walks: [
                WalksHome {
                    keeps_off_roads: true,
                    ..WalksHome::default()
                },
                WalksHome::default(),
            ],
            ..Self::default()
        }
    }
}

/// The walk to a door from every tile, swept anew only where another door, another day's ground or other shut tiles are asked
/// about: it is asked in one step after another while its answer stays the same.
#[derive(Clone, Debug, Default)]
pub(crate) struct WalksHome {
    /// Every carriageway is shut for it, whatever else is.
    keeps_off_roads: bool,
    /// What the held field was swept from: the door, the ground's version and what was shut.
    swept_for: Option<(Cell, i64, Vec<Cell>)>,
    field: Vec<i32>,
}

impl KeptWalk for WalksHome {
    fn forget(&mut self) {
        self.swept_for = None;
    }

    fn lay(&mut self, city: CityNow<'_>, door: Cell, shut: &[Cell]) -> &[i32] {
        let version = city.today.record_version();
        let is_held = self
            .swept_for
            .as_ref()
            .is_some_and(|(of, at, over)| *of == door && *at == version && over == shut);
        if !is_held {
            let roads = city.tiles_of_type(TileType::Road);
            let roads = roads.iter().filter(|_| self.keeps_off_roads);
            let blocked = shut.iter().chain(roads).copied().collect();
            self.field = city.walk_field(door, &blocked);
            self.swept_for = Some((door, version, shut.to_vec()));
        }
        &self.field
    }

    fn outside(&mut self, city: CityNow<'_>, ground: CellRect, shut: &[Cell]) -> &[i32] {
        let mut shut = shut.to_vec();
        shut.extend(city.map.rect_tiles(ground));
        self.lay(city, city.map.home_tile_rect().position, &shut)
    }
}

#[cfg(test)]
mod tests;
