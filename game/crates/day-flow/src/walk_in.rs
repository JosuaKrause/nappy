//! The escape's last steps: won at the threshold of the tunnel or the bridge, she is walked on by herself into the
//! tunnel's dark or across the whole deck, and then the ending comes. Nothing can catch her on the way, since the city
//! stands ([`ports::Pause::SheAlone`]). Replaces `src/day/escape_walk_in.gd`.

use base::{CityExit, Vec2, tuning};
use ports::{HerNow, HerOrder};
use rows::city_edge_sizes::{BRIDGE_DECK_PX, DARK_FROM_PX};

/// How she is walked in: into the tunnel at a walk, across the deck at a run.
fn speed_for(exit: CityExit) -> f64 {
    match exit {
        CityExit::Tunnel => tuning::WALK_SPEED,
        CityExit::Bridge => tuning::RUN_SPEED,
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct EscapeWalkIn {
    target: Vec2,
    heading: Vec2,
    speed: f64,
    is_walking: bool,
}

impl EscapeWalkIn {
    /// Takes her by the hand at the threshold of `exit`, whose point on the spine is `threshold`, the middle of a row
    /// `row_px` deep.
    pub fn begin(
        exit: CityExit,
        threshold: Vec2,
        row_px: f64,
        her: &HerNow,
        orders: &mut Vec<HerOrder>,
    ) -> Self {
        let half_row = row_px * 0.5;
        let (target, heading) = match exit {
            CityExit::Tunnel => (
                threshold + Vec2::new(0.0, -(half_row + DARK_FROM_PX)),
                Vec2::UP,
            ),
            CityExit::Bridge => (
                threshold + Vec2::new(0.0, half_row + BRIDGE_DECK_PX),
                Vec2::DOWN,
            ),
        };
        let walk = Self {
            target,
            heading,
            speed: speed_for(exit),
            is_walking: true,
        };
        walk.steer(her, orders);
        walk
    }

    pub fn is_walking(&self) -> bool {
        self.is_walking
    }

    /// One tick. Answers whether she is in, once.
    pub fn step(&mut self, her: &HerNow, orders: &mut Vec<HerOrder>) -> bool {
        if !self.is_walking {
            return false;
        }
        let still_to_go = (self.target - her.place).dot(self.heading);
        if self.heading == Vec2::UP {
            // What hangs over her goes dark with her.
            orders.push(HerOrder::GoIntoTheDark(1.0 - still_to_go / DARK_FROM_PX));
        }
        if still_to_go <= 0.0 {
            self.is_walking = false;
            orders.push(HerOrder::Release);
            return true;
        }
        self.steer(her, orders);
        false
    }

    /// Along the way out, bending toward the spine's center line as she goes.
    fn steer(&self, her: &HerNow, orders: &mut Vec<HerOrder>) {
        let left = self.target - her.place;
        let way = if left.y().abs() > 1.0 {
            Vec2::new(left.x() * 0.05, left.y())
        } else {
            self.heading
        };
        orders.push(HerOrder::Lead(way, self.speed));
    }
}

#[cfg(test)]
mod tests;
