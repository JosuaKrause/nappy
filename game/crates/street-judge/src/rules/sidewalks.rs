//! The sidewalk a route is walked along keeps a free line with room for her, and no street of her routes has both its
//! sidewalks shut by bodies.
//!
//! Replaces `src/events/model/street_rules/route_sidewalk_rule.gd` and `one_sidewalk_open_rule.gd`.

use super::{Asked, Rule};
use crate::bands::{body_of, closes_a_sidewalk_band, closes_the_run, lane_reach_of};
use crate::reads::Read;
use base::{CellRect, OrderedMap, Rect, RectBuckets, tuning};
use facts::{
    BodyStance, CityNow, Corridor, EventPlan, Segment, ShutGround, WalkedSidewalk, WorldMap,
    ground_of,
};
use rows::PlacementView;
use std::rc::Rc;

/// The far side of a street answers a van, and nothing answers one on the side the route is drawn down. A row that paces is
/// none of this rule's: it takes its ground in time and not in width.
pub(crate) struct RouteSidewalk {
    corridor: Option<Rc<Corridor>>,
    cells: Option<RectBuckets>,
    /// The list the readings below are of.
    list: u64,
    /// The plans of it near a walked sidewalk, by the sidewalk's index.
    near: OrderedMap<usize, Vec<Rc<Read>>>,
}

impl RouteSidewalk {
    pub(crate) fn new(corridor: Option<Rc<Corridor>>) -> Self {
        let cells = corridor.as_deref().map(|corridor| {
            let grounds = corridor.walked_sidewalks().iter().map(|one| one.ground);
            RectBuckets::new(&grounds.collect::<Vec<_>>())
        });
        Self {
            corridor,
            cells,
            list: 0,
            near: OrderedMap::new(),
        }
    }
}

/// The walked sidewalks a plan counts against and reaches, by index, lowest first.
fn sidewalks_near(walked: &[WalkedSidewalk], cells: &RectBuckets, plan: &EventPlan) -> Vec<usize> {
    if plan.paces_a_beat() || !plan.counts_against_the_line() {
        return Vec::new();
    }
    let reach = lane_reach_of(plan.row());
    let mut found = cells.near(plan.reach_box(reach));
    found.retain(|index| plan.reach_touches(walked[*index].ground, reach));
    found
}

impl Rule for RouteSidewalk {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let (Some(corridor), Some(cells)) = (&self.corridor, &self.cells) else {
            return true;
        };
        if self.list != asked.among.list {
            self.list = asked.among.list;
            self.near.clear();
        }
        let walked = corridor.walked_sidewalks();
        let (city, plan) = (asked.city, &asked.candidate.plan);
        for index in sidewalks_near(walked, cells, plan) {
            let near = self.near.get_or_insert_with(index, || {
                let reaches = |read: &&Rc<Read>| {
                    read.sidewalks
                        .get_or_init(|| sidewalks_near(walked, cells, &read.plan))
                        .contains(&index)
                };
                asked.among.reads.iter().filter(reaches).cloned().collect()
            });
            let mut standing = vec![plan];
            standing.extend(near.iter().map(|read| &read.plan));
            let (band, horizontal) = (walked[index].tiles, !walked[index].street.runs_up);
            if closes_the_run(city, band, horizontal, &standing, &[]) {
                return false;
            }
            let bodies: Vec<_> = standing
                .iter()
                .filter_map(|plan| body_of(city, plan))
                .collect();
            if closes_a_sidewalk_band(city, band, horizontal, &bodies) {
                return false;
            }
        }
        true
    }
}

/// Asked of bodies and never of a cost: a pursuer counts against no line and yet stands as a body, so a pair of them would
/// shut a street with every line rule content. A street that something shuts already is left alone.
pub(crate) struct OneSidewalkOpen(pub(crate) Rc<Corridor>);

/// What a plan blocks the way with, where its body stands on its street.
fn blocks_with(city: CityNow<'_>, plan: &EventPlan) -> ShutGround {
    let at = BodyStance::of_plan(&city, plan).center();
    ground_of(&city, plan, at, plan.blocking_radius())
}

/// The streets of this city the ground a plan shuts reaches a tile of, with her own radius on it.
fn streets_reached_by<'a>(city: CityNow<'a>, plan: &EventPlan) -> Vec<&'a Segment> {
    let round = plan.shut_ground().bounds(tuning::PLAYER_BODY_RADIUS);
    let from = city.world_to_tile(round.position);
    let to = city.world_to_tile(round.end());
    let mut found: Vec<&Segment> = Vec::new();
    for tile in CellRect::at(from, to + base::Cell::ONE - from).cells() {
        let Some(street) = city.map.street_network().segment_containing(tile) else {
            continue;
        };
        if city.map.has_street(street.key()) && !found.iter().any(|one| one.key() == street.key()) {
            found.push(street);
        }
    }
    found
}

fn one_is_open(city: CityNow<'_>, street: &Segment, bodies: &[ShutGround]) -> bool {
    let horizontal = street.is_horizontal();
    city.map
        .lattice()
        .sidewalk_bands(street.tile_rect(), horizontal)
        .into_iter()
        .any(|band| !closes_a_sidewalk_band(city, band, horizontal, bodies))
}

impl Rule for OneSidewalkOpen {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let (city, plan) = (asked.city, &asked.candidate.plan);
        if !plan.obstructs() {
            return true;
        }
        let closes_the_last = |street: &Segment| {
            let ground: Rect = city.tile_rect_to_world(street.tile_rect());
            let mut bodies: Vec<ShutGround> = Vec::new();
            for read in &asked.among.reads {
                let blocks = read.blocks.get_or_init(|| {
                    read.plan.obstructs().then(|| {
                        let ground = blocks_with(city, &read.plan);
                        let round = Read::box_of(&ground);
                        (ground, round)
                    })
                });
                if let Some((body, round)) = blocks
                    && ground.touches(*round)
                {
                    bodies.push(body.clone());
                }
            }
            if !one_is_open(city, street, &bodies) {
                return false;
            }
            bodies.push(blocks_with(city, plan));
            !one_is_open(city, street, &bodies)
        };
        !streets_reached_by(city, plan)
            .into_iter()
            .filter(|street| self.0.view_of(street) == PlacementView::OnTheRoute)
            .any(closes_the_last)
    }
}

#[cfg(test)]
mod tests;
