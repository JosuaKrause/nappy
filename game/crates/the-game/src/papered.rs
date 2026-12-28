//! What hangs on the walls of the run's city, joined with the houses it hangs on: the posters, which each dawn pastes and
//! a crew goes on with, and the resistance's tags, whose places decide where a dawn hangs none.
//!
//! **It lives as long as the city**, since the places of the tags and of the large heaps are read once, off the city as it
//! is built; what hangs is the run's.

use crate::City;
use base::{Cell, RunTrace, TileType};
use city_dressing::GraffitiPlaces;
use facts::{CityMap, CityNow, RouteTree, RunState, Today};
use ports::{Fronts, InView, LiveEvents, Told};
use rows::DaySpec;
use the_event_manager::{AroundTheWalls, Pastes, PosterWalls};

/// How many tiles round a wall's own tile hold no alley where a tag may be: the chalk mark that tells a task stands in an
/// alley's mouth, and stays the one sign of the resistance there.
const CLEAR_OF_ALLEYS: i32 = 3;

/// The walls of one city.
pub(crate) struct Papered {
    posters: PosterWalls,
    /// The tiles before a wall that a tag may be sprayed on, in the houses' order.
    for_tags: Vec<Cell>,
    /// The seed of the run whose tags are laid, `None` before its first dawn.
    tags_of: Option<i64>,
}

impl Papered {
    /// Bare walls. `today` is the ground nothing of a day is on yet.
    pub fn of(
        map: &CityMap,
        today: &Today,
        houses: &dyn Fronts,
        dressing: &city_dressing::Dressing,
    ) -> Self {
        let mut posters = PosterWalls::default();
        posters.leave_bare(&dressing.before_a_large_heap(today, &houses.doorways()));
        let city = CityNow { map, today };
        let mut for_tags = Vec::new();
        for wall in houses.walls_to_paste_on() {
            let mut seen: Vec<Cell> = Vec::new();
            for place in wall.places {
                // Of two places before one wide tile the first counts.
                if seen.contains(&place.tile) {
                    continue;
                }
                seen.push(place.tile);
                if place.takes_a_sign && is_clear_of_alleys(city, place.tile + Cell::UP) {
                    for_tags.push(place.tile);
                }
            }
        }
        Self {
            posters,
            for_tags,
            tags_of: None,
        }
    }

    /// The tiles before a wall that a tag may be sprayed on, in the houses' order.
    #[cfg(test)]
    pub(crate) fn for_tags(&self) -> &[Cell] {
        &self.for_tags
    }

    /// Every tile a crew may stand on to paste today.
    pub fn tiles(&self) -> Vec<Cell> {
        self.posters.tiles().collect()
    }
}

fn is_clear_of_alleys(city: CityNow<'_>, wall: Cell) -> bool {
    let reach = -CLEAR_OF_ALLEYS..=CLEAR_OF_ALLEYS;
    reach.clone().all(|down| {
        reach
            .clone()
            .all(|across| city.tile_at(wall + Cell::new(across, down)) != TileType::Alley)
    })
}

impl City {
    /// The walls of a morning, once its streets are shut and its houses are what they are today: the tags are counted, and
    /// then the sheets are pasted by the streets she uses most.
    pub(crate) fn paper_the_walls(
        &mut self,
        spec: &DaySpec,
        routes: Option<&RouteTree>,
        run: &mut RunState,
        trace: &mut RunTrace,
    ) {
        let seed = run.header().run_seed();
        if self.papered.tags_of != Some(seed) {
            let mut draws = run.run_rng("graffiti");
            let home = self.map.home_tile();
            let places = GraffitiPlaces::of(&self.papered.for_tags, home, &mut draws);
            self.dressing.lay_the_tags(places);
            self.papered.tags_of = Some(seed);
        }
        self.dressing.count_the_tasks(run.resistance().progress());
        let pastes = if spec.pastes_the_posters() {
            Pastes::ThisMorning(routes)
        } else {
            Pastes::Nothing
        };
        let day = spec.day_number();
        self.at_the_walls(run, &mut Vec::new(), trace, |posters, around| {
            posters.begin_day(day, pastes, around);
        });
        let standing = self.dressing.standing();
        if standing > 0 {
            trace.note("scar", format!("{standing} tags of the resistance stand"));
        }
    }

    /// [`ports::StepPart::Posters`]: the crews she sees paste, and she tears down what she pushes against. True where a tear
    /// brings somebody after her.
    pub(crate) fn step_the_posters(
        &mut self,
        delta: f64,
        her: &ports::HerNow,
        (view, living): (&dyn InView, &dyn LiveEvents),
        run: &mut RunState,
        (told, trace): (&mut Vec<Told>, &mut RunTrace),
    ) -> bool {
        self.at_the_walls(run, told, trace, |posters, around| {
            posters.step(delta, her, view, living, around)
        })
    }

    fn at_the_walls<T>(
        &mut self,
        run: &mut RunState,
        told: &mut Vec<Told>,
        trace: &mut RunTrace,
        call: impl FnOnce(&mut PosterWalls, &mut AroundTheWalls<'_>) -> T,
    ) -> T {
        let mut around = AroundTheWalls {
            city: CityNow {
                map: &self.map,
                today: &self.today,
            },
            run,
            fronts: &mut self.houses,
            dressing: &self.dressing,
            told,
            trace,
        };
        call(&mut self.papered.posters, &mut around)
    }
}

#[cfg(test)]
mod tests;
