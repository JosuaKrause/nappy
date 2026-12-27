//! A car that comes down a street to a crosswalk, and somebody who goes over it there: what the rules of the gap, of the
//! people on a road and of a car over a line are asked with. The street is the third that runs up the picture, the
//! crosswalk lies before the fourth junction, and the car's lane is the one that goes down it.

use crate::cars::on_the_street::TheStreets;
use crate::cars::turn::LaneOfATurn;
use base::{Cell, CitySizes, StreetLattice, Vec2};
use facts::CrowdLanes;
use ports::{CarId, CrowdId, LaneBodyNow, WalkOver, WalkerId};

pub const JUNCTION: Cell = Cell::new(3, 4);
/// How far before the crossing road he goes over.
const BEFORE_THE_BOX: f64 = 16.0;

pub fn streets() -> TheStreets {
    TheStreets::new(&StreetLattice::new(&CitySizes::of_the_game(), None))
}

pub fn its_lane(streets: &TheStreets) -> LaneOfATurn {
    LaneOfATurn {
        runs_up: true,
        corridor: 3,
        lane: CrowdLanes::road_lane(streets.lattice.up(), 1.0),
        direction: 1.0,
    }
}

/// Where across its street the car's lane lies.
pub fn across(streets: &TheStreets) -> f64 {
    CrowdLanes::lane_center(streets.lattice.up(), 3, its_lane(streets).lane)
}

/// Where along the street he goes over it.
pub fn line(streets: &TheStreets) -> f64 {
    let crossing = streets.lattice.across();
    crossing.start_px(4) + crossing.px_of(crossing.road_start()) - BEFORE_THE_BOX
}

/// A car whose middle is `to_the_line` px before his line, with a clear road.
pub fn car(streets: &TheStreets, to_the_line: f64, speed: f64) -> LaneBodyNow {
    let place = Vec2::new(across(streets), line(streets) - to_the_line);
    let mut now = LaneBodyNow::standing(CrowdId::Car(CarId(0)), place, Vec2::DOWN);
    now.corridor = 3;
    now.speed = speed;
    now.velocity = Vec2::DOWN * speed;
    now.cruise = speed;
    now.nose = streets.car.half_length(true);
    now.lane = its_lane(streets).key();
    now.junction_ahead = Some((JUNCTION, to_the_line + BEFORE_THE_BOX));
    now
}

/// Somebody who goes over the road at `pace`, the car's lane `ahead` px before him.
pub fn walker(streets: &TheStreets, ahead: f64, pace: f64) -> WalkOver {
    WalkOver {
        who: WalkerId(7),
        junction: JUNCTION,
        road: 3,
        road_runs_up: true,
        line: line(streets),
        place: Vec2::new(across(streets) - ahead, line(streets)),
        going: Vec2::RIGHT,
        pace,
        goes: pace,
        has_waited: 0.0,
    }
}
