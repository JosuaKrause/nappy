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

/// Checks that say yes, but for the cities refused by the seed they were drawn from, each list for its own question, so
/// that no answer depends on what was asked before.
#[derive(Clone, Debug, Default)]
pub struct FakeChecks {
    pub without_routes: Vec<i64>,
    pub without_the_first_days_route: Vec<i64>,
    pub without_regions: Vec<i64>,
}

impl CityChecks for FakeChecks {
    fn has_the_runs_routes(&self, city: &CityMap) -> bool {
        !self.without_routes.contains(&city.city_seed())
    }
    fn has_the_first_days_route(&self, city: &CityMap) -> bool {
        !self
            .without_the_first_days_route
            .contains(&city.city_seed())
    }
    fn falls_into_regions(&self, city: &CityMap) -> bool {
        !self.without_regions.contains(&city.city_seed())
    }
}
