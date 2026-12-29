//! **The placement probe: how many of each row of the events a day places**, row by row, by view (on her route,
//! route-adjacent, off it) and by kind of ground, over many cities and every day. A measurement and no part of the
//! game: it is built for the tests alone, and `tools/game.sh placements` runs it and prints the lines
//! `tools/compare-placement-rows.py` compares two trees by. Replaces `tests/probes/placement_rows.gd`,
//! `placement_probe_day.gd` and `placement_roles.gd`.
//!
//! **Each day is planned as the game plans it**, and then every unit still undrawn is drawn as the walk draws one she
//! comes near ([`DawnsDraw::draw`], nearest the city's corner first), so that the whole city's day is counted. The
//! cities are [`BASE`] and on in steps of [`STEP`], at no progress of the resistance.
//!
//! **Each city is planned in a run of its own seed**, as in play, so that what is drawn in one city says nothing of the
//! next: on a seed shared by all, the events of every city come from one stream, and many cities measure little more
//! than one. The old probe draws from other streams, so a log of it and a log of this one are no two sides of a
//! comparison.

use crate::ground::GroundNow;
use crate::{City, Day, Made, run_of, words};
use base::{Cell, RunTrace, TileType, Vec2};
use facts::{CityNow, Corridor, EventPlan, Moves, RunState, WorldMap};
use finding_the_way::Navigator;
use ports::{DaysPlans, GroundAndPlans};
use rows::event_def::SpawnMode;
use rows::placement_density::PlacementView;
use std::collections::BTreeMap;
use std::rc::Rc;
use the_event_manager::WalkPlans;

pub(crate) const BASE: i64 = 90210;
pub(crate) const STEP: i64 = 31;

/// Day `day` of the city of `city_seed` as the game plans it, with the city and the run it is planned in.
fn planned(made: &Rc<Made>, day: i64, city_seed: i64) -> (City, RunState, Day) {
    let config = words::run_config(&format!("day={day}"));
    let mut trace = RunTrace::new();
    let mut city = City::of_a_seed(city_seed, &config, made, &mut trace).expect("a city");
    let mut run = run_of(city_seed, &config);
    let today = Day::plan(&mut city, &mut run, &config, made, None, &mut trace);
    (city, run, today)
}

/// What one day places, summed over the cities it was counted in.
#[derive(Debug, Default)]
pub(crate) struct DayCount {
    /// The rows that stand on a tile.
    placed: u32,
    /// The moments she is owed, which the director places as she walks.
    moments: u32,
    /// How many of the plans were drawn after dawn, by the units.
    drawn: u32,
    /// By the row's name and its view, 0 on her route, 1 route-adjacent, 2 off it.
    by_view: BTreeMap<(String, u8), u32>,
    /// By the row's name and its kind of ground.
    by_kind: BTreeMap<(String, &'static str), u32>,
}

impl DayCount {
    /// Counts day `day` of the city of `city_seed` into this.
    pub fn take(&mut self, made: &Rc<Made>, day: i64, city_seed: i64) {
        let (mut city, _, mut today) = planned(made, day, city_seed);
        let parts = today.planned.parts.take().expect("nothing lives yet");
        let (events, mut book, _, mut draw) = parts;
        // The day's list as the walk has it: the draw lays what it draws on it. A walk drawn before she sets off has
        // every unit among the dawn's rows already.
        let mut walks = WalkPlans::of_the_dawn(today.planned.plan().plans());
        let (mut moves, mut told) = (Moves::default(), Vec::new());
        let (mut cars_leave, mut heaps_moved) = (Vec::new(), false);
        let mut drawn = Vec::new();
        for unit in draw.undrawn_within(Vec2::ZERO, f64::INFINITY) {
            let mut ground = GroundNow {
                map: &city.map,
                today: &mut city.today,
                dressing: &mut city.dressing,
                cars_leave: &mut cars_leave,
                heaps_moved: &mut heaps_moved,
            };
            let mut on = GroundAndPlans {
                ground: &mut ground,
                ways: &Navigator,
                plans: &mut walks,
                moves: &mut moves,
                gates: today.planned.plan().gates(),
                told: &mut told,
            };
            drawn.extend(draw.draw(unit, &mut on, book.as_mut()));
        }
        self.drawn += drawn.len() as u32;
        let plans: Vec<&EventPlan> = events
            .placements()
            .iter()
            .chain(drawn.iter().map(|id| walks.plan(*id)))
            .collect();
        let corridor = today.streets.walk().corridor().expect("a day has routes");
        for plan in plans {
            let mode = plan.spawn_mode_on(day);
            let is_a_moment = matches!(mode, SpawnMode::AheadOfPlayer | SpawnMode::TowardPlayer)
                // A row the director sends ahead of her is a moment where the dawn left it unplaced.
                || (plan.is_sent_ahead() && !plan.is_placed());
            if is_a_moment {
                self.moments += 1;
            } else if plan.is_placed() {
                self.placed += 1;
                let now = city.now();
                let tile = now.world_to_tile(plan.placed_at());
                let view = view_of(now, corridor, tile);
                let row = plan.row_id();
                *self.by_view.entry((row.clone(), view)).or_default() += 1;
                *self.by_kind.entry((row, kind_of(now, tile))).or_default() += 1;
            }
        }
    }

    /// The lines of the log the comparer reads, for this day counted in `cities` cities.
    pub fn lines(&self, day: i64, cities: i64) -> Vec<String> {
        let mut lines = vec![format!(
            "RD {day} {cities} {} {}",
            self.placed, self.moments
        )];
        for ((row, view), count) in &self.by_view {
            lines.push(format!("RV {day} {row} {view} {count}"));
        }
        for ((row, kind), count) in &self.by_kind {
            lines.push(format!("RK {day} {row} {kind} {count}"));
        }
        lines
    }
}

/// The view a tile is in: its street's, or off the streets how far it lies from the routes.
fn view_of(city: CityNow<'_>, corridor: &Corridor, tile: Cell) -> u8 {
    let view = match city.map.street_network().segment_containing(tile) {
        Some(segment) => corridor.view_of(segment),
        None => match corridor.depth(tile) {
            0 => PlacementView::OnTheRoute,
            1 => PlacementView::RouteAdjacent,
            _ => PlacementView::OffTheRoute,
        },
    };
    match view {
        PlacementView::OnTheRoute => 0,
        PlacementView::RouteAdjacent => 1,
        PlacementView::OffTheRoute => 2,
    }
}

fn kind_of(city: CityNow<'_>, tile: Cell) -> &'static str {
    if city.map.lattice().junction_at(tile) != Cell::new(-1, -1) {
        return "junction";
    }
    match city.tile_at(tile) {
        TileType::Alley => "alley",
        TileType::Park | TileType::Square => "open",
        TileType::Road => "carriageway",
        TileType::Sidewalk => "sidewalk",
        _ => "other",
    }
}

#[cfg(test)]
mod tests;
