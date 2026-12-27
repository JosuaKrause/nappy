//! The turn of a vehicle longer than a road is wide, over every lane of the junction. Replaces `src/crowd/long_turn.gd`;
//! which vehicle is one is `base::crowd_numbers::is_for`.

use super::turn::LaneOfATurn;
use base::crowd_numbers::{BACK, world};
use base::floats::{ceili, deg_to_rad, maxf};
use base::{Cell, UnshortenedGround, Vec2, angles};
use ports::TurnNow;
use std::f64::consts::PI;

/// How far its middle goes from one place to the next at the most, in px, and how far it turns.
const PLACES_EVERY: f64 = 12.0;
const TURNS_EVERY: f64 = PI / 45.0;

/// The arcs its back axle's middle rolls round a corner, each by how far it turns, in degrees, more than nothing toward the
/// side it turns to, and by its radius on the ground: by whether it comes up a street and whether it goes over the far lane.
fn round(runs_up: bool, over_the_far_lane: bool) -> &'static [(f64, f64)] {
    match (runs_up, over_the_far_lane) {
        (true, false) => &[(-19.5, 500.0), (94.0, 53.0), (6.5, 456.0), (9.0, 54.0)],
        (false, false) => &[(-21.0, 184.0), (111.0, 55.0)],
        (true, true) => &[(12.5, 498.0), (60.5, 121.0), (14.0, 923.0), (3.0, 120.0)],
        (false, true) => &[(22.0, 178.0), (41.0, 71.0), (18.4, 408.0), (8.6, 1542.0)],
    }
}

/// The places of its middle, one after the other.
#[derive(Clone, Debug, PartialEq)]
pub struct LongTurn {
    points: Vec<Vec2>,
}

impl LongTurn {
    /// `line` is where across its street it comes, `joins` the line of the lane it goes into, `turning` which way.
    pub fn new(
        ground: &UnshortenedGround,
        runs_up: bool,
        direction: f64,
        line: f64,
        joins: f64,
        turning: f64,
        over_the_far_lane: bool,
    ) -> Self {
        let mut back = Vec2::ZERO;
        let mut heading = 0.0;
        // On from where it begins and over toward the side it turns to, on the ground.
        let mut middles = vec![Vec2::new(BACK, 0.0)];
        for (degrees, radius) in round(runs_up, over_the_far_lane) {
            // The old table holds both in a place, of 32 bits.
            let circle = Vec2::new(*degrees, *radius);
            let by = deg_to_rad(circle.x());
            let parts = ceili(maxf(
                by.abs() * circle.y() / PLACES_EVERY,
                by.abs() / TURNS_EVERY,
            ));
            let each = by / parts as f64;
            let chord = 2.0 * circle.y() * angles::sin(by.abs() / parts as f64 * 0.5);
            for _ in 0..parts {
                back += Vec2::from_angle(heading + each * 0.5) * chord;
                heading += each;
                middles.push(back + Vec2::from_angle(heading) * BACK);
            }
        }
        let begins = joins - direction * ground.seen_length(runs_up, back.x());
        let mut points: Vec<Vec2> = middles
            .iter()
            .map(|middle| {
                world(
                    runs_up,
                    begins + direction * ground.seen_length(runs_up, middle.x()),
                    line + turning * ground.seen_length(!runs_up, middle.y()),
                )
            })
            .collect();
        // On the lane's own line, so the straight after it is straight to the last digit.
        if let Some(last) = points.last_mut() {
            *last = if runs_up {
                Vec2::new(last.x(), joins)
            } else {
                Vec2::new(joins, last.y())
            };
        }
        Self { points }
    }
    pub fn into_points(self) -> Vec<Vec2> {
        self.points
    }
    /// How long the way through its places is, as seen.
    pub fn length(&self) -> f64 {
        let mut length = 0.0;
        for pair in self.points.windows(2) {
            length += pair[0].distance_to(pair[1]);
        }
        length
    }
    /// Where its middle is after `covered` px, and the way to the next place.
    pub fn along(&self, covered: f64) -> (Vec2, Vec2) {
        let mut left = covered;
        let mut last = (Vec2::ZERO, Vec2::RIGHT);
        for pair in self.points.windows(2) {
            let (long, way) = (pair[0].distance_to(pair[1]), pair[0].direction_to(pair[1]));
            if left < long {
                return (pair[0] + way * left, way);
            }
            left -= long;
            last = (pair[1], way);
        }
        last
    }
    pub fn now(&self, junction: Cell, entry: LaneOfATurn, exit: LaneOfATurn) -> Option<TurnNow> {
        Some(TurnNow {
            junction,
            entry: *self.points.first()?,
            entry_heading: world(entry.runs_up, entry.direction, 0.0),
            exit: *self.points.last()?,
            exit_heading: world(exit.runs_up, exit.direction, 0.0),
            exit_lane: exit.key(),
            exit_corridor: exit.corridor,
            length: self.length(),
            covered: 0.0,
            radius: 0.0,
            room_behind: 0.0,
        })
    }
}

#[cfg(test)]
mod tests;
