//! Replaces `src/vehicle_footprint.gd`.

use crate::floats::{is_zero_approx, minf};
use crate::polygons::{closest_on_segment, is_inside};
use crate::{GroundShape, UnshortenedGround, Vec2, tuning};

/// The crowd's car, and the taxi among them, which is the same car in another coat.
pub const CROWD_CAR: &str = "crowd_car";

/// How long that car is, on the ground.
pub const CROWD_CAR_LONG: f64 = 88.5;

/// **What every event's vehicle is taken to stand on at a corner of its way** (`WayOn::through()`), whichever
/// row drives it: `AT_A_CORNER`, 52 px long and 28 wide at every heading. It is not the row's own shape, since
/// the rows are drawn from 42 px long to 58 and their corners are one circle; each takes its own when its real
/// size is installed.
pub const EVENTS_VEHICLE_TURNING: &str = "events_vehicle_turning";

/// Long, wide and high in px of ground, each 32 bits wide as the old table's `Vector3` is.
#[derive(Clone, Copy, Debug, PartialEq)]
struct VehicleSize {
    long: f32,
    wide: f32,
    high: f32,
}

impl VehicleSize {
    const fn new(long: f64, wide: f64, high: f64) -> Self {
        Self {
            long: long as f32,
            wide: wide as f32,
            high: high as f32,
        }
    }
}

pub(crate) const AT_A_CORNER: Vec2 = Vec2::new(12.0, 14.0);

/// The repair van with its work site, whichever crew's it is: one body in three coats.
const REPAIR_VAN: VehicleSize = VehicleSize::new(196.0, 54.4, 75.0);

/// Long, wide and high of every vehicle at its real size beside people, in px of ground, by its name: its
/// model's own measures of what stands on the ground or right over its tires, its body, and never of what only
/// hangs out over it, a mirror or an open door; the height without a taxi's sign.
const SIZES: &[(&str, VehicleSize)] = &[
    (CROWD_CAR, VehicleSize::new(CROWD_CAR_LONG, 46.4, 34.6)),
    ("unmarked_van", VehicleSize::new(138.0, 52.0, 58.0)),
    ("army_truck", VehicleSize::new(172.0, 55.0, 71.9)),
    ("riot_van", VehicleSize::new(148.0, 54.4, 69.0)),
    ("delivery_van", VehicleSize::new(142.3, 54.7, 62.7)),
    ("boxy_truck", VehicleSize::new(148.0, 54.2, 80.0)),
    ("mail_truck", VehicleSize::new(158.0, 54.4, 73.0)),
    // The van's with its ramp down.
    ("moving_van", VehicleSize::new(220.1, 54.4, 77.3)),
    ("ice_cream_truck", VehicleSize::new(145.0, 53.6, 71.5)),
    // The van and its work site, one behind the other: the sewer crew's, and the cable crew's and the power crew's on the
    // same ground.
    ("repair_van", REPAIR_VAN),
    ("repair_van_cable", REPAIR_VAN),
    ("repair_van_power", REPAIR_VAN),
    // How far the row of cones on the road beside it reaches along the curb and out from it.
    ("repair_van_cones", VehicleSize::new(191.8, 8.0, 16.4)),
    ("backing_truck", VehicleSize::new(176.0, 56.0, 82.2)),
    // To the roof of its cab, its lamps and the ladder over them left out.
    ("fire_truck", VehicleSize::new(185.0, 56.0, 73.0)),
    // Its one measured height has the lamps on its roof in it.
    ("police_car", VehicleSize::new(85.5, 41.8, 39.9)),
    // A wreck covers what a car does, and stands as high.
    ("burnt_out_car_shut", VehicleSize::new(88.5, 46.4, 34.6)),
    ("burnt_out_car_hood", VehicleSize::new(88.5, 46.4, 34.6)),
    ("burnt_out_car_trunk", VehicleSize::new(88.5, 46.4, 34.6)),
    ("burnt_out_car_rusted", VehicleSize::new(88.5, 46.4, 34.6)),
];

/// How much of a height the cars' camera shows, looking down at the slant that shows
/// `tuning::PICTURES_UP_THE_SCREEN` of the ground running up the screen.
pub(crate) const HEIGHTS_SHOWN: f64 = 0.766;

/// **The ground a vehicle stands on, and how the screen shows it at every heading**: the one table of the
/// vehicles' sizes (`of()`), and the one place that says how long and how wide a vehicle is as seen. Its strike
/// and the caret over it, its horn, the gap it keeps in a queue, where it stands before a line, the room it
/// needs past a junction and how far off screen it may appear are all read from here.
///
/// **A size is written once, long, wide and high, in px of ground before the camera shortens it up the screen**
/// (`UnshortenedGround`), as the vehicle's model has it: the crowd's car is 88.5 by 46.4, and is seen 88.5 by
/// 29.8 heading across the screen and 56.9 by 46.4 heading up it. Between the two its rectangle is seen as a
/// parallelogram: `front_covers()` asks that shape itself, by taking the point it is asked about back to the
/// ground, and `half_extents()` answers its length along the way it heads and its width across it.
///
/// **A vehicle whose model is not in the game yet stands on the shape its row declares** (`drawn_at()`), the
/// same px at every heading: that is a ground nothing shortens, so nobody who asks can tell the two apart.
///
/// Never changes once made. Numbers only.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct VehicleFootprint {
    /// Half the length and half the width of what is not rounded, on the ground, and the rounding round it.
    core: Vec2,
    rounding: f64,
    high: f64,
    ground: UnshortenedGround,
    /// `shape()` across the screen and up it, made once.
    lies_across: GroundShape,
    lies_up: GroundShape,
}

impl VehicleFootprint {
    pub fn new(core: Vec2, rounding: f64, high: f64, ground: &UnshortenedGround) -> Self {
        let mut made = Self {
            core,
            rounding,
            high,
            ground: *ground,
            lies_across: GroundShape::point(0.0),
            lies_up: GroundShape::point(0.0),
        };
        made.lies_across = made.shape(false);
        made.lies_up = made.shape(true);
        made
    }

    /// The footprint of the vehicle named `vehicle`, a name of the table. It is made anew at each call, out of
    /// numbers alone and with nothing taken from the heap; who asks at every step keeps the answer.
    pub fn of(vehicle: &str) -> Self {
        if vehicle == EVENTS_VEHICLE_TURNING {
            return Self::drawn_at(&GroundShape::segment(AT_A_CORNER.x(), AT_A_CORNER.y()));
        }
        let (_, size) = SIZES
            .iter()
            .find(|(name, _)| *name == vehicle)
            .expect("a vehicle is asked for by a name of the table");
        Self::new(
            Vec2::new(f64::from(size.long), f64::from(size.wide)) * 0.5,
            0.0,
            f64::from(size.high),
            &UnshortenedGround::new(tuning::PICTURES_UP_THE_SCREEN),
        )
    }

    /// The footprint of a vehicle that is still drawn at a size of its own, `shape` at every heading.
    pub fn drawn_at(shape: &GroundShape) -> Self {
        Self::new(
            Vec2::new(shape.spine_half_length(), 0.0),
            shape.rounding_radius(),
            0.0,
            &UnshortenedGround::new(1.0),
        )
    }

    /// The ground it covers in px before the camera shortens it, long by wide.
    pub fn on_the_ground(&self) -> Vec2 {
        (self.core + self.round()) * 2.0
    }

    /// How high it stands, in px of the ground's measure; 0 where its height is not measured.
    pub fn high(&self) -> f64 {
        self.high
    }

    /// How far up the screen its roof is seen over the ground under it.
    pub fn high_as_seen(&self) -> f64 {
        self.high * HEIGHTS_SHOWN
    }

    /// The box the vehicle named `vehicle` is in her view by, seen from the side: its length, and its body no
    /// higher than its roof is seen over the ground, the roof itself left out.
    pub fn seen_from_the_side(vehicle: &str) -> Vec2 {
        let footprint = Self::of(vehicle);
        Vec2::new(footprint.on_the_ground().x(), footprint.high_as_seen())
    }

    /// How much of its way on the ground goes up or down the screen, heading along `heading`: 0 across it, 1 up
    /// it, a half with as much of the one as of the other.
    pub fn heading_up(&self, heading: Vec2) -> f64 {
        let on_the_ground = self.ground.of_seen(heading).normalized();
        on_the_ground.y() * on_the_ground.y()
    }

    /// From its middle to its bumper along `heading`, and from its line to its side across it, as seen: what a
    /// vehicle driving along `heading` sweeps, exactly, at any heading.
    pub fn half_extents(&self, heading: Vec2) -> Vec2 {
        self.core_extents(heading) + self.round()
    }

    /// The part of `half_extents()` inside its rounding, which `rounding()` goes round.
    pub fn core_extents(&self, heading: Vec2) -> Vec2 {
        let pace = self.ground.pace(heading);
        Vec2::new(
            self.core.x() * pace,
            self.core.y() * self.ground.seen_length(true, 1.0) / pace,
        )
    }

    pub fn rounding(&self) -> f64 {
        self.rounding
    }

    /// From its middle to its bumper as seen, running up the screen where `vertical` and across it otherwise.
    pub fn half_length(&self, vertical: bool) -> f64 {
        self.ground.seen_length(vertical, self.core.x()) + self.rounding
    }

    /// And from its line to its side.
    pub fn half_width(&self, vertical: bool) -> f64 {
        self.ground.seen_length(!vertical, self.core.y()) + self.rounding
    }

    /// The furthest any of its ground is seen from its middle, at whichever heading.
    pub fn reach(&self) -> f64 {
        self.core.length() + self.rounding
    }

    /// How far below its middle its ground is seen to reach, heading along `heading`: the line its nearest
    /// wheel stands on.
    pub fn southern_reach(&self, heading: Vec2) -> f64 {
        let on_the_ground = self.ground.of_seen(heading).normalized();
        let down =
            self.core.x() * on_the_ground.y().abs() + self.core.y() * on_the_ground.x().abs();
        self.ground.seen_length(true, down) + self.rounding
    }

    /// Its ground as a shape as seen, for what is asked of shapes, running up the screen where `vertical`.
    pub fn shape(&self, vertical: bool) -> GroundShape {
        if self.rounding > 0.0 {
            return GroundShape::segment(self.core.x(), self.rounding);
        }
        GroundShape::rect(Vec2::new(
            self.half_length(vertical),
            self.half_width(vertical),
        ))
    }

    /// Its ground as a shape as seen heading along `heading`, a rectangle lying along it: the same one shape
    /// each time it is asked across the screen, and up it, and one of its own in a turn between.
    pub fn shape_along(&self, heading: Vec2) -> GroundShape {
        if self.rounding > 0.0 {
            return self.shape(false);
        }
        if is_zero_approx(heading.y()) {
            return self.lies_across;
        }
        if is_zero_approx(heading.x()) {
            return self.lies_up;
        }
        GroundShape::rect(self.half_extents(heading))
    }

    /// Where a place of its ground is seen from its middle, heading along `heading`: `share` of the way to its
    /// bumper and to its side, each from -1 to 1.
    pub fn place_in_it(&self, heading: Vec2, share: Vec2) -> Vec2 {
        let forward = self.ground.of_seen(heading).normalized();
        let to_it = (self.core + self.round()) * share;
        self.ground
            .seen(forward * to_it.x() + forward.orthogonal() * to_it.y())
    }

    /// **How far `here` is from its ground, exactly as seen at any heading**, with its middle at `at`, heading
    /// along `heading`; less than nothing inside it, by how far the nearest side is. Between up the screen and
    /// across it that ground is a parallelogram, whose corners come up to 7 px further than the rectangle of
    /// `half_extents()` and elsewhere stay as much inside it: what a turn between two curbs has to be asked by.
    pub fn distance_to(&self, at: Vec2, heading: Vec2, here: Vec2) -> f64 {
        let forward = self.ground.of_seen(heading).normalized();
        let long = self.ground.seen(forward * self.core.x());
        let wide = self.ground.seen(forward.orthogonal() * self.core.y());
        let corners = [long + wide, long - wide, -long - wide, -long + wide];
        let offset = here - at;
        let mut nearest = f64::INFINITY;
        for (corner, next) in corners.iter().zip(corners.iter().cycle().skip(1)) {
            let on_the_side = closest_on_segment(offset, *corner, *next);
            nearest = minf(nearest, offset.distance_to(on_the_side));
        }
        let signed = if is_inside(offset, &corners) {
            -nearest
        } else {
            nearest
        };
        signed - self.rounding
    }

    /// **The least gap between two of them in a queue, middle to middle**: its own length and a nose
    /// (`tuning::CAR_QUEUE_NOSE`).
    pub fn least_gap(&self, vertical: bool) -> f64 {
        2.0 * self.half_length(vertical) + tuning::CAR_QUEUE_NOSE
    }

    /// How far before a line its middle comes to rest, so that its nose stands a little short of it
    /// (`tuning::CAR_STOP_LINE_SPARE`).
    pub fn stop_line_setback(&self, vertical: bool) -> f64 {
        self.half_length(vertical) + tuning::CAR_STOP_LINE_SPARE
    }

    /// **Whether the front half of its ground, `widths` times as wide, covers `here`** with its middle at `at`,
    /// heading along `heading`: exact at every heading, since both are asked on the ground. Behind its middle
    /// it drives away from whoever stands there.
    pub fn front_covers(&self, at: Vec2, heading: Vec2, here: Vec2, widths: f64) -> bool {
        let offset = self.ground.of_seen(here - at);
        let forward = self.ground.of_seen(heading).normalized();
        let along = offset.dot(forward);
        if along < 0.0 || along > self.core.x() + self.rounding {
            return false;
        }
        offset.dot(forward.orthogonal()).abs() <= (self.core.y() + self.rounding) * widths
    }

    /// Whether that front half comes over `here` within `drives` px of its way straight on along `heading`,
    /// covering it already included: never for somebody behind its middle, whom it drives away from.
    pub fn front_comes_over(&self, at: Vec2, heading: Vec2, here: Vec2, drives: f64) -> bool {
        let offset = self.ground.of_seen(here - at);
        let forward = self.ground.of_seen(heading).normalized();
        let along = offset.dot(forward);
        if along < 0.0 || offset.dot(forward.orthogonal()).abs() > self.core.y() + self.rounding {
            return false;
        }
        along - self.core.x() - self.rounding <= drives / self.ground.pace(heading)
    }

    /// The rounding as a way, along it and across it alike.
    fn round(&self) -> Vec2 {
        Vec2::new(self.rounding, self.rounding)
    }
}

#[cfg(test)]
mod tests;
