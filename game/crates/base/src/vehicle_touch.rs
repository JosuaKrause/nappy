//! Replaces `src/vehicle_touch.gd`.

use crate::floats::minf;
use crate::{HerGround, Vec2, VehicleFootprint, VehicleThere};

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Touched {
    None,
    Back,
    FrontOrSide,
}

/// How near counts as touching, in px. Bodies come to rest a hair apart (the engine's safe margin, and
/// `EventCarDriving::DRIVEN_CLEARANCE`), so a touch asked at nothing would never be one.
pub const TOUCHES_WITHIN: f64 = 1.0;

/// The speed, in px/s, from which a vehicle moves: any motion there is, less what a brake's last tick rounds
/// to.
pub const MOVES_FROM: f64 = 1.0;

/// How long before she touches it a vehicle that stands has to see her come, in seconds: long enough for
/// somebody walking into its side to see it move and stop.
pub const SEES_HER_COME: f64 = 0.6;

/// The steps `VehicleThere::where_she_walks()` walks her in, each shorter than she is wide.
pub const WALKS_IN_STEPS: i64 = 10;

/// **What counts as a vehicle touching her**, for every vehicle that drives, the traffic's cars and the events'
/// alike, and what is asked of the vehicle alone, wherever it is: how far its ground reaches, whether she is
/// out of its reach, and how near a turn brings it. How it is with her at one place of it is `VehicleThere`'s
/// (`there()`).
///
/// It is made of the vehicle's own ground (`VehicleFootprint`, as seen along its heading) and holds nothing
/// else: no vehicle is named here, and no size is.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct VehicleTouch {
    footprint: VehicleFootprint,
}

impl VehicleTouch {
    pub fn new(footprint: &VehicleFootprint) -> Self {
        Self {
            footprint: *footprint,
        }
    }

    /// Whether a vehicle at `speed` moves.
    pub fn moves(speed: f64) -> bool {
        speed >= MOVES_FROM
    }

    /// It with its middle at `at`, facing `heading`.
    pub fn there(&self, at: Vec2, heading: Vec2) -> VehicleThere {
        VehicleThere::new(&self.footprint, at, heading)
    }

    /// How far apart its ground and hers are with it at `at` along `heading`, less than nothing where they
    /// overlap, with its ground exactly as seen at a heading between up the screen and across it, corners and
    /// all (`VehicleFootprint::distance_to()`): dearer than `VehicleThere::gap()`, and asked where a turn takes
    /// it by somebody at the curb.
    pub fn gap_in_a_turn(&self, at: Vec2, heading: Vec2, her: &HerGround) -> f64 {
        let mut least = f64::INFINITY;
        for circle in her.circles() {
            let off = self.footprint.distance_to(at, heading, circle.middle);
            least = minf(least, off - circle.radius());
        }
        least
    }

    /// Whether she is so far from it that no way of `way` px brings it within `within` px of her, whichever way
    /// it turns.
    pub fn is_out_of_reach(&self, at: Vec2, her: &HerGround, way: f64, within: f64) -> bool {
        !her.is_within(way + self.footprint.reach(), at, within)
    }

    /// The furthest any of its ground is from its middle.
    pub fn reach(&self) -> f64 {
        self.footprint.reach()
    }
}

#[cfg(test)]
mod tests;
