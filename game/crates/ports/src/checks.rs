//! **The seam "the generator's checks"**: what the city's maker asks of a half-made city before it goes on or keeps it.
//!
//! **What the maker gives back is a [`CityDraft`] and no finished city.** The street trees and the lamps of the crossings
//! come last, and they are `city-dressing`'s, which asks the lessons' routes for them. So the root finishes the city that
//! was accepted: it asks `city-dressing` with [`CityDraft::so_far`], lays what it answers with
//! ([`CityDraft::lay_fixtures`]) and calls [`CityDraft::finish`]. No check reads a fixture and none takes a draw from the
//! city's stream, so a seed gives the same city.

use base::{OrderedMap, Random, StreetId};
use facts::{CityDraft, CityNow, LessonWalk, RouteTree, TutorialRoute};

/// What of a city drawn so far only the parts of the routes and the regions can work out. The maker reads the answers as it
/// goes on, so they decide which city a seed gives. The root puts it together from `routes` and `closures-and-regions`;
/// `city-making` is handed it. This is the one place where the generator needs those parts.
///
/// **Values and no verdicts**: the maker places what stands in the streets for good off the tree itself, and the words for
/// why a city is refused are its own.
pub trait CityChecks {
    /// The run's reference tree: one way to every calm area the run will use, on this city with nothing shut. It is a
    /// witness, since what is placed off it cuts none of them off. Drawn from a stream of its own by the city's seed.
    /// Asked once for each city tried, before the first such thing is placed, and only where the city has a home street and calm ground.
    /// Replaces `RouteTree.for_the_run()`.
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree;
    /// The route of a lesson's walk as it lies on this city, `None` where a street or a park of it is missing or there is no
    /// doorstep. The maker asks it whether it reaches a second calm area. Replaces `TutorialRoute.on()` with no lessons.
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute>;
    /// Gives each junction its region and writes it, which regions have calm ground and where the walls' ends stand on the
    /// city ([`CityDraft::record_junction_regions`] and the two after it). Called once for each city tried, after what stands in the streets for
    /// good is placed. `draws` is the maker's stream for this alone, from which the first junction is drawn. Replaces
    /// `RegionPlanner.assign()`.
    fn assign_regions(&self, city: &mut CityDraft, draws: &mut Random);
}

/// Answers that a test sets: the same tree and the same route for every city, and regions written as they are given. A
/// question whose answer was not set fails.
#[derive(Clone, Debug, Default)]
pub struct FakeChecks {
    pub runs_routes: Option<RouteTree>,
    pub lesson_route: Option<TutorialRoute>,
    /// The region of each junction, whether each region has calm ground, and the walls' ends.
    pub regions: Vec<i32>,
    pub has_calm: Vec<bool>,
    pub wall_ends: OrderedMap<StreetId, bool>,
}

impl CityChecks for FakeChecks {
    fn runs_routes(&self, _city: CityNow<'_>) -> RouteTree {
        let tree = self.runs_routes.clone();
        tree.expect("this test asks for the run's routes and set none")
    }
    fn lesson_route(&self, _city: CityNow<'_>, _walk: &LessonWalk) -> Option<TutorialRoute> {
        self.lesson_route.clone()
    }
    fn assign_regions(&self, city: &mut CityDraft, _draws: &mut Random) {
        city.record_junction_regions(&self.regions);
        city.record_calm_regions(&self.has_calm);
        city.record_wall_ends(&self.wall_ends);
    }
}
