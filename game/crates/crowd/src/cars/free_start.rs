//! The first day's start without cars: none on the tutorial's route until she is past the street of its second crossing,
//! and at that crossing one car at a time that she sees come. Replaces `src/crowd/car_free_start.gd`.

use base::floats::{maxf, minf};
use base::{Cell, CellRect, Rect, StreetId, StreetLattice, TileGrid, Vec2};
use facts::{Segment, TutorialRoute};

/// What her place asks of the cars in one step, carried out in the order of the fields. The keeper does it: a car-free
/// start tells and holds nothing itself.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct SaysOfCars {
    /// The cars are held from now on.
    pub holds: bool,
    /// The start is over: the cars come in.
    pub lets_in: bool,
    /// One of the held cars waits before the crosswalk over this street at this junction.
    pub waits_at: Option<(StreetId, Cell)>,
    /// The one that waits drives, and whether another comes after it.
    pub sends_by: Option<bool>,
}

/// What was last asked for on her way to the second crossing.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
enum Asked {
    #[default]
    Nothing,
    OneWaits,
    TheyCome,
}

/// **The crossing she learns to look for cars at**, while the others are held: one waits before it out of her sight from
/// when she comes onto the street before it, drives once she is near, and while she is before the crossing another comes
/// when it is over. Once she steps off the curb none does. **Turned back onto that street she has one wait again**, since
/// the first has driven: put down only once she is near again, it would stand for her below the edge of her picture and
/// she would see none come. Off that street nothing more is asked for until she is on it again.
#[derive(Clone, Debug, Default)]
struct AtTheCrossing {
    where_one_waits: Vec<Rect>,
    before_it: Vec<Rect>,
    /// May lie in part on `before_it`, which is asked first.
    over_it: Vec<Rect>,
    /// The street crossed there and the junction she comes onto it at; `None` on a route too short for it, which has no
    /// ground that asks for a car.
    crosswalk: Option<(StreetId, Cell)>,
    asked: Asked,
}

impl AtTheCrossing {
    fn watch_her(&mut self, at: Vec2, says: &mut SaysOfCars) {
        if CarFreeStart::is_on_any(&self.before_it, at) {
            if self.asked == Asked::Nothing {
                says.waits_at = self.crosswalk;
            }
            self.asked = Asked::TheyCome;
            says.sends_by = Some(true);
        } else if CarFreeStart::is_on_any(&self.over_it, at) {
            says.sends_by = Some(false);
        } else if CarFreeStart::is_on_any(&self.where_one_waits, at) {
            if self.asked != Asked::OneWaits {
                self.asked = Asked::OneWaits;
                says.waits_at = self.crosswalk;
            }
        } else if self.asked == Asked::TheyCome {
            self.asked = Asked::Nothing;
            says.sends_by = Some(false);
        }
    }
}

#[derive(Clone, Debug)]
pub struct CarFreeStart {
    route: Vec<Rect>,
    where_they_come_in: Vec<Rect>,
    block: f64,
    crossing: AtTheCrossing,
    is_holding: bool,
    is_over: bool,
}

impl CarFreeStart {
    pub fn for_route(route: &TutorialRoute, lattice: &StreetLattice) -> Self {
        let grid = lattice.grid();
        let segment_of =
            |street: &StreetId| Segment::new(lattice, street.junction, !street.runs_up);
        let ground_of = |street: &StreetId| grid.rect_of(segment_of(street).run_rect());
        let doorstep = route.doorstep_street();
        let streets = std::iter::once(&doorstep).chain(route.lesson_streets());
        let (up, across) = (lattice.up(), lattice.across());
        let crossing = AtTheCrossing {
            where_one_waits: Self::in_px(grid, &route.ground_where_a_car_waits_for_her()),
            before_it: Self::in_px(grid, &route.ground_before_the_crossing_with_cars()),
            over_it: Self::in_px(grid, &route.ground_over_the_crossing_with_cars()),
            crosswalk: route
                .street_crossed_with_cars()
                .map(|street| (street, route.arrives_at(&segment_of(&street)))),
            asked: Asked::Nothing,
        };
        Self::on(
            streets.map(ground_of).collect(),
            Self::in_px(grid, &route.ground_where_the_cars_come_in()),
            minf(
                up.start_px(1) - up.end_px(0),
                across.start_px(1) - across.end_px(0),
            ),
            crossing,
        )
    }
    fn in_px(grid: &TileGrid, tiles: &[CellRect]) -> Vec<Rect> {
        tiles.iter().map(|rect| grid.rect_of(*rect)).collect()
    }
    fn on(
        route: Vec<Rect>,
        where_they_come_in: Vec<Rect>,
        block: f64,
        crossing: AtTheCrossing,
    ) -> Self {
        Self {
            route,
            where_they_come_in,
            block,
            crossing,
            is_holding: false,
            is_over: false,
        }
    }
    /// The hold begins, before the day's crowd is made.
    pub fn hold_now(&mut self) -> SaysOfCars {
        let holds = !self.is_holding && !self.is_over;
        self.is_holding |= holds;
        SaysOfCars {
            holds,
            ..SaysOfCars::default()
        }
    }
    /// It is over once she is past the street of the second crossing, or a block off the route; until then that crossing
    /// shows her its cars.
    pub fn watch_her(&mut self, at: Vec2) -> SaysOfCars {
        if self.is_over {
            return SaysOfCars::default();
        }
        // One that is over before it held lets the cars in all the same: that is what stands in the end.
        let mut says = self.hold_now();
        if Self::is_on_any(&self.where_they_come_in, at)
            || self.distance_to_the_route(at) >= self.block
        {
            self.is_over = true;
            says.lets_in = true;
        } else {
            self.crossing.watch_her(at, &mut says);
        }
        says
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
