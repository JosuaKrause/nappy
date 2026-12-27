//! The opening a pacing man's beat leaves is ground in its own right.
//!
//! Replaces `src/events/model/street_rules/pacing_opening_rule.gd`. A man walking up and down is waited for and not gone
//! round, so the ground he denies is what his beat never leaves free; nothing else may stand in the one end that is open.

use super::{Asked, Rule};
use crate::bands::{body_of, closes_the_run, lane_reach_of};
use facts::{CityNow, Corridor, EventPlan, Segment, WorldMap};
use std::rc::Rc;

pub(crate) struct PacingOpening(pub(crate) Option<Rc<Corridor>>);

/// The street of the routes that `plan` was put on.
fn route_street_under<'a>(
    city: CityNow<'a>,
    corridor: &Corridor,
    plan: &EventPlan,
) -> Option<&'a Segment> {
    let tile = city.world_to_tile(plan.placed_at());
    city.map
        .street_network()
        .segment_containing(tile)
        .filter(|street| corridor.depth(street.tile_rect().position) == 0)
}

impl Rule for PacingOpening {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let (city, plan) = (asked.city, &asked.candidate.plan);
        let Some(corridor) = self.0.as_deref() else {
            return true;
        };
        if !plan.counts_against_the_line() {
            return true;
        }
        let others = || {
            let reads = asked.among.reads.iter().map(|read| &read.plan);
            reads.filter(|other| other.counts_against_the_line())
        };
        let ground = |street: &Segment| city.tile_rect_to_world(street.tile_rect());
        let reach = lane_reach_of(plan.row());
        let mut streets: Vec<&Segment> = Vec::new();
        if plan.paces_a_beat() {
            streets.extend(route_street_under(city, corridor, plan));
        }
        for other in others().filter(|other| other.paces_a_beat()) {
            let theirs = route_street_under(city, corridor, other)
                .filter(|street| plan.reach_touches(ground(street), reach));
            streets.extend(theirs);
        }
        streets.sort_by_key(|street| (street.a().x, street.a().y, street.is_horizontal()));
        streets.dedup_by_key(|street| street.key());
        streets.into_iter().all(|street| {
            let mut standing = vec![plan];
            let near = |other: &&EventPlan| {
                other.reach_touches(ground(street), lane_reach_of(other.row()))
            };
            standing.extend(others().filter(near));
            let bodies: Vec<_> = standing
                .iter()
                .filter_map(|plan| body_of(city, plan))
                .collect();
            let (rect, horizontal) = (street.tile_rect(), street.is_horizontal());
            !closes_the_run(city, rect, horizontal, &standing, &bodies)
        })
    }
}

#[cfg(test)]
mod tests;
