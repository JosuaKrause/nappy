//! Whether somebody on foot finds a gap in the cars that come. Replaces `src/crowd/gap_in_the_traffic.gd`.

use base::{Cell, OrderedMap};
use facts::{RoadShare, TrafficSignals};
use ports::{LaneBodyNow, WalkOver};

#[derive(Clone, Debug, Default)]
pub struct GapInTheTraffic {
    /// The cars near each junction, by their line in the road's list, gathered every third step.
    at: OrderedMap<Cell, Vec<u32>>,
    gathered_ago: u32,
}

impl GapInTheTraffic {
    pub const PASSES_WITHIN: f64 = 0.8;
    pub const GATHERS_EVERY: u32 = 3;
    pub const A_WALKER_WAITS: f64 = 5.0;

    pub fn a_step_goes_by(&mut self) {
        todo!()
    }
    /// Asked by a walker at the curb. `cars` is the road's own list, as every car is now.
    pub fn is_there(
        &self,
        over: &WalkOver,
        cars: &[LaneBodyNow],
        lights: &TrafficSignals,
        road: &RoadShare,
    ) -> bool {
        todo!()
    }
    pub fn gather(&mut self, cars: &[LaneBodyNow]) {
        todo!()
    }
    pub fn empty(&mut self) {
        todo!()
    }
}
