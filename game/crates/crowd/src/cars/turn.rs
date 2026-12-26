//! The arc a vehicle takes round a corner, or to turn back. Replaces `src/crowd/car_turn.gd`.

use base::{Cell, StreetLattice, UnshortenedGround, Vec2, VehicleFootprint};
use ports::{TurnAsk, TurnNow, Turns};

/// A turn laid down on the ground before the camera shortens it: a circle, or for one that leaves off its lane's line three
/// pieces of two circles. A car holds one from when it commits to it until it has landed; what others read is the
/// [`TurnNow`] of it.
#[derive(Clone, Debug, PartialEq)]
pub struct CarTurn {
    vehicle: VehicleFootprint,
    ground: UnshortenedGround,
    entry: LaneOfATurn,
    /// Where along its street the arc begins.
    entry_along: f64,
    cross_sign: f64,
    center: Vec2,
    radius: f64,
    eases: f64,
    wide_radius: f64,
    first_center: Vec2,
    last_center: Vec2,
    sweep: f64,
    spin: f64,
    start_angle: f64,
    exit: LaneOfATurn,
    /// The box it turns in, `None` for one that turns back in its street.
    junction: Option<Cell>,
    travelled: f64,
    tightest: f64,
    off_its_line: f64,
}

/// The lane a turn comes from or goes into.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct LaneOfATurn {
    pub runs_up: bool,
    pub corridor: i64,
    pub lane: i64,
    pub direction: f64,
}

impl CarTurn {
    pub fn into_an_arm(
        lattice: &StreetLattice,
        ground: &UnshortenedGround,
        vehicle: &VehicleFootprint,
        entry: LaneOfATurn,
        line: f64,
        band: i64,
        turning: f64,
    ) -> Option<Self> {
        todo!()
    }
    pub fn about_face(
        lattice: &StreetLattice,
        ground: &UnshortenedGround,
        vehicle: &VehicleFootprint,
        entry: LaneOfATurn,
        at_along: f64,
        junction: Option<Cell>,
    ) -> Self {
        todo!()
    }
    /// How far along its street a turn back needs.
    pub fn about_face_reach(
        lattice: &StreetLattice,
        runs_up: bool,
        ground: &UnshortenedGround,
        vehicle: &VehicleFootprint,
        in_the_street: bool,
    ) -> f64 {
        todo!()
    }
    pub fn begin_at(&mut self, line: f64) {
        todo!()
    }
    /// It ends `off` px off its lane's line, or as far over as the arc has room for: that is the answer.
    pub fn land_off_its_line(&mut self, off: f64) -> f64 {
        todo!()
    }
    pub fn lands_over_by(&self) -> f64 {
        todo!()
    }
    pub fn tighten_to(&mut self, along: f64, line: f64) -> bool {
        todo!()
    }
    pub fn length(&self) -> f64 {
        todo!()
    }
    pub fn travel_on(&mut self, by: f64) {
        self.travelled += by;
    }
    pub fn point_at(&self, distance: f64) -> Vec2 {
        todo!()
    }
    pub fn heading_at(&self, distance: f64) -> Vec2 {
        todo!()
    }
    pub fn seen_pace_at(&self, distance: f64) -> f64 {
        todo!()
    }
    /// px of the rest of the arc before its front covers `here`, `within` at most, infinite for never.
    pub fn covered_after(&self, here: Vec2, within: f64, widths: f64) -> f64 {
        todo!()
    }
    /// How far along the lane it goes into it lands, growing the way that lane goes; and the room it needs behind that.
    pub fn landing(&self) -> f64 {
        todo!()
    }
    pub fn room_behind_landing(&self) -> f64 {
        todo!()
    }
    pub fn is_in_the_street(&self) -> bool {
        self.junction.is_none()
    }
    /// What the others read of it. Made anew where the body is told of it, at the start and at each step of the arc.
    pub fn now(&self) -> TurnNow {
        todo!()
    }
}

/// Lays arcs for whoever is no car of the crowd: `ports::Turns`. Made once a city.
#[derive(Clone, Debug)]
pub struct Arcs {
    lattice: StreetLattice,
    ground: UnshortenedGround,
}

impl Arcs {
    pub fn new(lattice: &StreetLattice) -> Self {
        Self {
            lattice: lattice.clone(),
            ground: *lattice.ground_rule().drawn(),
        }
    }
}

impl Turns for Arcs {
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow> {
        todo!()
    }
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        todo!()
    }
}
