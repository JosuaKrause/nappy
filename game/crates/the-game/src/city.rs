//! One city with all that stands in it, made once from its map.

use crate::cordon::CordonedPark;
use crate::papered::Papered;
use crate::tasks_ask::TasksAsk;
use crate::{EdgeWalls, Made};
use atlas_and_ground::Ground;
use base::{Cell, Random, RunTrace, StreetLattice};
use city_dressing::{Dressing, WindowDeals};
use dawn_phases::mast_sites_of;
use facts::plan::placing::MastSite;
use facts::{
    CityDraft, CityMap, CityNow, CityState, FallPlaces, LessonWalk, RouteTree, RunState, Today,
    TrafficSignals, TutorialRoute,
};
use houses::Houses;
use paint::Overhangs;
use park_people::ParkPeople;
use ports::{CityChecks, FrontOrder};
use routes::LaidWalks;
use rows::day_spec::TutorialWalk;
use rows::tutorial_lessons::layout_for;
use rows::{EventCatalogue, RunConfig};
use shadows::HousesShade;
use std::rc::Rc;
use street_things::StreetThings;
use the_event_manager::Blackout;
use water_and_edge::Edge;

/// The city of a run. What of it changes by the day is changed by [`crate::Day`]; the map never does.
pub struct City {
    pub(crate) map: Rc<CityMap>,
    /// Every row of the events, fitted to this city's streets.
    pub(crate) rows: Rc<EventCatalogue>,
    /// The ground of today: it lives as long as the city and is dawned again each day.
    pub(crate) today: Today,
    pub(crate) signals: TrafficSignals,
    pub(crate) houses: Houses,
    pub(crate) windows: WindowDeals,
    pub(crate) shades: HousesShade,
    pub(crate) things: StreetThings,
    pub(crate) park_people: ParkPeople,
    pub(crate) dressing: Dressing,
    pub(crate) papered: Papered,
    /// Where the run's loudspeaker masts stand, worked out on the city as it is built: a later day's ground could give
    /// others.
    pub(crate) mast_sites: Vec<MastSite>,
    /// The power, `None` before the first day. A day begun again finds the city as the day before left it, and lights it.
    pub(crate) blackout: Option<Blackout>,
    pub(crate) ground: Ground,
    pub(crate) edge: Edge,
    pub(crate) walls: EdgeWalls,
    /// What of the city's edge hangs over the street.
    pub(crate) overhangs: Overhangs,
    pub(crate) tasks_ask: TasksAsk,
    /// Day 12's park as the police close it.
    pub(crate) cordon: CordonedPark,
}

/// What the maker asks of a half-made city, by the parts that know it.
pub struct Checks;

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

/// What the roofs throw on the ground and on each other.
pub(crate) fn shades_of(houses: &Houses, map: &CityMap, made: &Made) -> HousesShade {
    let has_ground = |tile: Cell| !map.is_void(tile);
    HousesShade::of(
        &houses.lots_in_the_light(),
        &houses.roofs(),
        &made.outlines,
        map.grid(),
        has_ground,
    )
}

impl City {
    /// The city of `seed`.
    pub fn of_a_seed(
        seed: i64,
        config: &RunConfig,
        made: &Made,
        trace: &mut RunTrace,
    ) -> Result<Self, String> {
        Self::on(Self::laid(seed, config, made, trace).finish(), made)
    }

    /// Everything the seed says, for whoever lays more over it. The street trees and the crossings' lamps come last, since
    /// they are laid off the lessons' walks, which need the city's ground.
    pub(crate) fn laid(
        seed: i64,
        config: &RunConfig,
        made: &Made,
        trace: &mut RunTrace,
    ) -> CityDraft {
        let lattice = StreetLattice::new(config.city_sizes(), Some(config.ground_rule()));
        let mut draft = city_making::generate(seed, &lattice, &Checks, trace);
        let walks = LaidWalks::on(draft.so_far());
        let fixtures = city_dressing::fixtures_for(draft.so_far(), &walks, &made.sizes);
        draft.lay_fixtures(fixtures);
        draft
    }

    /// A city the old game made, from the file it wrote of it: what a made one is held to.
    #[cfg(test)]
    pub(crate) fn of_a_file(text: &str, config: &RunConfig, made: &Made) -> Result<Self, String> {
        let file = base::Json::parse(text).map_err(|_| "the city is no JSON")?;
        let value = file.get("value").ok_or("the city's file holds none")?;
        let lattice = StreetLattice::new(config.city_sizes(), Some(config.ground_rule()));
        let map = CityMap::of_a_file(value, &lattice, config.ground_rule())
            .map_err(|not| format!("the city: {} {}", not.at, not.why))?;
        Self::on(map, made)
    }

    /// Everything that stands on a finished map. Only the file of an authored scene can say of its houses what cannot be put
    /// up, and what is wrong with it is then the answer.
    pub fn on(map: CityMap, made: &Made) -> Result<Self, String> {
        let map = Rc::new(map);
        let mut windows = WindowDeals::new();
        let whole = Rc::new(map.whole_city());
        let houses = Houses::put_up(&map, &whole, Rc::clone(&made.sizes), &mut windows)
            .map_err(|why| format!("the houses of the scene: {}", why.join("; ")))?;
        let shades = shades_of(&houses, &map, made);
        let signals = TrafficSignals::new(&map);
        // The old game asks about its city as the generator painted it for the first day. The tiles here are laid so
        // already, but a new `Today` names no calm area until it has read the blocks' plans, and a mast kept out of none
        // would be heard in one.
        let mut today = Today::new(&map);
        today.recompute_calm(&map, &CityState::new());
        let timing = EventCatalogue::shipped_charger_timing();
        let rows = Rc::new(EventCatalogue::new(
            &timing,
            &Rc::new(map.lattice().clone()),
        ));
        let edge = Edge::of(&map);
        let ground = Ground::new(CityNow {
            map: &map,
            today: &today,
        });
        let dressing = Dressing::new(Rc::clone(&map), whole);
        Ok(Self {
            papered: Papered::of(&map, &today, &houses, &dressing),
            mast_sites: mast_sites_of(
                &rows,
                CityNow {
                    map: &map,
                    today: &today,
                },
            ),
            blackout: None,
            things: StreetThings::new(&map, &signals, &made.sizes, &made.pictures),
            park_people: ParkPeople::new(&made.pictures),
            overhangs: Overhangs {
                areas: made.edge.overhangs(&edge, &made.pictures),
            },
            tasks_ask: TasksAsk::new(),
            cordon: CordonedPark::default(),
            dressing,
            walls: EdgeWalls::round(&map),
            today,
            signals,
            houses,
            windows,
            shades,
            ground,
            edge,
            rows,
            map,
        })
    }

    /// Every house is whole again, and then those without a wall that lost one today. Each dawn shows them so, once what shuts
    /// its streets has let walls fall, on a day that has none too: yesterday's houses are open until then.
    pub(crate) fn show_the_fallen(
        &mut self,
        falls: &FallPlaces,
        run: &RunState,
        trace: &mut RunTrace,
    ) {
        let lost = falls.fallen().iter().copied().map(FrontOrder::LoseAWall);
        let orders: Vec<FrontOrder> = [FrontOrder::StandWhole].into_iter().chain(lost).collect();
        self.houses.carry_out(&orders, &self.map, run, trace);
    }

    /// Whether the lights burn.
    pub(crate) fn has_power(&self) -> bool {
        self.blackout.as_ref().is_none_or(Blackout::has_power)
    }

    pub fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
}

#[cfg(test)]
mod tests;
