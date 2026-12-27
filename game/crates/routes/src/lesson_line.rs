//! Which sidewalk of each lesson street she is meant to walk: the line.
//!
//! Replaces `_lay_the_line()` of `src/routes/tutorial_route.gd` and what it asks.

use base::{Cell, CellRect};
use facts::{CityMap, Segment};
use rows::tutorial_lessons::Layout;

/// What walking on the near side of a street that comes to the park of the day before costs: more than all the carriageways
/// a line may cross, so that the far side wins wherever it can be walked.
const NEAR_SIDE_COST: i64 = 10_000;

/// A lesson walk's streets as its line is laid on them.
#[derive(Clone)]
pub(crate) struct LineGround<'a> {
    pub map: &'a CityMap,
    pub home: &'a Segment,
    /// The lesson streets, and the junctions from the one where she leaves the doorstep's street to the last one's far end.
    pub streets: &'a [&'a Segment],
    pub junctions: &'a [Cell],
    pub layout: &'a Layout,
    /// The calm ground of the park of the day before; no area for none.
    pub remembered_park: CellRect,
    /// The cell of the park's edge the walk ends on; no area where the park does not touch the last junction.
    pub end_cell: CellRect,
}

impl LineGround<'_> {
    /// The side of each lesson street the line keeps to, chosen among every choice of sides, which for so few streets are
    /// a few dozen. It crosses over where a lesson takes the sidewalk she comes by, so that the obstacle stands before
    /// her and the line goes on across from it; it passes the park of the day before on the far side; and of what is
    /// left it crosses the fewest carriageways, the way to the end cell included. The first of equals.
    pub(crate) fn sides(&self) -> Vec<i64> {
        let count = self.streets.len();
        let mut best: Option<(i64, Vec<i64>)> = None;
        for choice in 0..1_u32 << count {
            let sides: Vec<i64> = (0..count)
                .map(|street| i64::from(choice >> street & 1))
                .collect();
            if let Some(cost) = self.cost_of(&sides)
                && best.as_ref().is_none_or(|(least, _)| cost < *least)
            {
                best = Some((cost, sides));
            }
        }
        best.map_or_else(|| vec![0; count], |(_, sides)| sides)
    }

    /// The corner of the last junction's box the end cell is at.
    fn end_corner(&self) -> Option<(Cell, Cell)> {
        let last = *self.junctions.last()?;
        if !self.end_cell.has_area() {
            return None;
        }
        let middle = self.map.lattice().box_middle(last);
        let at = self.end_cell.position;
        let corner = Cell::new(
            i32::from(f64::from(at.x) >= middle.x()),
            i32::from(f64::from(at.y) >= middle.y()),
        );
        Some((last, corner))
    }

    /// What a choice of `sides` costs; none where a street whose lesson takes the sidewalk she comes by is walked on it.
    fn cost_of(&self, sides: &[i64]) -> Option<i64> {
        let mut cost = 0;
        for (index, (street, side)) in self.streets.iter().zip(sides).enumerate() {
            let junction = self.junctions[index];
            let leaving = street.corner_at(*side, junction);
            let before = index.checked_sub(1);
            let arriving = match before {
                Some(before) => self.streets[before].corner_at(sides[before], junction),
                None => self
                    .home
                    .corner_at(self.map.side_of_the_door(self.home), junction),
            };
            if self.layout.is_crossed_onto(index as i64) {
                if side_at(street, arriving) == *side {
                    return None;
                }
                cost += self.crossings(junction, arriving, leaving);
            } else if before.is_none() {
                // Nothing tells which sidewalk of her own street she comes by.
                let from_either = [0, 1].map(|side| {
                    self.crossings(junction, self.home.corner_at(side, junction), leaving)
                });
                cost += from_either[0].min(from_either[1]);
            } else {
                cost += self.crossings(junction, arriving, leaving);
            }
            if self.far_side_of(index).is_some_and(|far| far != *side) {
                cost += NEAR_SIDE_COST;
            }
        }
        if let (Some((junction, end)), Some(street), Some(side)) =
            (self.end_corner(), self.streets.last(), sides.last())
        {
            cost += self.crossings(junction, street.corner_at(*side, junction), end);
        }
        Some(cost)
    }

    /// The side of a lesson street away from the park of the day before, where it comes to a junction beside that park.
    fn far_side_of(&self, index: usize) -> Option<i64> {
        let park = self.remembered_park;
        let arrives_at = self.map.lattice().box_rect(self.junctions[index + 1]);
        let round_the_park = self.map.lattice().with_the_streets_round(park);
        if !park.has_area() || !round_the_park.intersects(arrives_at) {
            return None;
        }
        let street = self.streets[index];
        let (park, middle) = (park.center(), street.tile_rect().center());
        let is_before_it = if street.is_horizontal() {
            park.y < middle.y
        } else {
            park.x < middle.x
        };
        Some(i64::from(is_before_it))
    }

    /// How many carriageways she crosses round the box of `junction` from the corner `from` to the corner `to`, the shorter way
    /// round.
    fn crossings(&self, junction: Cell, from: Cell, to: Cell) -> i64 {
        if from == to {
            return 0;
        }
        if from.y == to.y {
            let up_or_down = if from.y == 0 { Cell::UP } else { Cell::DOWN };
            return self.arm(junction, up_or_down);
        }
        if from.x == to.x {
            let to_a_side = if from.x == 0 { Cell::LEFT } else { Cell::RIGHT };
            return self.arm(junction, to_a_side);
        }
        [Cell::new(to.x, from.y), Cell::new(from.x, to.y)]
            .map(|over| self.crossings(junction, from, over) + self.crossings(junction, over, to))
            .into_iter()
            .fold(i64::MAX, i64::min)
    }

    /// One where the city has a street that leaves `junction` that way. Where it has none she walks on for nothing.
    fn arm(&self, junction: Cell, way: Cell) -> i64 {
        let found = self
            .map
            .street_network()
            .at_junction(junction)
            .into_iter()
            .find(|street| street.other_end(junction) - junction == way);
        i64::from(found.is_some_and(|street| self.map.has_street(street.key())))
    }
}

/// The side of `street` a corner of a box it meets is on.
fn side_at(street: &Segment, corner: Cell) -> i64 {
    i64::from(if street.is_horizontal() {
        corner.y
    } else {
        corner.x
    })
}

#[cfg(test)]
mod tests;
