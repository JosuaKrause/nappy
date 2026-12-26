//! Where the city's edge has its pieces, worked out once for a city.

use base::{StreetLattice, Vec2};
use facts::CityMap;

/// One run of the guard rail along the sea wall.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RailRun {
    /// The run's west end on the posts' foot line.
    pub foot: Vec2,
    /// How far it reaches east, in px.
    pub length: f64,
}

/// The pieces of the city's edge that stand somewhere.
#[derive(Clone, Debug, PartialEq)]
pub struct Edge {
    tunnel: Vec2,
    bridge: Vec2,
    rails: [RailRun; 2],
    lanterns: Vec<Vec2>,
}

impl Edge {
    pub fn of(map: &CityMap) -> Self {
        let _ = map;
        todo!()
    }

    pub fn new(lattice: &StreetLattice, main_road: i64, world: Vec2) -> Self {
        let _ = (lattice, main_road, world);
        todo!()
    }

    pub fn tunnel(&self) -> Vec2 {
        self.tunnel
    }

    pub fn bridge(&self) -> Vec2 {
        self.bridge
    }

    pub fn rails(&self) -> &[RailRun] {
        &self.rails
    }

    pub fn lanterns(&self) -> &[Vec2] {
        &self.lanterns
    }
}
