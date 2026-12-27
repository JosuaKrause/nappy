//! The game walks her out of her door: she waits behind the wall, out of sight, sets off once the door stands open,
//! walks straight down to where play begins and turns there to the way she is to go; then the first press that moves
//! her is hers. Replaces `src/day/door_step_out.gd`.

use base::{Rect, Vec2, floats::maxf, floats::minf, her_ground::TURNS_AT, tuning};
use ports::{HerNow, HerOrder};

/// How near its end, in px, the walk down is done.
const THERE: f64 = 0.5;
/// How near her facing must come to the way asked: the cosine of the angle that is left. Her turn closes the angle
/// exactly, so this only keeps the last digit from holding her.
const FACING_DONE: f64 = 0.9999;
/// How far behind the top of the doorway she waits, in px: the stroller she pushes stands ahead of her, and none of it
/// shows below the lintel until she sets off.
const WAITS_BEHIND: f64 = 32.0;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Stage {
    Waits,
    Down,
    Turn,
    Over,
}

/// What one look at the walk came to.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Walked {
    /// The height she is set on as she is down, since her last step may take her a little too far. No order says it, so
    /// the root carries it out.
    pub stand_at: Option<f64>,
    /// Her feet are past the foot of the wall her door is in: the door may shut once she is drawn clear of it.
    pub came_through: bool,
    /// She stands where play begins and is given back.
    pub walked_out: bool,
}

/// The walk, from the dawn on until she is given back.
#[derive(Clone, Debug, PartialEq)]
pub struct StepOut {
    stage: Stage,
    down_to: f64,
    facing: Vec2,
    /// The foot of the wall she comes out through, `None` once she is past it and for a walk that begins outside.
    wall_foot: Option<f64>,
}

impl StepOut {
    /// A walk that begins outside, before her door: straight down until she stands at `down_to`, then turned to
    /// `facing`. The first [`StepOut::step`] is asked as the day dawns, so that she is led in its first step.
    pub fn to(down_to: f64, facing: Vec2) -> Self {
        Self {
            stage: Stage::Down,
            down_to,
            facing: facing.normalized(),
            wall_foot: None,
        }
    }

    /// Stands her out of sight inside her home, behind `doorway` (the opening in the wall), to come out to `to`, below
    /// it, and face `facing` there. Her view rests on `to` from here until she is there.
    pub fn wait_behind(doorway: Rect, to: Vec2, facing: Vec2, orders: &mut Vec<HerOrder>) -> Self {
        orders.extend([
            HerOrder::ResetAt(to, Vec2::DOWN),
            HerOrder::FocusCameraOn(to),
            HerOrder::ComeFromBehind {
                doorway,
                inside: Vec2::new(to.x(), doorway.position.y() - WAITS_BEHIND),
            },
            HerOrder::Lead(Vec2::DOWN, 0.0),
        ]);
        Self {
            stage: Stage::Waits,
            down_to: to.y(),
            facing: facing.normalized(),
            wall_foot: Some(doorway.end().y()),
        }
    }

    pub fn is_over(&self) -> bool {
        self.stage == Stage::Over
    }

    /// She sets off from where she waits; nothing at any other time.
    pub fn set_off(&mut self, delta: f64, her: &HerNow, orders: &mut Vec<HerOrder>) -> Walked {
        if self.stage != Stage::Waits {
            return Walked::default();
        }
        self.stage = Stage::Down;
        self.step(delta, her, orders)
    }

    /// One tick of the walk: on to the next stage once this one is done, then led for her next step of `delta` seconds,
    /// or given back. Asked after she has stepped. Nothing while she waits.
    pub fn step(&mut self, delta: f64, her: &HerNow, orders: &mut Vec<HerOrder>) -> Walked {
        let mut walked = Walked::default();
        if matches!(self.stage, Stage::Over | Stage::Waits) {
            return walked;
        }
        if self.wall_foot.is_some_and(|foot| her.place.y() > foot) {
            self.wall_foot = None;
            walked.came_through = true;
        }
        let left = self.down_to - her.place.y();
        if self.stage == Stage::Down && left <= THERE {
            self.stage = Stage::Turn;
            walked.stand_at = Some(self.down_to);
        }
        if self.stage == Stage::Turn && her.facing.dot(self.facing) >= FACING_DONE {
            self.stage = Stage::Over;
            orders.extend([HerOrder::Release, HerOrder::ReleaseCameraFocus]);
            walked.walked_out = true;
        } else if self.stage == Stage::Down {
            // No longer a step than what is left.
            let ticks_a_second = (1.0 / delta).round();
            let speed = minf(tuning::WALK_SPEED, left * ticks_a_second);
            orders.push(HerOrder::Lead(Vec2::DOWN, speed));
        } else {
            orders.push(HerOrder::Lead(self.facing, 0.0));
        }
        walked
    }

    /// The walk is over now: she stands where it ends, facing the way she is to go. Nothing where there is none.
    pub fn arrive_now(&mut self, her: &HerNow, orders: &mut Vec<HerOrder>) -> Walked {
        if self.stage == Stage::Over {
            return Walked::default();
        }
        self.stage = Stage::Over;
        let came_through = self.wall_foot.take().is_some();
        orders.extend([
            HerOrder::ResetAt(Vec2::new(her.place.x(), self.down_to), self.facing),
            HerOrder::Release,
            HerOrder::ReleaseCameraFocus,
        ]);
        Walked {
            stand_at: None,
            came_through,
            walked_out: true,
        }
    }

    /// Seconds the walk still takes, its turn included, by her walking and her turning speed; 0 when it is over.
    pub fn seconds_left(&self, her: &HerNow) -> f64 {
        if self.stage == Stage::Over {
            return 0.0;
        }
        maxf(self.down_to - her.place.y(), 0.0) / tuning::WALK_SPEED
            + her.facing.angle_to(self.facing).abs() / TURNS_AT
    }
}

#[cfg(test)]
mod tests;
