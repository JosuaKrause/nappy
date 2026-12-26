//! The lanes no car can get out of today. Replaces `src/crowd/crowd_pockets.gd`.

use base::{Cell, Rect, Vec2};
use facts::CityNow;
use ports::Pockets;

#[derive(Clone, Debug, Default)]
pub struct CrowdPockets {
    /// By tile, row by row: whether it is in a pocket. Built anew only when the day's record has changed.
    is_in_one: Vec<bool>,
    /// The ground round all of them, for a quick no.
    round_them: Rect,
    size: Cell,
    built_from: Option<i64>,
}

impl CrowdPockets {
    pub fn refresh(&mut self, city: CityNow<'_>) {
        todo!()
    }
    fn flood(city: CityNow<'_>) -> Vec<bool> {
        todo!()
    }
}

impl Pockets for CrowdPockets {
    fn may_hold(&self, place: Vec2) -> bool {
        todo!()
    }
    fn holds(&self, tile: Cell) -> bool {
        todo!()
    }
}
