//! What a body of the crowd gives her baby: a little as it goes by, and the burst of a bump or a horn. Replaces
//! `src/crowd/crowd_excitement.gd`. The body holds one and lends itself where it is asked.

use base::{GroundShape, HerGround, Vec2};
use facts::{CityNow, WorldMap};
use ports::{AllThatLands, Burst, BurstLeft, Caret, Landed, LaneBodyNow};

#[derive(Clone, Debug, PartialEq)]
pub struct Excitement {
    is_a_car: bool,
    burst: Option<Burst>,
    burst_left: f64,
    landed: Landed,
    /// Seconds since it began; its window of [`Landed::lately`] goes by it.
    clock: f64,
}

impl Excitement {
    pub const PEDESTRIAN_INTENSITY: f64 = 4.2;
    pub const CAR_INTENSITY: f64 = 5.4;

    pub fn new(is_a_car: bool) -> Self {
        Self {
            is_a_car,
            burst: None,
            burst_left: 0.0,
            landed: Landed::default(),
            clock: 0.0,
        }
    }
    /// One step goes by. Called at the end of every step of its body, a quiet one too.
    pub fn advance(&mut self, delta: f64) {
        todo!()
    }
    /// A burst begins; one that runs is begun anew.
    pub fn startle(&mut self, burst: Burst) {
        todo!()
    }
    pub fn is_startled(&self) -> bool {
        self.burst_left > 0.0
    }
    pub fn burst_left(&self) -> BurstLeft {
        todo!()
    }
    pub fn landed(&self) -> Landed {
        self.landed
    }
    pub fn take_what_landed(&mut self, points: f64) {
        todo!()
    }

    // `ports::Gives`, with the body it belongs to.
    pub fn gives_at(
        &self,
        body: &LaneBodyNow,
        shape: &GroundShape,
        world: &dyn WorldMap,
        at: Vec2,
        after: f64,
    ) -> f64 {
        todo!()
    }
    pub fn horizon(&self) -> f64 {
        todo!()
    }
    pub fn strikes(&self, body: &LaneBodyNow, her: &HerGround) -> bool {
        todo!()
    }
    /// The caret over it, `None` for a walker, for one no picture has met yet and for one that costs her too little.
    pub fn caret(
        &self,
        body: &LaneBodyNow,
        shape: &GroundShape,
        city: CityNow<'_>,
        lands: Option<&AllThatLands>,
    ) -> Option<Caret> {
        todo!()
    }
}
