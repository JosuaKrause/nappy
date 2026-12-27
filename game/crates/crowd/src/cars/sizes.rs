//! What every car of a city has in common, worked out once as the city is made: how long and wide it is along each kind of
//! street, the room a half turn takes, how far on it asks about her. The old cars worked it out each for itself.

use super::on_the_street::TheStreets;
use base::crowd_numbers::CAR_ZEBRA_WAIT_RADIUS;
use base::vehicle_touch::VehicleTouch;
use base::{GroundShape, StreetLattice, StreetSection, tuning};
use facts::Mover;
use rows::PictureSizes;
use rows::look_boxes::crowd_picture_clearance;

/// One of two, by whether the street runs up the picture.
#[derive(Clone, Copy, Debug)]
pub struct ByWay<T> {
    across: T,
    up: T,
}

impl<T: Copy> ByWay<T> {
    fn of(made: impl Fn(bool) -> T) -> Self {
        Self {
            across: made(false),
            up: made(true),
        }
    }
    pub fn at(&self, runs_up: bool) -> T {
        if runs_up { self.up } else { self.across }
    }
}

#[derive(Clone, Debug)]
pub struct CarSizes {
    pub streets: TheStreets,
    pub touch: VehicleTouch,
    pub shape: ByWay<GroundShape>,
    pub nose: ByWay<f64>,
    pub least_gap: ByWay<f64>,
    /// The road a half turn takes in the street and in a junction's box, and one in the street with the car's nose before
    /// it, in whole tiles.
    pub half_turn: ByWay<f64>,
    pub half_turn_in_a_box: ByWay<f64>,
    pub tiles_to_turn: ByWay<i64>,
    /// As far as one that turns nowhere asks about her: over the junction it sees, and past it.
    pub straight_ahead: ByWay<f64>,
    pub picture_reach: ByWay<f64>,
    /// What stands in its way today along a street: the closures, and its own lane where a body shuts it.
    pub along_the_street: ByWay<Mover>,
    pub closed: Mover,
    /// The bodies themselves, tile by tile: what a car in a turn may not sweep over, since an arc is in no lane.
    pub bodies: Mover,
}

impl CarSizes {
    pub fn new(lattice: &StreetLattice, pictures: &PictureSizes) -> Self {
        let streets = TheStreets::new(lattice);
        let car = streets.car;
        let half_turn = ByWay::of(|up| streets.lays().about_face_reach(up, true));
        Self {
            touch: VehicleTouch::new(&car),
            shape: ByWay::of(|up| car.shape(up)),
            nose: ByWay::of(|up| car.half_length(up)),
            least_gap: ByWay::of(|up| car.least_gap(up)),
            half_turn,
            half_turn_in_a_box: ByWay::of(|up| streets.lays().about_face_reach(up, false)),
            tiles_to_turn: ByWay::of(|up| {
                let needed = half_turn.at(up) + car.half_length(up);
                lattice.grid().most_tiles_in(needed)
            }),
            straight_ahead: ByWay::of(|up| {
                tuning::CAR_JUNCTION_SIGHT
                    + lattice.cross_streets(up).width_px()
                    + CAR_ZEBRA_WAIT_RADIUS
                    + car.half_length(up)
            }),
            picture_reach: ByWay::of(|up| crowd_picture_clearance(pictures, true, up)),
            along_the_street: ByWay::of(|up| Mover::in_a_lane(up, Mover::CLOSED)),
            closed: Mover::of(Mover::CLOSED),
            bodies: Mover::of(Mover::BODIES),
            streets,
        }
    }
    pub fn street(&self, runs_up: bool) -> &StreetSection {
        self.streets.lattice.streets(runs_up)
    }
    pub fn crossing(&self, runs_up: bool) -> &StreetSection {
        self.streets.lattice.cross_streets(runs_up)
    }
}
