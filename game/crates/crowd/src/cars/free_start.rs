//! The first day's start without cars: none on the tutorial's route until she is past its crossing. Replaces
//! `src/crowd/car_free_start.gd`.

use base::floats::{maxf, minf};
use base::{Rect, StreetId, StreetLattice, Vec2};
use facts::{Segment, TutorialRoute};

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
        let grid = lattice.grid();
        let ground_of = |street: &StreetId| {
            let segment = Segment::new(lattice, street.junction, !street.runs_up);
            grid.rect_of(segment.run_rect())
        };
        let doorstep = route.doorstep_street();
        let streets = std::iter::once(&doorstep).chain(route.lesson_streets());
        let past = route.ground_past_the_crossing_with_no_cars();
        let (up, across) = (lattice.up(), lattice.across());
        Self::on(
            streets.map(ground_of).collect(),
            past.iter().map(|tiles| grid.rect_of(*tiles)).collect(),
            minf(
                up.start_px(1) - up.end_px(0),
                across.start_px(1) - across.end_px(0),
            ),
        )
    }
    fn on(route: Vec<Rect>, past_the_crossing_lesson: Vec<Rect>, block: f64) -> Self {
        Self {
            route,
            past_the_crossing_lesson,
            block,
            is_holding: false,
            is_over: false,
        }
    }
    /// The hold begins, before the day's crowd is made.
    pub fn hold_now(&mut self) -> SaysOfCars {
        if self.is_holding || self.is_over {
            return SaysOfCars::Nothing;
        }
        self.is_holding = true;
        SaysOfCars::Hold
    }
    /// It is over once she is past the crossing the lesson is about, or a block off the route.
    pub fn watch_her(&mut self, at: Vec2) -> SaysOfCars {
        if self.is_over {
            return SaysOfCars::Nothing;
        }
        // One that is over before it held lets the cars in all the same: that is what stands in the end.
        let holds = self.hold_now();
        if Self::is_on_any(&self.past_the_crossing_lesson, at)
            || self.distance_to_the_route(at) >= self.block
        {
            self.is_over = true;
            return SaysOfCars::LetIn;
        }
        holds
    }
    pub fn is_over(&self) -> bool {
        self.is_over
    }
    fn is_on_any(rects: &[Rect], at: Vec2) -> bool {
        rects.iter().any(|rect| rect.has_point(at))
    }
    fn distance_to_the_route(&self, at: Vec2) -> f64 {
        let mut nearest = f64::INFINITY;
        for rect in &self.route {
            let (from, to) = (rect.position, rect.end());
            let across = maxf(maxf(from.x() - at.x(), at.x() - to.x()), 0.0);
            let along = maxf(maxf(from.y() - at.y(), at.y() - to.y()), 0.0);
            nearest = minf(nearest, (across * across + along * along).sqrt());
        }
        nearest
    }
}

#[cfg(test)]
mod tests;
