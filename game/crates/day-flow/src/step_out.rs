//! The first steps of a day with a lesson, which the game takes for her: straight down to where play begins, and there a
//! turn on the spot to the way she is to go. Then the first press that moves her is hers. Replaces
//! `src/day/door_step_out.gd` where she stands before her door; that she comes from inside the house is not here yet.

use base::{Vec2, tuning};
use ports::{HerNow, HerOrder};

/// How near its end, in px, the walk down is done.
const THERE: f64 = 0.5;
/// How near her facing must come to the way asked: the cosine of the angle that is left. Her turn closes the angle
/// exactly, so this only keeps the last digit from holding her.
const FACING_DONE: f64 = 0.9999;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Stage {
    Down,
    Turn,
    Over,
}

/// The walk, from the dawn on until she is given back.
#[derive(Clone, Debug)]
pub struct StepOut {
    stage: Stage,
    down_to: f64,
    facing: Vec2,
}

impl StepOut {
    /// She walks straight down until she stands at `down_to` and turns to `facing` there. The first [`StepOut::step`] is
    /// asked as the day dawns, so that she is led in its first step.
    pub fn to(down_to: f64, facing: Vec2) -> Self {
        Self {
            stage: Stage::Down,
            down_to,
            facing: facing.normalized(),
        }
    }

    pub fn is_over(&self) -> bool {
        self.stage == Stage::Over
    }

    /// Asked after she has stepped: what leads her in her next step of `delta` seconds, or gives her back. The answer is the
    /// height she is set on as she is down, since her last step may take her a little too far.
    pub fn step(&mut self, delta: f64, her: &HerNow, orders: &mut Vec<HerOrder>) -> Option<f64> {
        let left = self.down_to - her.place.y();
        let is_down = self.stage == Stage::Down && left <= THERE;
        if is_down {
            self.stage = Stage::Turn;
        }
        match self.stage {
            Stage::Over => {}
            // No longer a step than what is left.
            Stage::Down => {
                let speed = tuning::WALK_SPEED.min(left * (1.0 / delta).round());
                orders.push(HerOrder::Lead(Vec2::DOWN, speed));
            }
            Stage::Turn if her.facing.dot(self.facing) >= FACING_DONE => {
                self.stage = Stage::Over;
                orders.extend([HerOrder::Release, HerOrder::ReleaseCameraFocus]);
            }
            Stage::Turn => orders.push(HerOrder::Lead(self.facing, 0.0)),
        }
        is_down.then_some(self.down_to)
    }
}

#[cfg(test)]
mod tests;
