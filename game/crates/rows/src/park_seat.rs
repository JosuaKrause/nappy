//! **The ground a park bench takes, for each way it may face**: what the model lays benches by. The pictures
//! are `ParkKit`'s, and so is the ground point all of this is measured from, the middle of the bench.
//!
//! The feet are the render's (`covers` in `art/illustrated/park-benches/places.json`).
//!
//! Replaces `src/city/park_seat.gd`.

use base::{Rect, Vec2};

pub const SOUTH: &str = "south";

pub const EAST: &str = "east";

pub const WEST: &str = "west";

pub const NORTH: &str = "north";

/// The ways a bench may face, each with its direction on the ground.
pub const FACES: &[(&str, Vec2)] = &[
    (SOUTH, Vec2::DOWN),
    (EAST, Vec2::RIGHT),
    (WEST, Vec2::LEFT),
    (NORTH, Vec2::UP),
];

const FEET: &[(&str, Rect)] = &[
    (SOUTH, Rect::new(-24.0, -6.8, 48.0, 12.0)),
    (EAST, Rect::new(-10.5, -15.4, 18.6, 30.8)),
    (WEST, Rect::new(-8.1, -15.4, 18.6, 30.8)),
    (NORTH, Rect::new(-24.0, -5.2, 48.0, 12.0)),
];

const DRAWN: &[(&str, Rect)] = &[
    (SOUTH, Rect::new(-25.0, -31.0, 50.0, 37.0)),
    (EAST, Rect::new(-13.0, -34.0, 34.0, 50.0)),
    (WEST, Rect::new(-21.0, -34.0, 34.0, 50.0)),
    (NORTH, Rect::new(-25.0, -31.0, 50.0, 37.0)),
];

/// The ground the foot of the bench facing `way` stands on: what she walks round.
pub fn foot(way: &str) -> Rect {
    of(FEET, way)
}

/// What the bench facing `way` is drawn over, with somebody on it.
pub fn drawn(way: &str) -> Rect {
    of(DRAWN, way)
}

/// The middle of the bench on each of its pictures, and on that of the shadow it throws empty.
pub const BENCH_GROUND: Vec2 = Vec2::new(25.0, 34.0);
pub const BENCH_SHADOW_GROUND: Vec2 = Vec2::new(36.0, 15.0);

/// The bench facing `way`, and its shadow while nobody sits on it; somebody's shadow has the bench's in it.
pub fn bench_picture(way: &str) -> String {
    format!("illustrated/park-benches/bench_{way}")
}
pub fn bench_shadow(way: &str) -> String {
    format!("illustrated/long-shadows/bench_{way}")
}

/// The rect of `table` for `way`, one of `FACES`.
fn of(table: &[(&str, Rect)], way: &str) -> Rect {
    table
        .iter()
        .find(|(name, _)| *name == way)
        .expect("a bench faces one of the four ways")
        .1
}

#[cfg(test)]
mod tests;
