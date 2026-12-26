//! Where every car is in its lane, and whose junction box is whose. Replaces `src/crowd/traffic_index.gd`.
//!
//! The lanes are lists sorted by how far along each car is, rebuilt once a step out of what the last one left, so that a
//! look is a binary search and nothing is allotted anew.

use base::{Cell, OrderedMap};
use ports::LaneKey;

#[derive(Clone, Debug, Default)]
pub struct TrafficIndex {
    /// Each lane's places, the least first.
    lanes: OrderedMap<LaneKey, Vec<f64>>,
    /// The boxes held, each with the arms it is held for (`facts::RoadShare::HELD_UP`, `HELD_ACROSS`).
    boxes: OrderedMap<Cell, i64>,
}

impl TrafficIndex {
    pub fn rebuild(&mut self, places: impl Iterator<Item = (LaneKey, f64)>) {
        todo!()
    }
    pub fn has_room_at(&self, lane: LaneKey, along: f64, clear: f64) -> bool {
        todo!()
    }
    /// The next place ahead of `along`, `None` for a clear lane.
    pub fn next_ahead(&self, lane: LaneKey, along: f64) -> Option<f64> {
        todo!()
    }
    pub fn rearmost(&self, lane: LaneKey) -> Option<f64> {
        todo!()
    }
    pub fn claim(&mut self, lane: LaneKey, along: f64) {
        todo!()
    }
    pub fn give_back(&mut self, lane: LaneKey, along: f64) {
        todo!()
    }
    pub fn rebuild_boxes(&mut self, held: &[(Cell, u8)]) {
        todo!()
    }
    pub fn hold_box(&mut self, junction: Cell, arms: u8) {
        todo!()
    }
    pub fn is_held_across(&self, junction: Cell, arms: u8) -> bool {
        todo!()
    }
}
