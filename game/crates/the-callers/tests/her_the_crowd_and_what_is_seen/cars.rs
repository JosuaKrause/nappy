//! `gap_in_the_traffic.gd`, `people_on_the_road.gd`, `car_over_a_line.gd` over [`Traffic`]'s own arguments.
use base::{Cell, OrderedMap, Rect, Vec2, crowd_numbers as numbers, tuning};
use facts::{RoadShare, TrafficSignals};
use ports::*;

#[derive(Default)]
struct Road {
    cars: OrderedMap<u32, LaneBodyNow>,
    lanes: OrderedMap<LaneKey, Vec<f64>>,
    on_it: Vec<WalkOver>,
    told: Vec<WalkerId>,
    stand: OrderedMap<WalkerId, u32>,
    gathered_ago: u32,
    at: Vec<(Cell, u32)>,
}

struct Look {
    room: f64,
    clears: f64,
    across: f64,
    half_strip: f64,
}

impl Road {
    /// `CarOverALine.look()`, the straight case.
    fn look(&self, car: &LaneBodyNow, way: &WalkOver) -> Option<Look> {
        if car.turn.is_none()
            && (car.street_runs_up != way.road_runs_up || car.corridor != i64::from(way.road))
        {
            return None;
        }
        // `lane.turn_run_up()`: how much straight is left before the arc.
        if car.turn.is_some() && !car.is_in_the_arc && way.line - car.along > car.run_up + car.nose
        {
            return None;
        }
        let distance = (way.line - car.along) * car.direction; // one line per street, by its places
        Some(Look {
            room: distance - car.nose,
            clears: distance + car.nose,
            across: car.place.x(),
            half_strip: 20.0,
        })
    }
    /// `_is_the_cars_right()` as it has to be: with the lights.
    fn is_the_cars_right(&self, over: &WalkOver, lights: &TrafficSignals) -> bool {
        if !over.road_runs_up {
            return lights.is_signalled(over.junction) && lights.green_for(over.junction, false);
        }
        if lights.is_signalled(over.junction) {
            return !lights.walk_is_open(over.junction);
        }
        lights.has_lights(over.junction) && over.has_waited <= 5.0
    }
    /// `is_there()` as it has to be.
    fn is_there(&self, over: &WalkOver, lights: &TrafficSignals, road: &RoadShare) -> bool {
        if over.pace <= 0.0 || road.comes_over(over.place, over.going) {
            return false;
        }
        let theirs = self.is_the_cars_right(over, lights);
        for (at, id) in &self.at {
            if *at != over.junction {
                continue;
            }
            let Some(car) = self.cars.get(id) else {
                continue;
            };
            let Some(look) = self.look(car, over) else {
                continue;
            };
            let ahead = look.across - over.place.x();
            let mut after = look.room.max(0.0) / car.speed.max(car.cruise);
            if theirs && lights.is_signalled(over.junction) {
                after += lights.seconds_until_green(over.junction, car.runs_up);
            }
            if after > (ahead + look.half_strip) / over.pace {
                continue;
            }
            // `_leaves_the_way()`, its last line.
            if car.junction_hold == f64::INFINITY && car.gate_hold == f64::INFINITY {
                continue;
            }
            return false;
        }
        true
    }
}

impl Traffic for Road {
    fn rebuild(&mut self, cars: &[LaneBodyNow]) {
        for car in cars {
            self.sees(car);
        }
    }
    fn sees(&mut self, car: &LaneBodyNow) {
        if let CrowdId::Car(id) = car.id {
            self.cars.insert(id.0, car.clone());
        }
    }
    fn a_step_goes_by(&mut self) {
        self.gathered_ago += 1;
        self.stand = self
            .stand
            .iter()
            .map(|(who, left)| (*who, left.saturating_sub(1)))
            .collect();
    }
    fn empty(&mut self) {
        self.on_it.clear();
    }
    fn room_ahead(&self, lane: LaneKey, along: f64) -> Option<f64> {
        None
    }
    fn has_room_at(&self, lane: LaneKey, along: f64, clear: f64) -> bool {
        true
    }
    fn rearmost(&self, lane: LaneKey) -> Option<f64> {
        None
    }
    fn claim(&mut self, lane: LaneKey, along: f64) {}
    fn give_back(&mut self, lane: LaneKey, along: f64) {}
    fn rebuild_boxes(&mut self, held: &[(Cell, u8)]) {}
    fn hold_box(&mut self, junction: Cell, arms: u8) {}
    fn is_held_across(&self, junction: Cell, arms: u8) -> bool {
        false
    }
    fn has_a_gap(&self, over: &WalkOver, lights: &TrafficSignals, road: &RoadShare) -> bool {
        self.is_there(over, lights, road)
    }
    fn sets_out(&mut self, over: &WalkOver) {
        self.leaves(over.who);
        self.on_it.push(*over);
    }
    fn leaves(&mut self, who: WalkerId) {
        self.on_it.retain(|over| over.who != who);
    }
    fn walked_over(&self) -> Vec<(Cell, bool)> {
        self.on_it
            .iter()
            .map(|o| (o.junction, o.road_runs_up))
            .collect()
    }
    /// `PeopleOnTheRoad.ask()`.
    fn stands_before_a_car(&self, who: WalkerId) -> bool {
        self.stand.get(&who).is_some_and(|left| *left > 0)
    }
    fn told_to_stand(&mut self) -> Vec<WalkerId> {
        std::mem::take(&mut self.told)
    }
    fn road_before(&mut self, car: CarId) -> RoadBefore {
        let mut answer = RoadBefore::EMPTY;
        let Some(car) = self.cars.get(&car.0) else {
            return answer;
        };
        for way in &self.on_it {
            let Some(look) = self.look(car, way) else {
                continue;
            };
            let before = look.across - way.place.x() - look.half_strip;
            if before > 0.0 && look.room < numbers::braking_distance(car.speed) {
                // `way.stand_before_a_car(ASKED_EVERY)`: he is told, and stands for three steps.
                self.stand.insert(way.who, 3);
                self.told.push(way.who);
                continue;
            }
            // `way.goes()`: how fast he really gets on, apart from `pace`, at which he would go.
            let goes = way.goes;
            if goes <= 0.0 && before > 0.0 {
                continue;
            }
            answer.room = answer.room.min(look.room.max(0.0));
            answer.waits_before_the_junction |= car
                .junction_ahead
                .is_some_and(|(_, at)| at >= numbers::braking_distance(car.speed));
        }
        answer
    }
    fn hold_entries(&mut self, on: Option<Vec<Rect>>) {}
    fn let_entries_in(&mut self) {}
    fn holds_every_entry(&self) -> bool {
        false
    }
    fn holds_the_entry_at(&self, at: Vec2) -> bool {
        false
    }
}
const _: f64 = tuning::CAR_BRAKE;
