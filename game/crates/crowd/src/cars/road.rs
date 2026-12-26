//! What every body asks of the others on the street: `ports::Traffic`. It holds the parts of it in separate fields and
//! hands each question to the one that knows.

use super::entry_hold::CarEntryHold;
use super::gap::GapInTheTraffic;
use super::index::TrafficIndex;
use super::people::PeopleOnTheRoad;
use base::{Cell, Rect, Vec2};
use facts::{RoadShare, TrafficSignals};
use ports::{CarId, CrowdId, LaneBodyNow, LaneKey, RoadBefore, Traffic, WalkOver, WalkerId};

#[derive(Clone, Debug, Default)]
pub struct Road {
    /// Every car as it is now, in the crowd's order.
    cars: Vec<LaneBodyNow>,
    index: TrafficIndex,
    people: PeopleOnTheRoad,
    gap: GapInTheTraffic,
    entries: CarEntryHold,
}

impl Road {
    /// The line of `car` in [`Road::cars`].
    fn line_of(&self, car: CarId) -> Option<usize> {
        self.cars
            .iter()
            .position(|kept| kept.id == CrowdId::Car(car))
    }
}

impl Traffic for Road {
    fn rebuild(&mut self, cars: &[LaneBodyNow]) {
        todo!()
    }
    fn sees(&mut self, body: &LaneBodyNow) {
        todo!()
    }
    fn a_step_goes_by(&mut self) {
        self.people.a_step_goes_by();
        self.gap.a_step_goes_by();
    }
    fn empty(&mut self) {
        self.people.empty();
        self.gap.empty();
    }
    fn room_ahead(&self, lane: LaneKey, along: f64) -> Option<f64> {
        self.index.next_ahead(lane, along).map(|next| next - along)
    }
    fn has_room_at(&self, lane: LaneKey, along: f64, clear: f64) -> bool {
        self.index.has_room_at(lane, along, clear)
    }
    fn rearmost(&self, lane: LaneKey) -> Option<f64> {
        self.index.rearmost(lane)
    }
    fn claim(&mut self, lane: LaneKey, along: f64) {
        self.index.claim(lane, along);
    }
    fn give_back(&mut self, lane: LaneKey, along: f64) {
        self.index.give_back(lane, along);
    }
    fn rebuild_boxes(&mut self, held: &[(Cell, u8)]) {
        self.index.rebuild_boxes(held);
    }
    fn hold_box(&mut self, junction: Cell, arms: u8) {
        self.index.hold_box(junction, arms);
    }
    fn is_held_across(&self, junction: Cell, arms: u8) -> bool {
        self.index.is_held_across(junction, arms)
    }
    fn has_a_gap(&self, over: &WalkOver, lights: &TrafficSignals, road: &RoadShare) -> bool {
        self.gap.is_there(over, &self.cars, lights, road)
    }
    fn sets_out(&mut self, over: &WalkOver) {
        self.people.sets_out(over);
    }
    fn leaves(&mut self, who: WalkerId) {
        self.people.leaves(who);
    }
    fn walked_over(&self) -> Vec<(Cell, bool)> {
        self.people.where_they_are()
    }
    fn road_before(&mut self, car: CarId) -> RoadBefore {
        match self.line_of(car) {
            Some(line) => self.people.before(&self.cars[line]),
            None => RoadBefore::EMPTY,
        }
    }
    fn stands_before_a_car(&self, who: WalkerId) -> bool {
        self.people.stands_before_a_car(who)
    }
    fn told_to_stand(&mut self) -> Vec<WalkerId> {
        self.people.told_to_stand()
    }
    fn hold_entries(&mut self, on: Option<Vec<Rect>>) {
        self.entries = on.map_or(CarEntryHold::Everywhere, CarEntryHold::On);
    }
    fn let_entries_in(&mut self) {
        self.entries = CarEntryHold::Free;
    }
    fn holds_every_entry(&self) -> bool {
        self.entries.holds_every_entry()
    }
    fn holds_the_entry_at(&self, at: Vec2) -> bool {
        self.entries.holds_the_entry_at(at)
    }
}
