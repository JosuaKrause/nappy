//! **The seam "the generator's checks"**: what the city's maker asks about a half-made city before it keeps it.

use facts::CityMap;

/// Whether a city drawn so far has the routes and the regions every day needs. The maker asks after each draw and draws
/// again on a no, so what is answered decides which city a seed gives. The root puts it together from `routes` and
/// `closures-and-regions`; `city-making` is handed it. This is the one place where the generator needs those parts.
pub trait CityChecks {
    /// Whether the run's routes can be grown on it: the calm areas are reached by ways of their own.
    fn has_the_runs_routes(&self, city: &CityMap) -> bool;
    /// Whether the first day's route can be laid, with a second calm area in reach and its lessons' streets.
    fn has_the_first_days_route(&self, city: &CityMap) -> bool;
    /// Whether the city falls into its regions, each with a door that can be shut.
    fn falls_into_regions(&self, city: &CityMap) -> bool;
}

/// Checks that say yes, but for the cities refused by their place in the order they are asked about, as a maker that
/// has to draw again meets them.
#[derive(Clone, Debug, Default)]
pub struct FakeChecks {
    /// How many cities are refused before one is taken.
    pub refuses: std::cell::Cell<u32>,
}

impl CityChecks for FakeChecks {
    fn has_the_runs_routes(&self, _city: &CityMap) -> bool {
        let left = self.refuses.get();
        self.refuses.set(left.saturating_sub(1));
        left == 0
    }
    fn has_the_first_days_route(&self, _city: &CityMap) -> bool {
        true
    }
    fn falls_into_regions(&self, _city: &CityMap) -> bool {
        true
    }
}
