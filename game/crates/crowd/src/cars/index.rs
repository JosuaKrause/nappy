//! Where every car is in its lane, and whose junction box is whose. Replaces `src/crowd/traffic_index.gd`.
//!
//! The lanes are lists sorted by how far along each car is, rebuilt once a step out of what the last one left, so that a
//! look is a binary search and nothing is allotted anew.

use base::{Cell, OrderedMap};
use ports::LaneKey;

/// Both arms of a junction, as [`TrafficIndex::hold_box`] counts them.
const BOTH_ARMS: u8 = 3;

#[derive(Clone, Debug, Default)]
pub struct TrafficIndex {
    /// Each lane's places, the least first. A lane nobody is in any more keeps its empty list.
    lanes: OrderedMap<LaneKey, Vec<f64>>,
    /// The boxes held, each with the arms it is held for (`facts::RoadShare::HELD_UP`, `HELD_ACROSS`).
    boxes: OrderedMap<Cell, u8>,
}

impl TrafficIndex {
    pub fn rebuild(&mut self, places: impl Iterator<Item = (LaneKey, f64)>) {
        for (_, lane) in self.lanes.iter_mut() {
            lane.clear();
        }
        for (key, along) in places {
            self.lanes.get_or_insert_with(key, Vec::new).push(along);
        }
        for (_, lane) in self.lanes.iter_mut() {
            lane.sort_unstable_by(f64::total_cmp);
        }
    }
    fn places(&self, lane: LaneKey) -> &[f64] {
        self.lanes.get(&lane).map_or(&[], Vec::as_slice)
    }
    /// The nearest place to `along` is one of the two it lies between, so no other is asked.
    pub fn has_room_at(&self, lane: LaneKey, along: f64, clear: f64) -> bool {
        let places = self.places(lane);
        let after = places.partition_point(|place| *place < along);
        let is_near = |place: &f64| (place - along).abs() < clear;
        let before = after.checked_sub(1).and_then(|line| places.get(line));
        !before.is_some_and(is_near) && !places.get(after).is_some_and(is_near)
    }
    /// The next place ahead of `along`, `None` for a clear lane.
    pub fn next_ahead(&self, lane: LaneKey, along: f64) -> Option<f64> {
        let places = self.places(lane);
        let after = places.partition_point(|place| *place <= along);
        places.get(after).copied()
    }
    pub fn rearmost(&self, lane: LaneKey) -> Option<f64> {
        self.places(lane).first().copied()
    }
    pub fn claim(&mut self, lane: LaneKey, along: f64) {
        let places = self.lanes.get_or_insert_with(lane, Vec::new);
        let line = places.partition_point(|place| *place <= along);
        places.insert(line, along);
    }
    /// The nearest place is free again, whoever took it.
    pub fn give_back(&mut self, lane: LaneKey, along: f64) {
        let Some(places) = self.lanes.get_mut(&lane) else {
            return;
        };
        let mut nearest = None;
        let mut closest = f64::INFINITY;
        for (line, place) in places.iter().enumerate() {
            let far = (place - along).abs();
            if far < closest {
                closest = far;
                nearest = Some(line);
            }
        }
        if let Some(line) = nearest {
            places.remove(line);
        }
    }
    pub fn rebuild_boxes(&mut self, held: &[(Cell, u8)]) {
        self.boxes.clear();
        for (junction, arms) in held {
            self.hold_box(*junction, *arms);
        }
    }
    pub fn hold_box(&mut self, junction: Cell, arms: u8) {
        *self.boxes.get_or_insert_with(junction, || 0) |= arms;
    }
    pub fn is_held_across(&self, junction: Cell, arms: u8) -> bool {
        let held = self.boxes.get(&junction).copied().unwrap_or(0);
        held & (BOTH_ARMS - arms) != 0
    }
}

#[cfg(test)]
mod tests;
