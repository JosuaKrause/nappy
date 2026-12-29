//! What a body of the crowd gives her baby: a little as it goes by, and the burst of a bump or a horn. Replaces
//! `src/crowd/crowd_excitement.gd`. The body holds one and lends itself where it is asked.

use base::floats::maxf;
use base::vehicle_footprint::CROWD_CAR;
use base::{GroundShape, HerGround, Vec2, VehicleFootprint, field, tuning};
use facts::{CityNow, WorldMap};
use ports::{AllThatLands, Burst, BurstLeft, Caret, Gives, LANDED_WINDOW, Landed, LaneBodyNow};
use std::collections::VecDeque;

#[cfg(test)]
mod tests;

#[derive(Clone, Debug, PartialEq)]
pub struct Excitement {
    is_a_car: bool,
    burst: Option<Burst>,
    burst_left: f64,
    /// What landed in the last seconds, each with when, and all of it since it began.
    landed: VecDeque<(f64, f64)>,
    landed_ever: f64,
    /// Seconds since it began; its window of [`Landed::lately`] goes by it.
    clock: f64,
}

/// One body's excitement with the body, for the sums of `ports`.
struct Giving<'a> {
    excitement: &'a Excitement,
    body: &'a LaneBodyNow,
    shape: &'a GroundShape,
}

impl Gives for Giving<'_> {
    fn gives_at(&self, world: &dyn WorldMap, at: Vec2, after: f64) -> f64 {
        let excitement = self.excitement;
        excitement.gives_at(self.body, self.shape, world, at, after)
    }
    fn horizon(&self) -> f64 {
        self.excitement.horizon()
    }
    fn strikes(&self, _: &dyn WorldMap, her: &HerGround) -> bool {
        self.excitement.strikes(self.body, her)
    }
    fn goes_at(&self) -> Vec2 {
        self.body.velocity
    }
}

impl Excitement {
    pub const PEDESTRIAN_INTENSITY: f64 = 4.2;
    pub const CAR_INTENSITY: f64 = 5.4;

    pub fn new(is_a_car: bool) -> Self {
        Self {
            is_a_car,
            burst: None,
            burst_left: 0.0,
            landed: VecDeque::new(),
            landed_ever: 0.0,
            clock: 0.0,
        }
    }
    /// One step goes by. Called at the end of every step of its body, a quiet one too.
    pub fn advance(&mut self, delta: f64) {
        self.clock += delta;
        self.burst_left = maxf(0.0, self.burst_left - delta);
    }
    /// A burst begins, but for one that would give less than what is left of the last.
    pub fn startle(&mut self, burst: Burst) {
        if let Some(last) = self.burst
            && self.burst_left > 0.0
            && burst.intensity * burst.seconds < last.intensity * self.burst_left
        {
            return;
        }
        self.burst = Some(burst);
        self.burst_left = burst.seconds;
    }
    pub fn is_startled(&self) -> bool {
        self.burst_left > 0.0
    }
    /// The burst that runs now.
    pub fn burst(&self) -> Option<Burst> {
        self.burst.filter(|_| self.is_startled())
    }
    pub fn burst_left(&self) -> BurstLeft {
        BurstLeft {
            left: self.burst_left,
            lasts: self.burst.map_or(1.0, |burst| burst.seconds),
        }
    }
    pub fn landed(&self) -> Landed {
        let since = self.clock - LANDED_WINDOW;
        let lately = self.landed.iter().filter(|(when, _)| *when >= since);
        Landed {
            lately: lately.fold(0.0, |sum, (_, points)| sum + points),
            ever: self.landed_ever,
        }
    }
    pub fn take_what_landed(&mut self, points: f64) {
        let since = self.clock - LANDED_WINDOW;
        while self.landed.front().is_some_and(|(when, _)| *when < since) {
            self.landed.pop_front();
        }
        if points > 0.0 {
            self.landed.push_back((self.clock, points));
            self.landed_ever += points;
        }
    }

    // `ports::Gives`, with the body it belongs to.
    /// Ahead it is reckoned as it is now, a burst with all that is left of it, and moved on as it goes.
    pub fn gives_at(
        &self,
        body: &LaneBodyNow,
        _shape: &GroundShape,
        world: &dyn WorldMap,
        at: Vec2,
        after: f64,
    ) -> f64 {
        let its_place = body.place + body.velocity * after;
        let sample = at - (its_place - body.place);
        let silent = self.silent_beyond();
        if body.place.distance_squared_to(sample) > silent * silent {
            return 0.0;
        }
        let distance = GroundShape::eccentric_distance(body.place, body.velocity, sample);
        let given = self.falloff_at(distance);
        let (depth, thin) = (tuning::WALL_SHIELD_DEPTH, tuning::THIN_WALL_SHIELD_DEPTH);
        if given > 0.0 && world.wall_between(its_place, at, depth, thin) {
            return 0.0;
        }
        given
    }
    fn falloff_at(&self, distance: f64) -> f64 {
        let (intensity, inner, outer) = if self.is_a_car {
            let radii = (tuning::CAR_INNER_RADIUS, tuning::CAR_OUTER_RADIUS);
            (Self::CAR_INTENSITY, radii.0, radii.1)
        } else {
            let radii = (
                tuning::PEDESTRIAN_INNER_RADIUS,
                tuning::PEDESTRIAN_OUTER_RADIUS,
            );
            (Self::PEDESTRIAN_INTENSITY, radii.0, radii.1)
        };
        let mut total = field::falloff(distance, intensity, inner, outer);
        if let Some(burst) = self.burst
            && self.is_startled()
        {
            let height = burst.intensity * ports::startle_left(self.burst_left, burst.seconds);
            total += field::falloff(distance, height, burst.inner, burst.outer);
        }
        total
    }
    /// How far it is felt from a body that stands: that of its burst while one reaches farther.
    fn reach(&self) -> f64 {
        let own = if self.is_a_car {
            tuning::CAR_OUTER_RADIUS
        } else {
            tuning::PEDESTRIAN_OUTER_RADIUS
        };
        match self.burst {
            Some(burst) if self.is_startled() => maxf(own, burst.outer),
            Some(_) | None => own,
        }
    }
    /// Nothing of it comes to her in the seconds the sums look ahead: she is farther than it is felt and than both can
    /// close in that time, with a px over for the places' rounding.
    pub fn is_out_of_reach(&self, body: &LaneBodyNow, at: Vec2, her_velocity: Vec2) -> bool {
        let closing =
            (body.velocity.length() + her_velocity.length()) * tuning::EXPECTED_IMPACT_HORIZON;
        let far = self.silent_beyond() + closing + 1.0;
        body.place.distance_squared_to(at) > far * far
    }
    /// From how far off nothing of a body that stands is felt, however it is turned.
    fn silent_beyond(&self) -> f64 {
        self.reach() / (1.0 - tuning::FIELD_ECCENTRICITY_MAX)
    }
    /// It gives for as long as it is there.
    pub fn horizon(&self) -> f64 {
        f64::INFINITY
    }
    /// A car's front comes over her within the next seconds, straight on as it goes.
    pub fn strikes(&self, body: &LaneBodyNow, her: &HerGround) -> bool {
        if !self.is_a_car || body.speed < tuning::CAR_STRIKE_MIN_SPEED {
            return false;
        }
        let pace = maxf(0.0, body.velocity.dot(body.heading));
        VehicleFootprint::of(CROWD_CAR).front_comes_over(
            body.place,
            body.heading,
            her.middle(),
            pace * tuning::EXPECTED_IMPACT_HORIZON,
        )
    }
    /// The caret over it, `None` for a walker, for one no picture has met yet and for one that costs her too little.
    pub fn caret(
        &self,
        body: &LaneBodyNow,
        shape: &GroundShape,
        city: CityNow<'_>,
        lands: Option<&AllThatLands>,
    ) -> Option<Caret> {
        let lands = lands.filter(|_| self.is_a_car)?;
        let is_lethal = self.strikes(body, &lands.her);
        let costs_enough = || {
            let giving = Giving {
                excitement: self,
                body,
                shape,
            };
            let cost = ports::expected_impact(&giving, lands.her.middle(), Some(lands), &city);
            cost >= tuning::EXPECTED_IMPACT_POINTS
        };
        (is_lethal || costs_enough()).then_some(Caret {
            is_lethal,
            is_hollow: false,
            strength: 1.0,
        })
    }
}
