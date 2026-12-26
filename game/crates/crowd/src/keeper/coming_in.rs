//! Which streets a shot's field comes to, and how many walkers each is owed. Replaces `src/crowd/streets_coming_in.gd`.

use base::{Cell, OrderedMap, Random};
use facts::CityNow;
use ports::{CrowdField, Seat};

/// A stretch of a street the field has just come over, and how many walkers belong on it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Stretch {
    pub on: Seat,
    pub walkers: u32,
}

#[derive(Clone, Debug)]
pub struct StreetsComingIn {
    walkers: u32,
    draws: Random,
    /// The first and last corridor the field had, across and up; and from where to where along them.
    corridors: [(i64, i64); 2],
    bounds: [(f64, f64); 2],
    weights: OrderedMap<Cell, f64>,
    /// How many tiles of a corridor a walker may stand on, up to each.
    open: OrderedMap<Cell, Vec<u32>>,
}

impl StreetsComingIn {
    pub fn new(city: CityNow<'_>, field: &dyn CrowdField, walkers: u32, draws: Random) -> Self {
        todo!()
    }
    /// What the field has come over since this was asked last.
    pub fn owed(&mut self, city: CityNow<'_>, field: &dyn CrowdField) -> Vec<Stretch> {
        todo!()
    }
    pub fn roll_a_seed(&mut self) -> i64 {
        self.draws.randi()
    }
}
