//! One city with all that stands in it, made once from its map.

use crate::{EdgeWalls, Made};
use atlas_and_ground::Ground;
use base::{Cell, Random, RunTrace, StreetLattice};
use city_dressing::{Dressing, WindowDeals};
use facts::{
    CityDraft, CityMap, CityNow, LessonWalk, RouteTree, Today, TrafficSignals, TutorialRoute,
};
use houses::Houses;
use paint::Overhangs;
use ports::CityChecks;
use routes::LaidWalks;
use rows::RunConfig;
use rows::day_spec::TutorialWalk;
use rows::tutorial_lessons::layout_for;
use shadows::HousesShade;
use std::rc::Rc;
use street_things::StreetThings;
use water_and_edge::Edge;

/// The city of a run. What of it changes by the day is changed by [`crate::Day`]; the map never does.
pub struct City {
    pub(crate) map: Rc<CityMap>,
    /// The ground of today: it lives as long as the city and is dawned again each day.
    pub(crate) today: Today,
    pub(crate) signals: TrafficSignals,
    pub(crate) houses: Houses,
    pub(crate) windows: WindowDeals,
    pub(crate) shades: HousesShade,
    pub(crate) things: StreetThings,
    pub(crate) dressing: Dressing,
    pub(crate) ground: Ground,
    pub(crate) edge: Edge,
    pub(crate) walls: EdgeWalls,
    /// What of the city's edge hangs over the street.
    pub(crate) overhangs: Overhangs,
}

/// What the maker asks of a half-made city, by the parts that know it.
struct Checks;

impl CityChecks for Checks {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        routes::routes_for_the_run(city)
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        // The maker wants to know of no lesson.
        routes::lesson_route(city, walk, &layout_for(TutorialWalk::None))
    }
    fn assign_regions(&self, city: &mut CityDraft, draws: &mut Random) {
        closures_and_regions::assign_regions(city, draws);
    }
}

impl City {
    /// The city of `seed`. The street trees and the crossings' lamps come last, since they are laid off the lessons' walks,
    /// which need the city's ground.
    pub fn of_a_seed(seed: i64, config: &RunConfig, made: &Made, trace: &mut RunTrace) -> Self {
        let lattice = StreetLattice::new(config.city_sizes(), Some(config.ground_rule()));
        let mut draft = city_making::generate(seed, &lattice, &Checks, trace);
        let walks = LaidWalks::on(draft.so_far());
        let fixtures = city_dressing::fixtures_for(draft.so_far(), &walks, &made.sizes);
        draft.lay_fixtures(fixtures);
        Self::on(draft.finish(), made)
    }

    /// A city the old game made, from the file it wrote of it: what a made one is held to.
    #[cfg(test)]
    pub(crate) fn of_a_file(text: &str, config: &RunConfig, made: &Made) -> Result<Self, String> {
        let file = base::Json::parse(text).map_err(|_| "the city is no JSON")?;
        let value = file.get("value").ok_or("the city's file holds none")?;
        let lattice = StreetLattice::new(config.city_sizes(), Some(config.ground_rule()));
        let map = CityMap::of_a_file(value, &lattice, config.ground_rule())
            .map_err(|not| format!("the city: {} {}", not.at, not.why))?;
        Ok(Self::on(map, made))
    }

    /// Everything that stands on a finished map.
    pub fn on(map: CityMap, made: &Made) -> Self {
        let map = Rc::new(map);
        let mut windows = WindowDeals::new();
        let whole = Rc::new(map.whole_city());
        let houses = Houses::put_up(&map, &whole, Rc::clone(&made.sizes), &mut windows);
        let has_ground = |tile: Cell| !map.is_void(tile);
        let shades = HousesShade::of(
            &houses.lots_in_the_light(),
            &houses.roofs(),
            &made.outlines,
            map.grid(),
            has_ground,
        );
        let signals = TrafficSignals::new(&map);
        let today = Today::new(&map);
        let edge = Edge::of(&map);
        let ground = Ground::new(CityNow {
            map: &map,
            today: &today,
        });
        Self {
            things: StreetThings::new(&map, &signals, &made.sizes, &made.pictures),
            overhangs: Overhangs {
                areas: made.edge.overhangs(&edge, &made.pictures),
            },
            dressing: Dressing::new(Rc::clone(&map), whole),
            walls: EdgeWalls::round(&map),
            today,
            signals,
            houses,
            windows,
            shades,
            ground,
            edge,
            map,
        }
    }

    pub fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
}
