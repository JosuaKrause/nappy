//! No body and no cost stands on the ground a route runs along off the streets.
//!
//! Replaces `src/events/model/street_rules/route_ground_rule.gd`. With it a route cannot be closed, so nothing floods the
//! city to see whether one is.

use super::{Asked, Rule};
use base::{Cell, CellRect, Vec2};
use facts::{CityNow, Corridor, EventPlan, WorldMap};
use ports::StreetRule;
use std::rc::Rc;

pub(crate) struct RouteGround {
    corridor: Option<Rc<Corridor>>,
    /// For a judge the line rules do not ask: the route's tiles on the streets count too, and those of the street she
    /// starts on, which no route names since a door is not a route. The cost is not asked then.
    home_street: Option<CellRect>,
}

impl RouteGround {
    pub(crate) fn new(corridor: Option<Rc<Corridor>>, home_street: Option<CellRect>) -> Self {
        Self {
            corridor,
            home_street,
        }
    }

    fn lets(&self, city: CityNow<'_>, plan: &EventPlan) -> bool {
        let Some(corridor) = self.corridor.as_deref() else {
            return true;
        };
        let is_the_routes = |tile: &Cell| match self.home_street {
            Some(home) => {
                (corridor.carries_a_route(*tile) || home.has_cell(*tile)) && city.is_open(*tile)
            }
            None => corridor.carries_a_route(*tile) && is_ground_off_the_street(city, *tile),
        };
        let covered = || plan.shut_ground().tiles_within(city.map.grid(), 0.0);
        if plan.obstructs() && covered().iter().any(is_the_routes) {
            return false;
        }
        self.home_street.is_some()
            || !plan.counts_against_the_line()
            || !denies_a_route_off_the_streets(city, corridor, plan)
    }
}

/// Whether a row denies a tile a route runs along off the streets, at its line reach.
fn denies_a_route_off_the_streets(
    city: CityNow<'_>,
    corridor: &Corridor,
    plan: &EventPlan,
) -> bool {
    let reach = plan.line_reach();
    if reach <= 0.0 {
        return false;
    }
    let middle = if plan.walks_a_beat() {
        plan.walks()[0]
    } else {
        plan.placed_at()
    };
    let round = Vec2::new(reach, reach);
    let from = city.world_to_tile(middle - round);
    let to = city.world_to_tile(middle + round);
    CellRect::at(from, to + Cell::ONE - from)
        .cells()
        .any(|tile| {
            corridor.carries_a_route(tile)
                && is_ground_off_the_street(city, tile)
                && plan.denies(city.tile_to_world(tile), reach)
        })
}

/// Walkable today and no part of a street: a park, a square, an alley, a courtyard, a precinct's own ground.
pub(crate) fn is_ground_off_the_street(city: CityNow<'_>, tile: Cell) -> bool {
    city.is_open(tile) && !city.map.is_street(tile)
}

impl Rule for RouteGround {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        self.lets(asked.city, &asked.candidate.plan)
    }
}

impl StreetRule for RouteGround {
    fn allows(
        &self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        _tile: Cell,
        _among: &[&EventPlan],
    ) -> bool {
        self.lets(city, candidate)
    }
}

#[cfg(test)]
mod tests;
