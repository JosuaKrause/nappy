//! The first day's start without cars: none on the tutorial's route until she is past its crossing. Replaces
//! `src/crowd/car_free_start.gd`.

use base::{Rect, StreetLattice, Vec2};
use facts::TutorialRoute;

/// What her place means for the hold. The keeper carries it out: a car-free start tells and holds nothing itself.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum SaysOfCars {
    Hold,
    LetIn,
    Nothing,
}

#[derive(Clone, Debug)]
pub struct CarFreeStart {
    route: Vec<Rect>,
    past_the_crossing_lesson: Vec<Rect>,
    block: f64,
    is_holding: bool,
    is_over: bool,
}

impl CarFreeStart {
    pub fn for_route(route: &TutorialRoute, lattice: &StreetLattice) -> Self {
        todo!()
    }
    /// The hold begins, before the day's crowd is made.
    pub fn hold_now(&mut self) -> SaysOfCars {
        todo!()
    }
    pub fn watch_her(&mut self, at: Vec2) -> SaysOfCars {
        todo!()
    }
    pub fn is_over(&self) -> bool {
        self.is_over
    }
    fn is_on_any(rects: &[Rect], at: Vec2) -> bool {
        todo!()
    }
    fn distance_to_the_route(&self, at: Vec2) -> f64 {
        todo!()
    }
}
