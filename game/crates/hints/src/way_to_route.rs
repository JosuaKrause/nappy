//! Which way day 1's tutorial route lies from a tile off it, and how far.
//!
//! Replaces `src/player/hints/way_to_route.gd`.

use base::{Cell, Vec2};
use facts::{CityNow, Mover, WorldMap, ways::tutorial_route::TutorialRoute};

/// Where the field does not reach: no walk back.
pub(crate) const NO_WAY: i64 = -1;
const STEPS: [Cell; 4] = [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN];

/// **The walking distances in tiles from every tile to the route's ground**, one sweep of the city's flood begun
/// from every tile of the route, with today's closed and soft-sealed tiles shut. Both are written at dawn and never
/// during a walk, so the field cannot go stale. It is swept once a walk, when the walk is got ready or on its first
/// question, never at the moment she steps off the route.
#[derive(Clone, Debug, Default)]
pub(crate) struct WayToRoute {
    field: Option<Vec<i32>>,
}

impl WayToRoute {
    /// Starts a walk: the last walk's field is forgotten.
    pub(crate) fn begin_walk(&mut self) {
        self.field = None;
    }

    /// Sweeps the field now, so that the walk's first question finds it.
    pub(crate) fn sweep(&mut self, city: CityNow<'_>, route: &TutorialRoute) -> &[i32] {
        self.field.get_or_insert_with(|| {
            let shut = city.tiles_shut_to(Mover::CLOSED | Mover::SOFT_SEALS);
            let sources: Vec<Cell> = route.ground().iter().copied().collect();
            city.walk_field_from(&sources, &shut)
        })
    }

    /// How many tiles she walks from `tile` to the route's ground: 0 on it; through its nearest reached neighbor,
    /// one more, for a tile the sweep did not reach; below zero where there is no walk.
    pub(crate) fn steps_from(
        &mut self,
        city: CityNow<'_>,
        route: &TutorialRoute,
        tile: Cell,
    ) -> i64 {
        let field = self.sweep(city, route);
        if route.runs_over(tile) {
            return 0;
        }
        let here = city.map.distance_at(field, tile);
        if here >= 0 {
            return here;
        }
        let mut best = NO_WAY;
        for step in STEPS {
            let there = city.map.distance_at(field, tile + step);
            if there >= 0 && (best == NO_WAY || there + 1 < best) {
                best = there + 1;
            }
        }
        best
    }

    /// **The screen step from `tile` toward the route**, one step nearer by the field; zero on the route and where
    /// no walk back exists. On a street it runs along the street; elsewhere it is the step that keeps bringing her
    /// nearer for the most tiles in a row, of two equal the one more against `heading`; from a tile the sweep did
    /// not reach it is the step to its nearest reached neighbor.
    pub(crate) fn toward(
        &mut self,
        city: CityNow<'_>,
        route: &TutorialRoute,
        tile: Cell,
        heading: Vec2,
    ) -> Cell {
        let distance = self.steps_from(city, route, tile);
        if distance <= 0 {
            return Cell::ZERO;
        }
        let field = self.sweep(city, route);
        let lands_at = distance - 1;
        if city.map.distance_at(field, tile) < 0 {
            return best_of(city, field, &STEPS, tile, lands_at, heading, false);
        }
        let along = city.map.street_runs_along(tile);
        if along != Cell::ZERO {
            let step = best_of(
                city,
                field,
                &[along, -along],
                tile,
                lands_at,
                heading,
                false,
            );
            if step != Cell::ZERO {
                return step;
            }
        }
        best_of(city, field, &STEPS, tile, lands_at, heading, true)
    }
}

/// Of `steps`, those that land on a tile `lands_at` steps from the route: the one with the longest run of falling
/// distances when `by_run`, and of two equal the one more against `heading`.
fn best_of(
    city: CityNow<'_>,
    field: &[i32],
    steps: &[Cell],
    tile: Cell,
    lands_at: i64,
    heading: Vec2,
    by_run: bool,
) -> Cell {
    let mut best = Cell::ZERO;
    let mut best_run = 0;
    for &step in steps {
        if city.map.distance_at(field, tile + step) != lands_at {
            continue;
        }
        let run = if by_run {
            run_of(city, field, tile, step, lands_at)
        } else {
            1
        };
        if run > best_run
            || (run == best_run && step.to_vec2().dot(heading) < best.to_vec2().dot(heading))
        {
            best = step;
            best_run = run;
        }
    }
    best
}

/// How many tiles in a row along `step` from `tile` fall by one each, the first at `lands_at`.
fn run_of(city: CityNow<'_>, field: &[i32], tile: Cell, step: Cell, lands_at: i64) -> i64 {
    let mut run = 0;
    let mut at = tile + step;
    let mut expected = lands_at;
    while expected >= 0 && city.map.distance_at(field, at) == expected {
        run += 1;
        at += step;
        expected -= 1;
    }
    run
}

#[cfg(test)]
mod tests;
