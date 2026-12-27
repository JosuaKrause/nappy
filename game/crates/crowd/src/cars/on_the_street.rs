//! A car as [`super::Road`] keeps it: what `ports::LaneBodyNow` says of it, with its turn laid out again so that a place on
//! its arc can be asked.

use super::turn::{CarTurn, Lays};
use base::crowd_numbers::{box_index, box_near_edge, junction_at};
use base::{Cell, StreetLattice, UnshortenedGround, Vec2, VehicleFootprint, tuning};
use ports::{CrowdId, LaneBodyNow, TurnNow};

/// The streets as the cars ask about them: made once a city.
#[derive(Clone, Debug)]
pub struct TheStreets {
    pub lattice: StreetLattice,
    pub ground: UnshortenedGround,
    pub car: VehicleFootprint,
}

impl TheStreets {
    pub fn new(lattice: &StreetLattice) -> Self {
        Self {
            lattice: lattice.clone(),
            ground: *lattice.ground_rule().drawn(),
            car: VehicleFootprint::of(base::vehicle_footprint::CROWD_CAR),
        }
    }
    pub fn lays(&self) -> Lays<'_> {
        Lays {
            lattice: &self.lattice,
            ground: &self.ground,
            vehicle: &self.car,
        }
    }
}

#[derive(Clone, Debug)]
pub struct CarOnTheStreet {
    pub now: LaneBodyNow,
    pub turn: Option<CarTurn>,
}

impl CarOnTheStreet {
    pub fn new(now: &LaneBodyNow, streets: &TheStreets) -> Self {
        Self {
            turn: now
                .turn
                .as_ref()
                .map(|turn| CarTurn::again(streets.lays(), turn)),
            now: now.clone(),
        }
    }
    pub fn id(&self) -> CrowdId {
        self.now.id
    }
    /// It is as `now` says from here on. Its turn is laid anew only where it is another one: on the arc it only goes on.
    pub fn is_now(&mut self, now: &LaneBodyNow, streets: &TheStreets) {
        let is_the_same = match (&self.now.turn, &now.turn) {
            (Some(was), Some(is)) => {
                TurnNow {
                    covered: is.covered,
                    ..*was
                } == *is
            }
            (None, None) => true,
            _ => false,
        };
        if is_the_same {
            if let (Some(turn), Some(is)) = (&mut self.turn, &now.turn) {
                turn.is_at(is.covered);
            }
        } else {
            self.turn = now
                .turn
                .as_ref()
                .map(|turn| CarTurn::again(streets.lays(), turn));
        }
        self.now.clone_from(now);
    }
    /// How far along its street it is, the way places there grow.
    pub fn along(&self) -> f64 {
        coordinate(self.now.place, self.now.street_runs_up)
    }
    pub fn distance_to_junction(&self) -> f64 {
        self.now
            .junction_ahead
            .map_or(f64::INFINITY, |ahead| ahead.1)
    }
    pub fn is_before(&self, junction: Cell) -> bool {
        self.now
            .junction_ahead
            .is_some_and(|ahead| ahead.0 == junction)
    }
    /// The junction it turns in, once it is on its arc.
    pub fn turning_in(&self) -> Option<Cell> {
        if !self.now.is_in_the_arc {
            return None;
        }
        self.turn.as_ref().and_then(CarTurn::junction)
    }
    /// The junction whose box some of it is in, by its street: its tail's before its nose's.
    pub fn junction_occupied(&self, lattice: &StreetLattice) -> Option<Cell> {
        let up = self.now.street_runs_up;
        let crossing = lattice.cross_streets(up);
        let (along, half) = (self.along(), self.now.nose);
        let is_in_a_box = |tile: &i64| crossing.offset_at(*tile) >= 0;
        [along - half, along + half]
            .map(|end| crossing.coordinate_at(end))
            .iter()
            .find(|tile| is_in_a_box(tile))
            .map(|tile| junction_at(crossing.index_at(*tile), self.now.corridor, up))
    }
    /// The junction it has just left and whose crosswalk its tail may still be on, `room` px past it at the most.
    pub fn left_behind(&self, lattice: &StreetLattice, room: f64) -> Option<Cell> {
        let before = self.distance_to_junction();
        if (0.0..=tuning::CAR_JUNCTION_SIGHT).contains(&before) {
            return None;
        }
        let held = self.junction_occupied(lattice);
        if held.is_some() || self.now.is_in_the_arc {
            return held;
        }
        let up = self.now.street_runs_up;
        let crossing = lattice.cross_streets(up);
        let (along, back) = (self.along(), -self.now.direction);
        let last = box_index(crossing, along, back);
        let past = (along - box_near_edge(crossing, last, back)) * self.now.direction;
        (past <= self.now.nose + room).then(|| junction_at(last, self.now.corridor, up))
    }
}

/// `place` along a street that runs up the picture, or across it.
pub fn coordinate(place: Vec2, runs_up: bool) -> f64 {
    if runs_up { place.y() } else { place.x() }
}

#[cfg(test)]
mod tests;
