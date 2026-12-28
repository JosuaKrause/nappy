//! The streets an authored scene closes itself: each held to what the day's own closures are held to, in the order the
//! scene lists them. Replaces what `RecipeCityBuilder._plan_closures()` asks of `src/routes/closure_planner.gd`.

use super::DayToPlan;
use super::closures::{invariant_holds, shuffled_candidates};
use super::counts;
use base::{Cell, OrderedSet, Random, StreetId};
use facts::plan::placing::places_to_reach_today;
use facts::{CityNow, ClosureKind, RegionPlan, RoadClosure, WorldMap};
use rows::fixture::Kind as FixtureKind;

/// Why a street a scene pins stays open.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum NotClosed {
    /// More streets than the day closes; none of them is looked at.
    TooMany,
    /// The pin at this place of the list names no street.
    NoStreet(usize),
    /// No street the day may close: the home's, a way into calm ground, one of its routes', a region's boundary, the main
    /// road, or one the city has not.
    NotOffered(StreetId),
    /// A kind that does not come yet on the day.
    NotYet(ClosureKind),
    /// A fallen tree on a street that has none.
    NoTree,
    /// A crane where none has room.
    NoRoomForACrane(StreetId),
    /// It would cut off the calm or what the day needs. The streets after it are not looked at.
    CutsHerOff(StreetId),
}

/// The streets a scene closes, and what is wrong with those it may not.
#[derive(Clone, Debug, Default)]
pub struct PinnedClosures {
    pub closed: Vec<RoadClosure>,
    /// The pits its fallen trees leave empty; none where a street was refused for cutting her off.
    pub emptied: Vec<Cell>,
    pub refused: Vec<NotClosed>,
}

pub(super) fn pin(
    day: DayToPlan<'_>,
    city: CityNow<'_>,
    region: &RegionPlan,
    pins: &[(Option<StreetId>, ClosureKind)],
) -> PinnedClosures {
    let mut pinned = PinnedClosures::default();
    let number = day.spec.day_number();
    if pins.len() as i64 > counts::count_on(number, city.map.city_seed()) {
        pinned.refused.push(NotClosed::TooMany);
        return pinned;
    }
    let areas = city.calm_areas();
    let door = city.world_to_tile(city.map.doorstep_world_position());
    let home = city.map.street_network().segment_containing(door);
    let offered: Vec<StreetId> = home.map_or_else(Vec::new, |home| {
        // The order they are drawn in decides nothing here: a scene names its streets.
        let mut draws = Random::new(city.map.city_seed());
        let drawn = shuffled_candidates(city, home, &areas, day, region, &mut draws);
        drawn.iter().map(|segment| segment.key()).collect()
    });
    let grid = city.lattice_grid();
    let places = places_to_reach_today(city, number, Some(region));
    let mut shut: OrderedSet<StreetId> = OrderedSet::new();
    let mut emptied = Vec::new();
    for (at, &(key, kind)) in pins.iter().enumerate() {
        let Some(key) = key else {
            pinned.refused.push(NotClosed::NoStreet(at));
            continue;
        };
        let segment = city.map.street_network().by_key(key);
        let (Some(segment), true) = (segment, offered.contains(&key)) else {
            pinned.refused.push(NotClosed::NotOffered(key));
            continue;
        };
        if !RoadClosure::kinds_on(number).contains(&kind) {
            pinned.refused.push(NotClosed::NotYet(kind));
            continue;
        }
        if kind == ClosureKind::FallenTree {
            let middle = city.tile_rect_to_world(segment.tile_rect()).center();
            let trees = city.fixtures();
            let Some(pit) = trees.nearest(FixtureKind::StreetTree, key, middle) else {
                pinned.refused.push(NotClosed::NoTree);
                continue;
            };
            emptied.push(pit.tile());
        }
        if kind == ClosureKind::Crane && !RoadClosure::takes_a_crane(city.map, segment) {
            pinned.refused.push(NotClosed::NoRoomForACrane(key));
            continue;
        }
        shut.insert(key);
        if !invariant_holds(city, &grid, &areas, &shut, &places) {
            pinned.refused.push(NotClosed::CutsHerOff(key));
            return pinned;
        }
        pinned.closed.push(RoadClosure::of_a_street(kind, *segment));
    }
    pinned.emptied = emptied;
    pinned
}

#[cfg(test)]
mod tests;
