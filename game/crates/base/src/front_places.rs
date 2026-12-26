//! Replaces `src/city/front_places.gd`.

use crate::Vec2;
use crate::floats::is_equal_approx;
use crate::sort::sort_custom;

/// How far a front's foot may lie from a line and still stand on it, in px.
pub(crate) const SAME_LINE: f64 = 3.0;

/// **Places along the fronts of the houses that stand**, each by the point of its front's ground line below its
/// middle: the windows a dumpster's chute can hang from (`CityFronts::upper_windows()`), or the doors people go
/// in by (`CityFronts::house_doors()`). A house settles its windows and its door only once it stands, so its
/// front says them, and the seals of a day are handed them (`SealPlanner::plan_day()`). Empty where no house
/// stands.
#[derive(Clone, Debug, Default)]
pub struct FrontPlaces {
    feet: Vec<Vec2>,
}

impl FrontPlaces {
    /// Adds a place whose middle is over `foot`, a point of its front's ground line.
    pub fn add(&mut self, foot: Vec2) {
        self.feet.push(foot);
    }

    /// The world x of every place whose front stands on the line of `at` and whose middle is within `reach` px
    /// of it along that line, the nearest first and the western one of two as near.
    pub fn near(&self, at: Vec2, reach: f64) -> Vec<f64> {
        let from = |x: f64| (x - at.x()).abs();
        let feet = self.feet.iter();
        let mut found: Vec<f64> = feet
            .filter(|foot| (foot.y() - at.y()).abs() <= SAME_LINE && from(foot.x()) <= reach)
            .map(|foot| foot.x())
            .collect();
        sort_custom(&mut found, |a, b| {
            if is_equal_approx(from(*a), from(*b)) {
                a < b
            } else {
                from(*a) < from(*b)
            }
        });
        found
    }
}

#[cfg(test)]
mod tests;
