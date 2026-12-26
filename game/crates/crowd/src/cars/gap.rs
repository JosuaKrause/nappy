//! Whether somebody on foot finds a gap in the cars that come. Replaces `src/crowd/gap_in_the_traffic.gd`.

use super::on_the_street::{CarOnTheStreet, TheStreets, coordinate};
use super::over_a_line::{CarOverALine, ROOM, ahead_to};
use base::crowd_numbers::{CAR_ZEBRA_APPROACH_BRAKE, CRAWLS_AT};
use base::floats::{maxf, minf};
use base::{Cell, OrderedMap, tuning, vehicle_touch::VehicleTouch};
use facts::{RoadShare, TrafficSignals};
use ports::WalkOver;
use std::cell::RefCell;

/// The cars near each junction are gathered every third step, at the first question of it, so a step in which nobody waits
/// at a curb gathers nothing. A question changes what is gathered and nothing else, hence the cell: it is lent out in
/// [`GapInTheTraffic::is_there`] alone, which asks nobody back.
#[derive(Clone, Debug, Default)]
pub struct GapInTheTraffic {
    gathered: RefCell<Gathered>,
}

#[derive(Clone, Debug)]
struct Gathered {
    /// By junction, each car by its line in the road's list. A junction with no car keeps its empty list.
    at: OrderedMap<Cell, Vec<usize>>,
    ago: u32,
}

impl Default for Gathered {
    fn default() -> Self {
        Self {
            at: OrderedMap::new(),
            ago: GapInTheTraffic::GATHERS_EVERY,
        }
    }
}

impl Gathered {
    fn gather(&mut self, cars: &[CarOnTheStreet], streets: &TheStreets) {
        self.ago = 0;
        for (_, there) in self.at.iter_mut() {
            there.clear();
        }
        for (line, car) in cars.iter().enumerate() {
            let ahead = car.now.junction_ahead.map(|ahead| ahead.0);
            if let Some(junction) = car.turning_in().or(ahead) {
                self.at.get_or_insert_with(junction, Vec::new).push(line);
            }
            let held = car.left_behind(&streets.lattice, ROOM);
            if let Some(held) = held.filter(|_| held != ahead) {
                self.at.get_or_insert_with(held, Vec::new).push(line);
            }
        }
    }
}

impl GapInTheTraffic {
    /// Of the time somebody takes to the car's strip a car may take this much to be past it.
    pub const PASSES_WITHIN: f64 = 0.8;
    pub const GATHERS_EVERY: u32 = 3;
    /// Seconds somebody lets the cars of a main road go first where its lights are dark.
    pub const A_WALKER_WAITS: f64 = 5.0;

    pub fn a_step_goes_by(&mut self) {
        let gathered = self.gathered.get_mut();
        gathered.ago = gathered.ago.saturating_add(1);
    }
    /// Asked by a walker at the curb. `cars` is the road's own list, as every car is now.
    pub fn is_there(
        &self,
        over: &WalkOver,
        cars: &[CarOnTheStreet],
        streets: &TheStreets,
        lights: &TrafficSignals,
        road: &RoadShare,
    ) -> bool {
        if over.pace <= 0.0 || road.comes_over(over.place, over.going) {
            return false;
        }
        let mut gathered = self.gathered.borrow_mut();
        if gathered.ago >= Self::GATHERS_EVERY {
            gathered.gather(cars, streets);
        }
        let asked = Asked {
            over,
            streets,
            lights,
            is_theirs: is_the_cars_right(over, lights),
        };
        let near = gathered.at.get(&over.junction).map_or(&[][..], |near| near);
        !near
            .iter()
            .filter_map(|line| cars.get(*line))
            .any(|car| asked.is_in_the_way(car))
    }
    pub fn empty(&mut self) {
        *self.gathered.get_mut() = Gathered::default();
    }
}

fn is_the_cars_right(over: &WalkOver, lights: &TrafficSignals) -> bool {
    let junction = over.junction;
    if !over.road_runs_up {
        return lights.is_signalled(junction) && lights.green_for(junction, false);
    }
    if lights.is_signalled(junction) {
        return !lights.walk_is_open(junction);
    }
    lights.has_lights(junction) && over.has_waited <= GapInTheTraffic::A_WALKER_WAITS
}

/// px a car takes to stand from `speed` as it means to.
fn calm(speed: f64) -> f64 {
    speed * speed / (2.0 * CAR_ZEBRA_APPROACH_BRAKE)
}

struct Asked<'a> {
    over: &'a WalkOver,
    streets: &'a TheStreets,
    lights: &'a TrafficSignals,
    is_theirs: bool,
}

impl Asked<'_> {
    fn is_in_the_way(&self, car: &CarOnTheStreet) -> bool {
        if !self.is_theirs && self.waits_for_him(car) {
            return false;
        }
        CarOverALine::look(car, self.over, self.streets)
            .is_some_and(|line| !self.leaves_the_way(car, &line))
            || self.turns_round_on_it(car)
    }
    fn waits_for_him(&self, car: &CarOnTheStreet) -> bool {
        self.can_stand_before(car)
            && (!car.now.has_its_turn || car.now.has_stood <= self.over.has_waited)
    }
    fn can_stand_before(&self, car: &CarOnTheStreet) -> bool {
        car.is_before(self.over.junction)
            && car.distance_to_junction() >= calm(car.now.speed)
            && !car.now.is_in_the_arc
    }
    /// It comes after him, stands, or is past before he is there.
    fn leaves_the_way(&self, car: &CarOnTheStreet, line: &CarOverALine) -> bool {
        let (over, now) = (self.over, &car.now);
        let ahead = ahead_to(over, line.across);
        if ahead + line.half_strip < 0.0 {
            return true;
        }
        let speed = now.speed;
        let up = now.street_runs_up;
        let mut comes_after = maxf(0.0, line.room()) / maxf(speed, now.cruise);
        if self.is_theirs && self.lights.is_signalled(over.junction) && self.can_stand_before(car) {
            comes_after += self.lights.seconds_until_green(over.junction, up);
        }
        let least_gap = self.streets.car.least_gap(up);
        // One that creeps short of his line behind another that has left it no room beyond cannot come, and can stand.
        if line.room() >= calm(speed)
            && car.turn.is_none()
            && now.leader_speed < CRAWLS_AT
            && now.gap_ahead - least_gap < line.clears()
        {
            return true;
        }
        if comes_after > (ahead + line.half_strip) / over.pace {
            return true;
        }
        // It is over the crosswalk before he comes to its lane: at the speed it has, with nothing on the way it would brake
        // for, and its leader no nearer than it keeps to one that stops now.
        let clears = line.clears();
        let rolls = minf(
            now.leader_speed * tuning::CAR_HEADWAY_TIME,
            calm(now.leader_speed),
        );
        VehicleTouch::moves(speed)
            && now.junction_hold == f64::INFINITY
            && now.gate_hold == f64::INFINITY
            && car.turn.is_none()
            && now.gap_ahead + rolls - clears - least_gap >= speed * tuning::CAR_HEADWAY_TIME
            && clears / speed
                < (ahead - line.half_strip) / over.pace * GapInTheTraffic::PASSES_WITHIN
    }
    fn turns_round_on_it(&self, car: &CarOnTheStreet) -> bool {
        if !car.now.is_in_the_arc {
            return false;
        }
        let up = self.over.road_runs_up;
        let reach = self.streets.car.reach();
        (coordinate(car.now.place, up) - self.over.line).abs() < reach
            && ahead_to(self.over, coordinate(car.now.place, !up)) > -reach
    }
}

#[cfg(test)]
mod tests;
