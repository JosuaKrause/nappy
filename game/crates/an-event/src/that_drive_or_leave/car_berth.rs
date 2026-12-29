//! How an event's car goes past her at the curb: how far over inside its lane it keeps, and how fast it goes.
//!
//! Replaces `src/events/simulation/behaviours/event_car_berth.gd`. A step taken back takes back what it drove here too,
//! so a car that stands slides nowhere.

use base::crowd_numbers::CAR_ACCELERATE;
use base::floats::{minf, move_toward};
use base::{Vec2, tuning};
use facts::DrivenWay;
use ports::Berth;

#[derive(Clone, Copy, Debug)]
pub(super) struct CarBerth {
    over: Berth,
    /// The way it faces, and 1 for one in the lane of that way, -1 for one turned round in its lane.
    heading: Vec2,
    side: f64,
    pace: f64,
    wanted: f64,
}

impl Default for CarBerth {
    fn default() -> Self {
        Self {
            over: Berth::default(),
            heading: Vec2::ZERO,
            side: 1.0,
            pace: f64::INFINITY,
            wanted: f64::INFINITY,
        }
    }
}

impl CarBerth {
    /// The step was taken back: it is as far over as `was`, and stands, so it sets off no faster than it is to go.
    pub fn take_back(&mut self, was: &Self) {
        let wanted = self.wanted;
        *self = *was;
        self.wanted = wanted;
        self.pace = minf(was.pace, wanted);
    }
    pub fn keep(&mut self, by: f64) {
        self.over.keeps = by;
    }
    /// Heading along `heading` it drives its lane the way the traffic does, or against it. Told of a car on its route's
    /// line, since one that is over is on the side it went to.
    pub fn lies_in_its_lane(&mut self, heading: Vec2, against_it: bool) {
        if self.over.over == 0.0 {
            self.side = 1.0;
            self.side = self.side_facing(heading) * if against_it { -1.0 } else { 1.0 };
        }
    }
    pub fn go_at(&mut self, pace: f64) {
        self.wanted = pace;
    }
    /// The px/s it goes at this step: its own `speed` where nothing holds it down, and it comes to another pace as the
    /// crowd's cars do.
    pub fn pace(&mut self, speed: f64, delta: f64) -> f64 {
        let now = minf(self.pace, speed);
        let wanted = minf(self.wanted, speed);
        let rate = if wanted < now {
            tuning::CAR_BRAKE
        } else {
            CAR_ACCELERATE
        };
        self.pace = move_toward(now, wanted, rate * delta);
        self.pace
    }
    pub fn drives(&mut self, travel: f64) {
        self.over.drives(travel);
    }
    /// Turned round on the spot it is on the same side of its route's line as before.
    pub fn faces(&mut self, heading: Vec2) {
        self.side = self.side_facing(heading);
        self.heading = heading;
    }
    fn side_facing(&self, heading: Vec2) -> f64 {
        if heading.dot(self.heading) < -0.99 {
            -self.side
        } else {
            self.side
        }
    }
    /// How far from its route's line it is.
    pub fn beside(&self) -> Vec2 {
        Berth::toward_the_middle(self.heading) * self.side * self.over.over
    }
    /// Lays `length` px of its route's line into `way`, as far over as it is by then.
    pub fn lay(&self, way: &mut DrivenWay, from: Vec2, heading: Vec2, length: f64) {
        self.over
            .lay(way, from, heading, length, self.side_facing(heading));
    }
}

#[cfg(test)]
mod tests;
