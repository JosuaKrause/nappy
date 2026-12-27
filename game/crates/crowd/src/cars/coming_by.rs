//! The cars brought to one crosswalk while the others are held: where one is put down so that it comes there as she does,
//! and what the crowd keeps count of them by. Replaces `src/crowd/cars_coming_by.gd`, with what `src/crowd/crowd.gd` keeps
//! of it.
//!
//! **A car that re-enters at the edge of the crowd's box takes any street**, and one that takes the crosswalk's own is 5 s
//! and more away, so she would be over the crosswalk before any car came. So one is put down in the lane that comes down
//! that street toward it, out of her sight.
//!
//! It answers places and keeps the count. What stands in the lane, and who is put down, is the keeper's.

use base::crowd_numbers::{braking_distance, distance_to_box};
use base::floats::{maxf, minf};
use base::hash::hash_cell;
use base::vehicle_footprint::CROWD_CAR;
use base::{Cell, StreetLattice, Vec2, VehicleFootprint, tuning};
use facts::map::crowd_lanes::{CrowdLanes, LaneRun, lanes_of_the_cars};
use facts::{CityNow, Segment};
use ports::{CarId, LaneKey, LanePlaces};

/// The way to one crosswalk: the lane that comes down its street toward it, and where the crosswalk lies along that.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct CarsComingBy {
    lane: LaneRun,
    across: f64,
    /// Where the crosswalk lies along the lane, counted the way it is driven.
    crosswalk: f64,
    /// From a car's middle to its nose, along this lane.
    nose: f64,
}

impl CarsComingBy {
    /// The room between a place and the next one tried, in px.
    const STEP: f64 = 16.0;

    /// For the crosswalk over `street` at `junction`, one of the street's two ends; `None` for a street with no lane of
    /// cars toward it.
    pub fn new(lattice: &StreetLattice, street: &Segment, junction: Cell) -> Option<Self> {
        let runs_up = !street.is_horizontal();
        let ground = lattice.grid().rect_of(street.tile_rect());
        let off = junction - street.other_end(junction);
        let toward = Vec2::new(f64::from(off.x), f64::from(off.y));
        let (from, to) = (ground.position, ground.end());
        let sides = if runs_up {
            (from.x(), to.x())
        } else {
            (from.y(), to.y())
        };
        let lane = lanes_of_the_cars(lattice, runs_up, sides.0, sides.1)
            .into_iter()
            .rfind(|lane| lane.heading().dot(toward) > 0.0)?;
        let heading = lane.heading();
        Some(Self {
            lane,
            across: CrowdLanes::lane_center(lattice.streets(runs_up), lane.corridor, lane.offset),
            crosswalk: maxf(from.dot(heading), to.dot(heading)),
            nose: VehicleFootprint::of(CROWD_CAR).half_length(runs_up),
        })
    }

    /// The lane they come down.
    pub fn lane(&self) -> LaneRun {
        self.lane
    }

    /// How far before the crosswalk `at`, a place in the lane, is, in px, below 0 past it.
    pub fn before_the_crosswalk(&self, at: Vec2) -> f64 {
        self.crosswalk - at.dot(self.lane.heading())
    }

    /// Where a car is put down, `None` where there is no place for one: the place nearest the crosswalk that is further
    /// than `sight` from `seen_from` and no further than `reach` from it along the street. Everything from there to the
    /// crosswalk is open, and it is outside every junction and far enough before the next that a car can stop there.
    pub fn place_for_one(
        &self,
        city: CityNow<'_>,
        places: &dyn LanePlaces,
        seen_from: Vec2,
        sight: f64,
        reach: f64,
    ) -> Option<Vec2> {
        let here = seen_from.dot(self.lane.heading());
        let abreast = if self.lane.vertical {
            seen_from.x()
        } else {
            seen_from.y()
        };
        let beside = (self.across - abreast).abs();
        let mut along = self.crosswalk - self.nose;
        if beside < sight {
            along = minf(along, here - (sight * sight - beside * beside).sqrt() - 1.0);
        }
        while along >= here - reach && self.is_open_from(city, places, along) {
            if self.stops_before_a_junction(city.map.lattice(), along) {
                return Some(self.lane.point(along * self.lane.direction, self.across));
            }
            along -= Self::STEP;
        }
        None
    }

    /// Whether the lane is open without a break from `along` to the crosswalk.
    fn is_open_from(&self, city: CityNow<'_>, places: &dyn LanePlaces, along: f64) -> bool {
        let one = along * self.lane.direction;
        let other = (self.crosswalk - self.nose) * self.lane.direction;
        let (low, high) = (minf(one, other), maxf(one, other));
        // Asked a px wider than it needs: a place holds its px rounded.
        places
            .stretches_within(city, self.lane, (low - 1.0, high + 1.0))
            .iter()
            .any(|(from, to)| low >= *from && high <= *to)
    }

    fn stops_before_a_junction(&self, lattice: &StreetLattice, along: f64) -> bool {
        let crossing = lattice.cross_streets(self.lane.vertical);
        let direction = self.lane.direction;
        let at = along * direction;
        crossing.street_at(crossing.coordinate_at(at - self.nose * direction)) < 0
            && distance_to_box(crossing, at, direction, self.nose)
                >= braking_distance(tuning::CAR_SPEED.x())
    }
}

/// The cars brought to a crosswalk, as the crowd keeps count of them: one at a time, the first of them waiting before it
/// until it is sent.
#[derive(Clone, Copy, Debug, Default)]
pub struct BroughtCars {
    /// The crosswalk they are brought to, `None` for none.
    way: Option<CarsComingBy>,
    /// How many were put down for it.
    brought: i32,
    brings_more: bool,
    they_wait: bool,
    /// The one that stands before it until the cars are sent.
    waits_before_it: Option<CarId>,
    /// Seconds until a place is looked for again, after there was none.
    ask_again_in: f64,
}

impl BroughtCars {
    /// Seconds between two looks for a place where there was none: a refusal lasts for many steps, and each look would
    /// cost its step.
    const ASK_AGAIN_FOR_A_PLACE: f64 = 0.25;

    /// One is to wait before the crosswalk of `way`.
    pub fn wait_at(&mut self, way: Option<CarsComingBy>) {
        self.way = way;
        self.brought = 0;
        self.brings_more = true;
        self.they_wait = true;
        self.ask_again_in = 0.0;
    }

    /// The one that waits drives, and with `another_follows` one more is put down once none is on its way.
    pub fn send_by(&mut self, another_follows: bool) {
        self.waits_before_it = None;
        self.they_wait = false;
        self.brings_more = another_follows;
    }

    /// No crosswalk is brought to any more.
    pub fn end(&mut self) {
        self.way = None;
        self.waits_before_it = None;
    }

    /// `car` is off the streets.
    pub fn is_gone(&mut self, car: CarId) {
        if self.waits_before_it == Some(car) {
            self.waits_before_it = None;
        }
    }

    /// Whether `car` is the one that stands before the crosswalk, whatever its junction would let it do.
    pub fn holds_back(&self, car: CarId) -> bool {
        self.waits_before_it == Some(car)
    }

    /// The way a car is wanted on, where one more is to come.
    pub fn wanted(&self) -> Option<CarsComingBy> {
        self.way.filter(|_| self.brings_more)
    }

    /// A step of `delta` goes by with a car wanted: whether a place for it is looked for now.
    pub fn is_due(&mut self, delta: f64) -> bool {
        self.ask_again_in -= delta;
        if self.ask_again_in > 0.0 {
            return false;
        }
        self.ask_again_in = Self::ASK_AGAIN_FOR_A_PLACE;
        true
    }

    /// What the next one's own draws begin from, in the lane `lane`.
    pub fn seed(&self, lane: LaneKey) -> i64 {
        hash_cell(Cell::new(lane.0, self.brought))
    }

    /// `car` was put down: nothing was refused, so the next is looked for as soon as it is wanted.
    pub fn put_down(&mut self, car: CarId) {
        if self.they_wait {
            self.waits_before_it = Some(car);
        }
        self.brought += 1;
        self.ask_again_in = 0.0;
    }
}

#[cfg(test)]
mod tests;
