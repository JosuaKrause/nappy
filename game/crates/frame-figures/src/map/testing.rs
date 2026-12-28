//! What the map's rules draw it from: a small city drawn by hand, and a fake day's plans.
//!
//! The city is a street up the screen at the left (a sidewalk at columns 0 and 1, the road at 2 and 3, a sidewalk at 4
//! and 5), a crossing at row 3, her door at (8,2) and (9,2), a sidewalk at rows 4 and 5 and a park at columns 10 to 13.

use super::MapNow;
use base::{Cell, CellRect, CitySizes, OrderedMap, StreetLattice, Vec2};
use facts::{CityDraft, CityMap, CityNow, RoadClosure, Today, WorldMap};
use ports::{FakePlans, HerNow};
use rows::EventCatalogue;
use std::cell::Cell as Count;
use std::rc::Rc;

pub(super) const ROWS: [&str; 10] = [
    "..==..########",
    "..==..####,,,,",
    "..==..##HH,,,,",
    "..xx........,,",
    "..==..........",
    "..==..........",
    "..==..########",
    "..==..########",
    "..==..########",
    "..==..########",
];

/// The sizes the game is made with.
pub(super) fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::read(&OrderedMap::new()), None)
}

pub(super) fn drawn_city() -> CityDraft {
    CityDraft::drawn(&lattice(), &ROWS).expect("a drawn city")
}

pub(super) fn rows() -> EventCatalogue {
    let chargers = EventCatalogue::shipped_charger_timing();
    EventCatalogue::new(&chargers, &Rc::new(lattice()))
}

/// All a map is drawn from, each part open to the test.
#[derive(Clone)]
pub(super) struct Rig {
    pub map: CityMap,
    pub today: Today,
    pub closures: Vec<RoadClosure>,
    pub cells: Vec<Cell>,
    pub plans: FakePlans,
    pub her: HerNow,
    /// How often the cells of the routes were asked: once for each time the kept map was made.
    pub asked: Count<u32>,
}

impl Rig {
    pub(super) fn new() -> Self {
        Self::on(drawn_city().finish())
    }

    pub(super) fn on(map: CityMap) -> Self {
        let today = Today::new(&map);
        let her = HerNow::standing(Vec2::ZERO, Vec2::DOWN);
        let mut rig = Self {
            map,
            today,
            closures: Vec::new(),
            cells: Vec::new(),
            plans: FakePlans::default(),
            her,
            asked: Count::new(0),
        };
        rig.her.place = rig.middle(8, 3);
        rig
    }

    /// The middle of a tile, in px.
    pub(super) fn middle(&self, x: i32, y: i32) -> Vec2 {
        let grid = lattice();
        grid.grid().rect_of(CellRect::new(x, y, 1, 1)).center()
    }

    /// Hands `test` what the map is drawn from.
    pub(super) fn lent<R>(&self, test: impl FnOnce(MapNow<'_>) -> R) -> R {
        let route_cells = || {
            self.asked.set(self.asked.get() + 1);
            self.cells.clone()
        };
        let city = CityNow {
            map: &self.map,
            today: &self.today,
        };
        assert_eq!(city.size_in_tiles(), self.map.size_in_tiles());
        test(MapNow {
            city,
            closures: &self.closures,
            route_cells: &route_cells,
            plans: &self.plans,
            her: &self.her,
        })
    }
}
