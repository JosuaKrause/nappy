//! What every body asks of the others on the street: `ports::Traffic`. It holds the parts of it in separate fields and
//! hands each question to the one that knows.

use super::entry_hold::CarEntryHold;
use super::gap::GapInTheTraffic;
use super::index::TrafficIndex;
use super::on_the_street::{CarOnTheStreet, TheStreets};
use super::people::PeopleOnTheRoad;
use base::{Cell, StreetLattice, Vec2};
use facts::{RoadShare, TrafficSignals};
use ports::{
    CarId, CrowdId, HeldGround, LaneBodyNow, LaneKey, RoadBefore, Traffic, WalkOver, WalkerId,
};

#[derive(Clone, Debug)]
pub struct Road {
    streets: TheStreets,
    /// Every car as it is now, in the crowd's order.
    cars: Vec<CarOnTheStreet>,
    index: TrafficIndex,
    people: PeopleOnTheRoad,
    gap: GapInTheTraffic,
    entries: CarEntryHold,
}

impl Road {
    /// The road of a city, with nobody on it yet.
    pub fn new(lattice: &StreetLattice) -> Self {
        Self {
            streets: TheStreets::new(lattice),
            cars: Vec::new(),
            index: TrafficIndex::default(),
            people: PeopleOnTheRoad::default(),
            gap: GapInTheTraffic::default(),
            entries: CarEntryHold::default(),
        }
    }
    /// A car has been taken off the street: whoever looks for a gap next looks at the cars that are left. One that comes
    /// onto it is seen only with the next gathering.
    pub fn a_car_is_gone(&mut self) {
        self.gap.empty();
    }
    /// The line of `car` in [`Road::cars`]. The crowd's order is that of the numbers, whoever comes later at its end, so it
    /// is found by halves; a list in another order is looked through.
    fn line_of(&self, car: CrowdId) -> Option<usize> {
        let line = self.cars.partition_point(|kept| kept.id() < car);
        if self.cars.get(line).is_some_and(|kept| kept.id() == car) {
            return Some(line);
        }
        self.cars.iter().position(|kept| kept.id() == car)
    }

    /// Who may go on, his three steps before a car being over, since this was asked last.
    pub fn let_go(&mut self) -> Vec<WalkerId> {
        self.people.let_go()
    }
}

impl Traffic for Road {
    fn rebuild(&mut self, cars: &[LaneBodyNow]) {
        let mut both = self.cars.iter().zip(cars);
        let only_adds =
            self.cars.len() <= cars.len() && both.all(|(kept, car)| kept.id() == car.id);
        if !only_adds {
            // What was gathered names the cars by their lines in this list.
            self.gap.empty();
            self.cars.clear();
        }
        let streets = &self.streets;
        for (kept, car) in self.cars.iter_mut().zip(cars) {
            kept.is_now(car, streets);
        }
        let added = cars.iter().skip(self.cars.len());
        self.cars
            .extend(added.map(|car| CarOnTheStreet::new(car, streets)));
        self.index
            .rebuild(cars.iter().map(|car| (car.lane, car.along)));
    }
    fn sees(&mut self, body: &LaneBodyNow) {
        match body.id {
            CrowdId::Walker(who) => self.people.sees(who, body),
            CrowdId::Car(_) => {
                if let Some(line) = self.line_of(body.id) {
                    self.cars[line].is_now(body, &self.streets);
                }
            }
        }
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
    fn has_a_gap(&mut self, over: &WalkOver, lights: &TrafficSignals, road: &RoadShare) -> bool {
        self.gap
            .is_there(over, &self.cars, &self.streets, lights, road)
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
        match self.line_of(CrowdId::Car(car)) {
            Some(line) => self.people.before(&self.cars[line], &self.streets),
            None => RoadBefore::EMPTY,
        }
    }
    fn stands_before_a_car(&self, who: WalkerId) -> bool {
        self.people.stands_before_a_car(who)
    }
    fn told_to_stand(&mut self) -> Vec<WalkerId> {
        self.people.told_to_stand()
    }
    fn hold_entries(&mut self, on: Option<HeldGround>) {
        // A hold on the whole city stays one until the cars are let in, whatever patch is named meanwhile.
        if !self.entries.holds_every_entry() {
            self.entries = on.map_or(CarEntryHold::Everywhere, CarEntryHold::On);
        }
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

#[cfg(test)]
mod tests;
