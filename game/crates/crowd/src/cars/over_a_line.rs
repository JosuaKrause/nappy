//! What a car does to the line somebody walks over a road on: when it comes over it, whether it can stand before it, and
//! when it is past. Replaces `src/crowd/car_over_a_line.gd`. The walkers' gap and the car's courtesy are reckoned from this
//! one answer, so that never both go or both stand.

use base::Cell;
use ports::{LaneBodyNow, WalkOver};

/// What [`CarOverALine::look`] found of one car and one line.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct CarOverALine {
    /// px to the line from the car's middle, along its way, and where across the walker's way it comes over it.
    pub distance: f64,
    pub across: f64,
    /// Half of the strip the car takes, and half its own length.
    pub half_strip: f64,
    pub half_long: f64,
    /// px until its tail is past the line.
    pub until_past: f64,
    pub swings_away: bool,
}

impl CarOverALine {
    /// `None` for a car that does not come over the line at all.
    pub fn look(car: &LaneBodyNow, over: &WalkOver) -> Option<Self> {
        todo!()
    }
    /// The junction the car has just left and whose crosswalk its tail may still be on.
    pub fn left_behind(car: &LaneBodyNow) -> Option<Cell> {
        todo!()
    }
    /// px it has before it stands short of the line; and until it is clear of it.
    pub fn room(&self) -> f64 {
        todo!()
    }
    pub fn clears(&self) -> f64 {
        todo!()
    }
    pub fn is_on_it(&self) -> bool {
        todo!()
    }
}
