//! A map for the tests of the fields: open ground whose walls are what a test says.

use base::{Cell, Vec2, tuning};
use facts::WorldMap;

pub(crate) struct Walls {
    ground: facts::OpenGround,
    walled: Box<dyn Fn(Vec2, Vec2) -> bool>,
}

impl Walls {
    /// Walled where `walled` says the line from an emitter to a point is kept.
    pub(crate) fn new(walled: impl Fn(Vec2, Vec2) -> bool + 'static) -> Self {
        Self {
            ground: facts::OpenGround::new(base::GroundRule::shipped()),
            walled: Box::new(walled),
        }
    }
}

impl WorldMap for Walls {
    fn blocked(&self) -> &facts::BlockedLayer {
        self.ground.blocked()
    }
    fn fixtures(&self) -> &facts::CityFixtures {
        self.ground.fixtures()
    }
    fn grid(&self) -> &base::TileGrid {
        self.ground.grid()
    }
    fn ground_rule(&self) -> &base::GroundRule {
        self.ground.ground_rule()
    }
    fn size_in_tiles(&self) -> Cell {
        self.ground.size_in_tiles()
    }
    fn is_walkable(&self, tile: Cell) -> bool {
        self.ground.is_walkable(tile)
    }
    fn walk_tiles(&self) -> &[u8] {
        self.ground.walk_tiles()
    }
    fn walkable_lut(&self) -> &[u8] {
        self.ground.walkable_lut()
    }
    fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        self.ground.ground_lets(tile, layers)
    }
    fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        self.ground.is_open_to_sight(x, y)
    }
    fn wall_between(&self, from: Vec2, to: Vec2, depth: f64, thin: f64) -> bool {
        let old = (tuning::WALL_SHIELD_DEPTH, tuning::THIN_WALL_SHIELD_DEPTH);
        assert_eq!((depth, thin), old);
        (self.walled)(from, to)
    }
}
