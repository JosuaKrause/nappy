//! What the resistance's tasks ask with that lives longer than a day's events: the walks swept over the city for the red
//! arrow and for day 10's neighbor, and who says that a place can be reached.

use base::{Cell, CellRect, TileType};
use dawn_phases::WayConfirmation;
use facts::CityNow;
use finding_the_way::SweptWalk;
use ports::KeptWalk;
use the_cordon::KeptWalkField;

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

/// One of the neighbor's two walks home. **What he keeps off is taken once, from the streets of the first day it is asked on**,
/// as the old game took it.
#[derive(Clone, Debug, Default)]
pub(crate) struct WalksHome {
    /// Every carriageway is shut for it, whatever else is.
    keeps_off_roads: bool,
    /// `None` until it is asked.
    walk: Option<KeptWalkField>,
}

impl WalksHome {
    fn on(&mut self, city: CityNow<'_>) -> &mut KeptWalkField {
        let roads = city.tiles_of_type(TileType::Road).iter();
        let roads = roads.filter(|_| self.keeps_off_roads);
        self.walk
            .get_or_insert_with(|| KeptWalkField::new(roads.copied().collect()))
    }
}

impl KeptWalk for WalksHome {
    fn forget(&mut self) {
        if let Some(walk) = &mut self.walk {
            walk.forget();
        }
    }

    fn lay(&mut self, city: CityNow<'_>, door: Cell, shut: &[Cell]) -> &[i32] {
        KeptWalk::lay(self.on(city), city, door, shut)
    }

    fn outside(&mut self, city: CityNow<'_>, ground: CellRect, shut: &[Cell]) -> &[i32] {
        KeptWalk::outside(self.on(city), city, ground, shut)
    }
}

#[cfg(test)]
mod tests;
