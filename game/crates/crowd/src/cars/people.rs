//! Who is on the road, by the crosswalk they are on, and what that means to a car. Replaces
//! `src/crowd/people_on_the_road.gd`.

use super::gap::GapInTheTraffic;
use super::on_the_street::{CarOnTheStreet, TheStreets, coordinate};
use super::over_a_line::{CarOverALine, ROOM, ahead_to};
use base::crowd_numbers::braking_distance;
use base::floats::{maxf, minf};
use base::{Cell, OrderedMap, tuning, vehicle_touch::VehicleTouch};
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
    /// Who was told to stand since that was asked last, and who may go on since that was.
    told_to_stand: Vec<WalkerId>,
    let_go: Vec<WalkerId>,
}

impl PeopleOnTheRoad {
    /// A car stops this far short of somebody; and it is asked every so many steps, for so many somebody stands before it.
    pub const STOPS_SHORT: f64 = 9.0;
    pub const ASKED_EVERY: u32 = 3;

    pub fn sets_out(&mut self, over: &WalkOver) {
        let key = (over.junction, over.road_runs_up);
        self.on_it
            .get_or_insert_with(key, Vec::new)
            .push(OnTheRoad {
                over: *over,
                stands_for: 0,
            });
    }
    pub fn leaves(&mut self, who: WalkerId) {
        let Some(key) = self.where_is(who) else {
            return;
        };
        if let Some(there) = self.on_it.get_mut(&key) {
            there.retain(|on| on.over.who != who);
            if there.is_empty() {
                self.on_it.erase(&key);
            }
        }
    }
    fn where_is(&self, who: WalkerId) -> Option<(Cell, bool)> {
        let mut all = self.on_it.iter();
        all.find(|(_, there)| there.iter().any(|on| on.over.who == who))
            .map(|(key, _)| *key)
    }
    fn all(&self) -> impl Iterator<Item = &OnTheRoad> {
        self.on_it.values().flatten()
    }
    /// He is here now and gets on so fast.
    pub fn sees(&mut self, who: WalkerId, body: &LaneBodyNow) {
        let mut all = self.on_it.iter_mut().flat_map(|(_, there)| there);
        let Some(on) = all.find(|on| on.over.who == who) else {
            return;
        };
        let up = on.over.road_runs_up;
        on.over.place = body.place;
        on.over.line = coordinate(body.place, up);
        on.over.pace = body.speed;
        let way = coordinate(on.over.going, !up);
        on.over.goes = maxf(0.0, coordinate(body.velocity, !up) * way);
    }
    pub fn where_they_are(&self) -> Vec<(Cell, bool)> {
        self.on_it.keys().copied().collect()
    }
    pub fn a_step_goes_by(&mut self) {
        for (_, there) in self.on_it.iter_mut() {
            for on in there {
                if on.stands_for == 1 {
                    self.let_go.push(on.over.who);
                }
                on.stands_for = on.stands_for.saturating_sub(1);
            }
        }
    }
    pub fn before(&mut self, car: &CarOnTheStreet, streets: &TheStreets) -> RoadBefore {
        let mut road = RoadBefore::EMPTY;
        if self.on_it.is_empty() {
            return road;
        }
        let now = &car.now;
        let before = car.distance_to_junction();
        if !VehicleTouch::moves(now.speed)
            && !VehicleTouch::moves(now.leader_speed)
            && before >= 0.0
            && now.gap_ahead < before + 2.0 * now.nose
        {
            // It stands behind another that stands before the junction, which is asked for it.
            return road;
        }
        let junction = car.turning_in().or(now.junction_ahead.map(|ahead| ahead.0));
        if let Some(junction) = junction {
            self.ask_at(car, junction, streets, &mut road);
        }
        let behind = car.left_behind(&streets.lattice, ROOM);
        if let Some(behind) = behind.filter(|_| behind != junction) {
            self.ask_at(car, behind, streets, &mut road);
        }
        road
    }
    /// The crosswalk over the road it is on, and over the one it turns into.
    fn ask_at(
        &mut self,
        car: &CarOnTheStreet,
        junction: Cell,
        streets: &TheStreets,
        road: &mut RoadBefore,
    ) {
        let up = car.now.runs_up;
        self.ask_on(car, (junction, up), streets, road);
        if car
            .turn
            .as_ref()
            .is_some_and(|turn| turn.exit().runs_up != up)
        {
            self.ask_on(car, (junction, !up), streets, road);
        }
    }
    fn ask_on(
        &mut self,
        car: &CarOnTheStreet,
        key: (Cell, bool),
        streets: &TheStreets,
        road: &mut RoadBefore,
    ) {
        let Some(there) = self.on_it.get_mut(&key) else {
            return;
        };
        let before = car.distance_to_junction();
        let comes_to_it = car.is_before(key.0);
        if comes_to_it && before > tuning::CAR_JUNCTION_SIGHT {
            return;
        }
        // One that turns round in the street is let into no junction, so nothing holds it before one.
        let is_let_in = car
            .turn
            .as_ref()
            .is_none_or(|turn| turn.junction().is_some());
        let can_wait = !car.now.is_in_the_arc
            && before >= braking_distance(car.now.speed)
            && comes_to_it
            && is_let_in;
        for on in there {
            let Some(line) = CarOverALine::look(car, &on.over, streets) else {
                continue;
            };
            match what_he_is_to(&car.now, &line, &on.over) {
                HeIs::InTheWay => {
                    road.room = minf(road.room, maxf(0.0, line.room()));
                    road.waits_before_the_junction |= can_wait;
                }
                HeIs::ToStand => {
                    on.stands_for = Self::ASKED_EVERY;
                    self.told_to_stand.push(on.over.who);
                }
                HeIs::Nothing => {}
            }
        }
    }
    pub fn stands_before_a_car(&self, who: WalkerId) -> bool {
        self.all().any(|on| on.over.who == who && on.stands_for > 0)
    }
    pub fn told_to_stand(&mut self) -> Vec<WalkerId> {
        std::mem::take(&mut self.told_to_stand)
    }
    /// Those whose three steps before a car were over with a step that went by, since this was asked last.
    pub fn let_go(&mut self) -> Vec<WalkerId> {
        std::mem::take(&mut self.let_go)
    }
    pub fn empty(&mut self) {
        self.on_it.clear();
        self.told_to_stand.clear();
        self.let_go.clear();
    }
}

/// What somebody on a crosswalk is to a car that comes over it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum HeIs {
    Nothing,
    InTheWay,
    /// The car can no longer stop for him, and he is near its strip.
    ToStand,
}

fn what_he_is_to(car: &LaneBodyNow, line: &CarOverALine, over: &WalkOver) -> HeIs {
    let ahead = ahead_to(over, line.across);
    let speed = car.speed;
    if ahead + line.half_body() < 0.0 {
        return HeIs::Nothing;
    }
    let before_it = ahead - line.half_body();
    if (before_it > 0.0 || line.swings_away && ahead > 0.0)
        && (line.is_on_it() || line.room() + ROOM < braking_distance(speed))
    {
        return if before_it < PeopleOnTheRoad::STOPS_SHORT {
            HeIs::ToStand
        } else {
            HeIs::Nothing
        };
    }
    if line.is_on_it() {
        return HeIs::Nothing;
    }
    let is_in_the_way = if over.goes <= 0.0 {
        // One who stands beside its strip is passed.
        before_it <= 0.0
    } else if VehicleTouch::moves(speed)
        && line.clears() / speed
            < (ahead - line.half_strip) / over.goes * GapInTheTraffic::PASSES_WITHIN
    {
        false
    } else {
        maxf(0.0, line.room()) / maxf(speed, car.cruise) < (ahead + line.half_strip) / over.goes
    };
    if is_in_the_way {
        HeIs::InTheWay
    } else {
        HeIs::Nothing
    }
}

#[cfg(test)]
mod tests;
