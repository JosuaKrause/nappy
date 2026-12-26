//! Where the city's edge has its pieces, worked out once for a city.
//!
//! **Nothing here is walkable and nothing here is solid**: the ways out are the last stretch of the main road, which she
//! can already walk and be killed on, and the rail and the lanterns stand on the sea wall's coping, outside the map.
//! Replaces what `src/city/city.gd` places in `_fit_out_the_bulkhead()` and `_spawn_spine_exits()`.

use base::{StreetLattice, Vec2, floats, tuning};
use facts::CityMap;

/// How far from the middle of the road the stone the bridge comes ashore on reaches, where the quay's rail ends.
const BRIDGE_ENDS_HALF: f64 = 119.0;

/// How far south of the map's edge the rail's posts stand, in px: the coping's seaward edge.
const RAIL_FOOT_BELOW_EDGE: f64 = 4.5;

/// How far south of the map's edge a lantern stands: half a px in front of the rail's posts, so it sorts in front of
/// the rail it stands in.
const LANTERN_BELOW_EDGE: f64 = RAIL_FOOT_BELOW_EDGE + 0.5;

/// One run of the guard rail along the sea wall.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RailRun {
    /// The run's west end on the posts' foot line.
    pub foot: Vec2,
    /// How far it reaches east, in px.
    pub length: f64,
}

/// The pieces of the city's edge that stand somewhere. Each lantern's foot is in the y-sorted entities, so it sorts
/// with whoever stands on the promenade.
#[derive(Clone, Debug, PartialEq)]
pub struct Edge {
    tunnel: Vec2,
    bridge: Vec2,
    rails: [RailRun; 2],
    lanterns: Vec<Vec2>,
}

impl Edge {
    /// The edge of this city.
    pub fn of(map: &CityMap) -> Self {
        let world = map.grid().start_of(map.size_in_tiles());
        Self::new(map.lattice(), map.main_road_corridor(), world)
    }

    /// The edge of a city with these streets, whose main road is the street running up of the number `main_road` and
    /// whose ground ends at `world`.
    ///
    /// The rail runs as far as anything can be seen from her: past each end of the map by `OUT_OF_SIGHT`, in two
    /// runs, one each side of the stone the bridge comes ashore on. A lantern stands opposite the axis of every street
    /// and the middle of every block, half a lattice period apart, but on the main road's own, which is the bridge.
    pub fn new(lattice: &StreetLattice, main_road: i64, world: Vec2) -> Self {
        let up = lattice.up();
        let spine = up.middle_px(main_road);
        let edge = world.y();
        let reach = tuning::OUT_OF_SIGHT.ceil();
        // A run's two ends are held as a place of 32 bits, and its length is read off them.
        let runs = [
            Vec2::new(-reach, spine - BRIDGE_ENDS_HALF),
            Vec2::new(spine + BRIDGE_ENDS_HALF, world.x() + reach),
        ];
        let rails = runs.map(|run| RailRun {
            foot: Vec2::new(run.x(), edge + RAIL_FOOT_BELOW_EDGE),
            length: run.y() - run.x(),
        });
        let spacing = up.period_px() * 0.5;
        let axis = up.middle_px(0);
        let first = floats::ceili((-reach - axis) / spacing);
        let last = floats::floori((world.x() + reach - axis) / spacing);
        let lanterns = (first..=last)
            .map(|step| axis + step as f64 * spacing)
            .filter(|x| !floats::is_equal_approx(*x, spine))
            .map(|x| Vec2::new(x, edge + LANTERN_BELOW_EDGE))
            .collect();
        Self {
            tunnel: Vec2::new(spine, 0.0),
            bridge: Vec2::new(spine, edge),
            rails,
            lanterns,
        }
    }

    /// Where the tunnel's mouth stands: the middle of the main road at the map's north edge.
    pub fn tunnel(&self) -> Vec2 {
        self.tunnel
    }

    /// Where the bridge leaves: the middle of the main road at the map's south edge.
    pub fn bridge(&self) -> Vec2 {
        self.bridge
    }

    /// The rail's two runs, the western first.
    pub fn rails(&self) -> &[RailRun] {
        &self.rails
    }

    /// Where each lantern of the quay stands, from west to east.
    pub fn lanterns(&self) -> &[Vec2] {
        &self.lanterns
    }
}

#[cfg(test)]
mod tests;
