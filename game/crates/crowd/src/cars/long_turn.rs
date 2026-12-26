//! The turn of a vehicle longer than a road is wide, over every lane of the junction. Replaces `src/crowd/long_turn.gd`;
//! which vehicle is one is `base::crowd_numbers::is_for`.

use base::{UnshortenedGround, Vec2};

/// The places of its middle, `EVERY` px apart.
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
    ) -> Self {
        todo!()
    }
    pub fn points(&self) -> &[Vec2] {
        &self.points
    }
}
