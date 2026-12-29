//! The rules of one walk, asked together.
//!
//! Replaces `src/events/model/street_invalidation.gd` with the asks it takes steps of (`room_ask.gd`,
//! `route_piece_ask.gd`). **A step is one rule's whole answer**: a rule's flood is a few hundred tiles, so nothing is won by
//! stopping inside one.

use crate::line_ground::LineGround;
use crate::reads::{Read, Reads};
use crate::rules::{Asked, QuietGround, RouteLine, Rule, WayAcross, is_ground_off_the_street};
use base::{BlockerRole, Cell, Rect, TileType};
use facts::{CityNow, Corridor, EventPlan, WorldMap};
use ports::{RoomLeft, RoomOnTheStreet};
use rows::event_rules::{EVENT_SPACING_ANY, EVENT_SPACING_SAME, leaves_no_line_along_a_sidewalk};
use std::rc::Rc;

/// Every rule of a walk and what they have read. The rules are asked in the order they are held in, and the first that
/// refuses ends the question.
pub(crate) struct Judge {
    corridor: Option<Rc<Corridor>>,
    rules: Vec<Box<dyn Rule>>,
    lines: LineGround,
    reads: Reads,
    under_way: Option<UnderWay>,
}

/// A question some rules have answered and some have not.
struct UnderWay {
    candidate: Rc<Read>,
    role: BlockerRole,
    tile: Cell,
    list: u64,
    /// The next rule.
    at: usize,
}

const REFUSED_BY_THE_GROUND: RoomLeft = RoomLeft {
    room: f64::NEG_INFINITY,
    is_the_grounds: true,
};

impl Judge {
    pub(crate) fn new(corridor: Option<Rc<Corridor>>, rules: Vec<Box<dyn Rule>>) -> Self {
        Self {
            lines: LineGround::new(corridor.clone()),
            corridor,
            rules,
            reads: Reads::default(),
            under_way: None,
        }
    }

    /// Begins a question: the candidate with the role it takes. None where the ground refuses it before any rule: a man
    /// whose beat walls a sidewalk, on ground a route runs along.
    fn begin(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
    ) -> Option<UnderWay> {
        let is_a_wall = a_beat_walls_a_sidewalk(city, candidate);
        let is_on_a_route = || {
            let corridor = self.corridor.as_deref();
            corridor.is_some_and(|corridor| corridor.carries_a_route(tile))
        };
        if is_a_wall && is_on_a_route() {
            return None;
        }
        let mut judged = candidate.clone();
        judged.give_role(if is_a_wall { BlockerRole::Wall } else { role });
        Some(UnderWay {
            candidate: self.reads.read_anew(&judged),
            role,
            tile,
            list: self.reads.among().list,
            at: 0,
        })
    }

    /// Asks the next rule, and gives the answer once there is one.
    fn step(&mut self, city: CityNow<'_>, ask: &mut UnderWay) -> Option<RoomLeft> {
        if let Some(rule) = self.rules.get_mut(ask.at) {
            let mut asked = Asked {
                city,
                candidate: &ask.candidate,
                tile: ask.tile,
                among: self.reads.among(),
                lines: &mut self.lines,
            };
            if !rule.allows(&mut asked) {
                return Some(RoomLeft {
                    room: f64::NEG_INFINITY,
                    is_the_grounds: !rule.reads_the_plans(),
                });
            }
            ask.at += 1;
        }
        (ask.at >= self.rules.len()).then(|| RoomLeft {
            room: room_among(&ask.candidate, &self.reads.among().reads),
            is_the_grounds: false,
        })
    }
}

/// How much room a candidate no rule refused has among what the day has placed: endless where it meets every wish, none
/// where it stands inside something, and else how far it is from its like. What stands beside the rows is
/// [`crate::rules::SharedGround`]'s to ask.
fn room_among(candidate: &Read, among: &[Rc<Read>]) -> f64 {
    let plan = &candidate.plan;
    let own_field = if plan.keeps_its_field_clear() {
        plan.field_reach()
    } else {
        0.0
    };
    let spacing = EVENT_SPACING_ANY.max(EVENT_SPACING_SAME).max(own_field);
    let round = candidate.bounds();
    let mut nearest_like = f64::INFINITY;
    for read in among {
        if read.stands_beside_the_rows() || !read.may_matter_to(round, spacing) {
            continue;
        }
        let other = &read.plan;
        let gap = plan.gap_to(other);
        if gap < EVENT_SPACING_ANY
            || plan.shares_ground_with(other)
            || other.keeps_its_field_clear() && gap < other.field_reach()
        {
            return f64::NEG_INFINITY;
        }
        if other.is_the_same_row_as(plan) {
            nearest_like = nearest_like.min(gap);
        }
        if plan.keeps_its_field_clear() && gap < plan.field_reach() {
            return f64::NEG_INFINITY;
        }
    }
    if nearest_like >= EVENT_SPACING_SAME {
        f64::INFINITY
    } else {
        nearest_like
    }
}

/// Whether a man pacing here is a wall: his field leaves no line along a sidewalk, and his beat passes neither a crosswalk
/// nor an opening off the street she could leave by.
fn a_beat_walls_a_sidewalk(city: CityNow<'_>, plan: &EventPlan) -> bool {
    plan.paces_a_beat()
        && leaves_no_line_along_a_sidewalk(plan.row())
        && !a_beat_reaches_a_way_out(city, plan)
}

fn a_beat_reaches_a_way_out(city: CityNow<'_>, plan: &EventPlan) -> bool {
    let [first, .., last] = plan.walks() else {
        return false;
    };
    let from = city.world_to_tile(*first);
    let way = city.world_to_tile(*last) - from;
    let step = way.sign();
    (0..=way.x.abs().max(way.y.abs())).any(|count| {
        let at = from + step * count;
        city.map.lattice().junction_at(at) != Cell::new(-1, -1) || a_side_way_opens_off(city, at)
    })
}

/// Whether ground off the street opens off this sidewalk tile on its own side: two tiles deep, since one is a doorway.
fn a_side_way_opens_off(city: CityNow<'_>, tile: Cell) -> bool {
    let inward = city.map.sidewalk_inward(tile);
    if inward == Cell::ZERO {
        return false;
    }
    let mut at = tile;
    for _ in 0..city.map.lattice().sidewalk() {
        at += inward;
        if city.tile_at(at) != TileType::Sidewalk {
            break;
        }
    }
    is_ground_off_the_street(city, at) && is_ground_off_the_street(city, at + inward)
}

impl RoomOnTheStreet for Judge {
    fn room(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> RoomLeft {
        let Some(mut ask) = self.begin(city, candidate, role, tile) else {
            return REFUSED_BY_THE_GROUND;
        };
        // Whether the plans are the ones known is seen by going through them all, so it waits for a rule that reads them, or
        // for the last, behind which the room among them is measured: the ground alone refuses many a candidate.
        let mut are_the_plans_known = false;
        loop {
            let is_the_last = ask.at + 1 >= self.rules.len();
            if !are_the_plans_known && (is_the_last || self.rules[ask.at].reads_the_plans()) {
                self.reads.ask_among(Some(candidate), among);
                are_the_plans_known = true;
            }
            if let Some(left) = self.step(city, &mut ask) {
                return left;
            }
        }
    }

    fn go_on_with_room(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
        tile: Cell,
        among: &[&EventPlan],
    ) -> Option<RoomLeft> {
        self.reads.ask_among(Some(candidate), among);
        let list = self.reads.among().list;
        let is_the_same = |ask: &UnderWay| {
            let plan = &ask.candidate.plan;
            (ask.role, ask.tile, ask.list) == (role, tile, list)
                && Rc::ptr_eq(plan.row(), candidate.row())
                && plan.placed_at() == candidate.placed_at()
                && plan.walks() == candidate.walks()
                && plan.faces() == candidate.faces()
                && plan.version() == candidate.version()
        };
        let mut ask = match self.under_way.take().filter(is_the_same) {
            Some(ask) => ask,
            None => match self.begin(city, candidate, role, tile) {
                Some(ask) => ask,
                None => return Some(REFUSED_BY_THE_GROUND),
            },
        };
        let left = self.step(city, &mut ask);
        if left.is_none() {
            self.under_way = Some(ask);
        }
        left
    }

    fn role_it_takes(
        &self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        role: BlockerRole,
    ) -> BlockerRole {
        if a_beat_walls_a_sidewalk(city, candidate) {
            BlockerRole::Wall
        } else {
            role
        }
    }

    fn keeps_her_lines(
        &mut self,
        city: CityNow<'_>,
        candidate: &EventPlan,
        among: &[&EventPlan],
    ) -> bool {
        self.reads.ask_among(Some(candidate), among);
        let candidate = self.reads.read_anew(candidate);
        let mut asked = Asked {
            city,
            tile: city.world_to_tile(candidate.plan.placed_at()),
            candidate: &candidate,
            among: self.reads.among(),
            lines: &mut self.lines,
        };
        RouteLine.allows(&mut asked) && WayAcross.allows(&mut asked)
    }

    fn keep_quiet(&mut self, ground: &[Rect]) {
        self.under_way = None;
        self.rules.push(Box::new(QuietGround(ground.to_vec())));
    }

    fn round(&self, candidate: &EventPlan, among: &[&EventPlan]) -> Vec<usize> {
        let own_field = if candidate.keeps_its_field_clear() {
            candidate.field_reach()
        } else {
            0.0
        };
        let spacing = EVENT_SPACING_ANY.max(EVENT_SPACING_SAME).max(own_field);
        if candidate.is_placed() {
            ports::plans_near(candidate.bounds(), spacing, among)
        } else {
            (0..among.len()).collect()
        }
    }
}

#[cfg(test)]
mod tests;
