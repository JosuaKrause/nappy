//! Who is on the road, by the crosswalk they are on, and what that means to a car. Replaces
//! `src/crowd/people_on_the_road.gd`.

use base::{Cell, OrderedMap};
use ports::{LaneBodyNow, RoadBefore, WalkOver, WalkerId};

/// A walker on a road: the way he goes over it, and for how many more steps he is to stand before a car.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct OnTheRoad {
    pub over: WalkOver,
    pub stands_for: u32,
}

#[derive(Clone, Debug, Default)]
pub struct PeopleOnTheRoad {
    /// By junction and whether the road under the crosswalk runs up, in the order they set out.
    on_it: OrderedMap<(Cell, bool), Vec<OnTheRoad>>,
    /// Who was told to stand since that was asked last.
    told_to_stand: Vec<WalkerId>,
}

impl PeopleOnTheRoad {
    /// A car stops this far short of somebody; and it is asked every so many steps, for so many somebody stands before it.
    pub const STOPS_SHORT: f64 = 9.0;
    pub const ASKED_EVERY: u32 = 3;

    pub fn sets_out(&mut self, over: &WalkOver) {
        todo!()
    }
    pub fn leaves(&mut self, who: WalkerId) {
        todo!()
    }
    /// He is here now and gets on so fast.
    pub fn sees(&mut self, who: WalkerId, body: &LaneBodyNow) {
        todo!()
    }
    pub fn where_they_are(&self) -> Vec<(Cell, bool)> {
        todo!()
    }
    pub fn a_step_goes_by(&mut self) {
        todo!()
    }
    pub fn before(&mut self, car: &LaneBodyNow) -> RoadBefore {
        todo!()
    }
    pub fn stands_before_a_car(&self, who: WalkerId) -> bool {
        todo!()
    }
    pub fn told_to_stand(&mut self) -> Vec<WalkerId> {
        std::mem::take(&mut self.told_to_stand)
    }
    pub fn empty(&mut self) {
        todo!()
    }
}
