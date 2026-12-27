//! The way of a thing that comes by the road: down the lane beside her, or across the next box where her own street has
//! none for it, past her and on through the next junction, with its badge held up for wherever she walks meanwhile.
//!
//! Replaces the lanes of `src/events/simulation/event_director.gd`.

use super::clear_ways::{Clear, ClearWays, Sweep};
use super::down_her_line::{self, Lane};
use base::{Cell, Vec2, floats, tuning};
use facts::CrowdLanes;
use ports::{AroundHer, GoesOnBy, LegAsk, WhatStands, junction_boxes};
use rows::EventDef;
use std::rc::Rc;

#[cfg(test)]
mod tests;

const TILE: f64 = tuning::TILE_SIZE as f64;
/// How many tiles farther back a thing may set off where the arc of its corner does not fit from its place.
const SETS_OFF_BACK: i64 = 2;

/// One thing that is to come by the road, and what its way is judged by.
#[derive(Clone, Copy)]
pub(super) struct ByRoad<'a, 'b> {
    pub row: &'a Rc<EventDef>,
    pub clear: Clear<'a>,
    pub around: &'a AroundHer<'b>,
}

/// What one thing's ways have asked of the legs so far. One call asks a way at every half tile she could walk while the
/// badge is up, and many of those asks are the same one: nothing is laid meanwhile, and where she stands decides only the
/// order of a corner's turns ([`ports::LaysLegs`]), so each is asked once.
#[derive(Default)]
pub(super) struct Asked {
    /// From where, headed how, and her side of that street's middle, with the leg that goes on from there.
    next: Vec<(Vec2, Vec2, Side, Vec<Vec2>)>,
    /// From where, headed how and left by which way, with that leg.
    out: Vec<(Vec2, Vec2, Vec2, Vec<Vec2>)>,
    /// A path, with the leg its vehicle drives it as.
    driven: Vec<(Vec<Vec2>, Vec<Vec2>)>,
    /// A leg, with whether it may be sent down it.
    clear: Vec<(Vec<Vec2>, bool)>,
}

/// Which side of the middle of a street she is on.
type Side = Option<std::cmp::Ordering>;

fn is_vertical(way: Vec2) -> bool {
    way.y().abs() > way.x().abs()
}

/// The way of the row in the lane it is warned in, beside her or across the next box. Empty where there is none.
pub(super) fn beside_her(
    row: &Rc<EventDef>,
    at: Vec2,
    heading: Vec2,
    ways: &ClearWays,
    around: &AroundHer<'_>,
) -> Vec<Vec2> {
    let sweep = Sweep::round(at, &*around.on.plans);
    let by_road = ByRoad {
        row,
        clear: ways.among(&sweep),
        around,
    };
    by_road.in_the_lane_beside_her(at, heading)
}

/// The way of a row of the road that comes at her with no warning in its lane: against her walking.
pub(super) fn toward_her(
    row: &Rc<EventDef>,
    at: Vec2,
    heading: Vec2,
    ways: &ClearWays,
    around: &AroundHer<'_>,
) -> Vec<Vec2> {
    let by_road = ByRoad {
        row,
        clear: ways.among_all(),
        around,
    };
    let world = &*around.on.ground;
    let inward = world.sidewalk_inward(world.world_to_tile(at));
    if inward == Cell::ZERO {
        return Vec::new();
    }
    let along = Vec2::new(f64::from(inward.y), f64::from(inward.x));
    let component = heading.dot(along);
    let Some(index) = by_road.street_at(inward.x != 0, at) else {
        return Vec::new();
    };
    if floats::is_zero_approx(component) {
        return Vec::new();
    }
    let walking = along * floats::signf(component);
    by_road.down_the_lane(at, -walking, index, walking, &mut Asked::default())
}

impl ByRoad<'_, '_> {
    fn in_the_lane_beside_her(&self, at: Vec2, heading: Vec2) -> Vec<Vec2> {
        let world = &*self.around.on.ground;
        let tile = world.world_to_tile(at);
        let inward = world.sidewalk_inward(tile);
        let vertical = if inward == Cell::ZERO {
            let offsets = world.corridor_offsets(tile);
            if offsets.x < 0 || offsets.y < 0 {
                return Vec::new();
            }
            is_vertical(heading)
        } else {
            inward.x != 0
        };
        let Some(index) = self.street_at(vertical, at) else {
            return Vec::new();
        };
        let along = if vertical { Vec2::DOWN } else { Vec2::RIGHT };
        let component = heading.dot(along);
        let walking = if floats::is_zero_approx(component) {
            -along
        } else {
            along * floats::signf(component)
        };
        let asked = &mut Asked::default();
        let leg = self.down_the_lane(at, -walking, index, walking, asked);
        if leg.is_empty() {
            self.across_the_next_box(at, walking, asked)
        } else {
            leg
        }
    }

    /// Which street of those that run so `at` is in.
    fn street_at(&self, vertical: bool, at: Vec2) -> Option<i64> {
        let lattice = self.around.on.ground.city()?.map.lattice();
        let across = if vertical { at.x() } else { at.y() };
        let index = CrowdLanes::corridor_at(lattice.streets(vertical), across);
        (index >= 0).then_some(index)
    }

    /// Down a lane of the street she comes to next, where its box is in her view already.
    fn across_the_next_box(&self, at: Vec2, walking: Vec2, asked: &mut Asked) -> Vec<Vec2> {
        let Some(city) = self.around.on.ground.city() else {
            return Vec::new();
        };
        let vertical = is_vertical(walking);
        let (mine, way, half_view) = if vertical {
            (at.y(), walking.y(), tuning::VIEW_HALF_EXTENT.y())
        } else {
            (at.x(), walking.x(), tuning::VIEW_HALF_EXTENT.x())
        };
        let forward = way > 0.0;
        let crossing = city.map.lattice().cross_streets(vertical);
        let next = junction_boxes::past(crossing, mine, forward);
        let ahead = (junction_boxes::entry(crossing, next, forward) - mine)
            * if forward { 1.0 } else { -1.0 };
        if ahead > half_view {
            return Vec::new();
        }
        let across = if vertical { Vec2::RIGHT } else { Vec2::DOWN };
        [across, -across]
            .into_iter()
            .map(|going| self.down_the_lane(at, going, i64::from(next), walking, asked))
            .find(|leg| !leg.is_empty())
            .unwrap_or_default()
    }

    fn down_the_lane(
        &self,
        at: Vec2,
        going: Vec2,
        index: i64,
        walking: Vec2,
        asked: &mut Asked,
    ) -> Vec<Vec2> {
        let Some(city) = self.around.on.ground.city() else {
            return Vec::new();
        };
        let vertical = is_vertical(going);
        let street = city.map.lattice().streets(vertical);
        let way = if vertical { going.y() } else { going.x() };
        let middle = CrowdLanes::lane_center(street, index, CrowdLanes::road_lane(street, way));
        let (low, high) = down_her_line::lane_ends(&*self.around.on.ground, going);
        let lane = Lane {
            at: if vertical {
                Vec2::new(middle, at.y())
            } else {
                Vec2::new(at.x(), middle)
            },
            going,
            low,
            high,
        };
        let Some(place) = lane.place_for(self.row, at, self.around) else {
            return Vec::new();
        };
        if self.row.is_warned_in_its_lane()
            && !self.holds_while_its_badge_is_up(place, at, going, walking, asked)
        {
            return Vec::new();
        }
        self.leg(place, at, going, at, asked)
    }

    /// Whether it has a way from its lane wherever she is by the time its badge is over: every half tile up and down her
    /// walk, and up and down its own lane where it crosses her street. **The two ends are asked in turn**, the far end
    /// ahead of her first: one place without a way is enough, and on one walk they lie ahead of her, on another behind.
    fn holds_while_its_badge_is_up(
        &self,
        place: Vec2,
        at: Vec2,
        going: Vec2,
        walking: Vec2,
        asked: &mut Asked,
    ) -> bool {
        let reach = down_her_line::reach_during_the_badge(self.row);
        let mut ways = vec![walking];
        if floats::is_zero_approx(walking.dot(going)) {
            ways.push(going);
        }
        ways.into_iter().all(|way| {
            let furthest = if floats::is_zero_approx(way.dot(going)) {
                reach
            } else {
                reach + down_her_line::growth_during_the_badge(going)
            };
            let mut shifts = Vec::new();
            let mut shift = -furthest;
            while shift <= furthest {
                shifts.push(shift);
                shift += TILE * 0.5;
            }
            (0..shifts.len()).all(|turn| {
                let from_its_end = turn / 2;
                let index = if turn % 2 == 0 {
                    shifts.len() - 1 - from_its_end
                } else {
                    from_its_end
                };
                let by = way * shifts[index];
                let leg = self.leg(place + going * by.dot(going), at + by, going, at, asked);
                !leg.is_empty() && self.is_clear(&leg, asked)
            })
        })
    }

    fn is_clear(&self, leg: &[Vec2], asked: &mut Asked) -> bool {
        if let Some((_, known)) = asked.clear.iter().find(|(known, _)| known == leg) {
            return *known;
        }
        let is_clear = self.clear.to_send(leg, self.row, &*self.around.on.plans);
        asked.clear.push((leg.to_vec(), is_clear));
        is_clear
    }

    /// The way from its `place` in the lane past `her`, laid for where she stood as it was chosen. One that is warned of
    /// drives on through the next box; any other has to have a way on where this one ends.
    pub(super) fn leg(
        &self,
        place: Vec2,
        her: Vec2,
        going: Vec2,
        chosen_at: Vec2,
        asked: &mut Asked,
    ) -> Vec<Vec2> {
        let level = if is_vertical(going) {
            Vec2::new(place.x(), her.y())
        } else {
            Vec2::new(her.x(), place.y())
        };
        if self.row.is_warned_in_its_lane() {
            return if self.crosses_her_street(place, going, chosen_at) {
                self.round_the_corner(place, going, chosen_at, her, asked)
            } else {
                self.through_the_next_box(place, level, going, her, chosen_at, asked)
            };
        }
        let ends = down_her_line::lane_ends(&*self.around.on.ground, going);
        let far = past_her_by(level, going, place.distance_to(level), ends);
        if (far - level).dot(going) < 0.0 {
            return Vec::new();
        }
        let leg = self.driven(&[place, far], asked);
        if leg.is_empty() || self.next_leg(far, going, her, asked).is_empty() {
            return Vec::new();
        }
        leg
    }

    fn crosses_her_street(&self, place: Vec2, going: Vec2, chosen_at: Vec2) -> bool {
        let vertical = is_vertical(going);
        self.street_at(vertical, place) != self.street_at(vertical, chosen_at)
    }

    /// Up the street that crosses hers, round the corner on her side, and past her down her own.
    fn round_the_corner(
        &self,
        place: Vec2,
        going: Vec2,
        chosen_at: Vec2,
        her: Vec2,
        asked: &mut Asked,
    ) -> Vec<Vec2> {
        let Some(city) = self.around.on.ground.city() else {
            return Vec::new();
        };
        let vertical = is_vertical(going);
        let crossing = city.map.lattice().cross_streets(vertical);
        let (along, way) = if vertical {
            (chosen_at.y(), going.y())
        } else {
            (chosen_at.x(), going.x())
        };
        let Some(inside) = junction_boxes::holding(crossing, along) else {
            return Vec::new();
        };
        let edge = junction_boxes::short_of(crossing, inside, way > 0.0);
        let (short, toward) = if vertical {
            (
                Vec2::new(place.x(), edge),
                Vec2::new(floats::signf(chosen_at.x() - place.x()), 0.0),
            )
        } else {
            (
                Vec2::new(edge, place.y()),
                Vec2::new(0.0, floats::signf(chosen_at.y() - place.y())),
            )
        };
        let from = if (short - place).dot(going) < TILE {
            short - going * TILE
        } else {
            place
        };
        let turn = self.leg_out_by(short, going, her, toward, asked);
        let Some(turned) = turn.last().copied().filter(|_| turn.len() >= 2) else {
            return Vec::new();
        };
        let on = self.next_leg(turned, toward, her, asked);
        if on.len() < 2 {
            return Vec::new();
        }
        let mut laid = vec![from];
        laid.extend(turn);
        laid.extend(on.into_iter().skip(1));
        self.driven_and_going_on(&laid, her, asked)
    }

    fn through_the_next_box(
        &self,
        place: Vec2,
        level: Vec2,
        going: Vec2,
        her: Vec2,
        chosen_at: Vec2,
        asked: &mut Asked,
    ) -> Vec<Vec2> {
        if (level - place).dot(going) <= 0.0 {
            return Vec::new();
        }
        let short = self.short_of_her_box(level, going, chosen_at);
        let through = self.next_leg(short, going, her, asked);
        if through.len() < 2 {
            return Vec::new();
        }
        (0..=SETS_OFF_BACK)
            .map(|back| {
                let mut laid = vec![place - going * ((back * tuning::TILE_SIZE) as f64)];
                laid.extend(&through);
                self.driven_and_going_on(&laid, her, asked)
            })
            .find(|leg| !leg.is_empty())
            .unwrap_or_default()
    }

    /// Level with her, or short of the box she walked into since: its way through that box is laid from before it.
    fn short_of_her_box(&self, level: Vec2, going: Vec2, chosen_at: Vec2) -> Vec2 {
        let Some(city) = self.around.on.ground.city() else {
            return level;
        };
        let vertical = is_vertical(going);
        let crossing = city.map.lattice().cross_streets(vertical);
        let (way, stood, now) = if vertical {
            (going.y(), chosen_at.y(), level.y())
        } else {
            (going.x(), chosen_at.x(), level.x())
        };
        let forward = way > 0.0;
        let next = junction_boxes::ahead(crossing, stood, forward);
        let to_there = junction_boxes::entry(crossing, next, forward) - now;
        if to_there * if forward { 1.0 } else { -1.0 } > 0.0 {
            return level;
        }
        let short = junction_boxes::short_of(crossing, next, forward);
        if vertical {
            Vec2::new(level.x(), short)
        } else {
            Vec2::new(short, level.y())
        }
    }

    /// `laid` as its vehicle drives it, empty where it could not go on from its end.
    fn driven_and_going_on(&self, laid: &[Vec2], her: Vec2, asked: &mut Asked) -> Vec<Vec2> {
        let leg = self.driven(laid, asked);
        let [.., before, last] = leg[..] else {
            return Vec::new();
        };
        let leaving = (last - before).normalized();
        if self.next_leg(last, leaving, her, asked).is_empty() {
            return Vec::new();
        }
        leg
    }

    fn driven(&self, path: &[Vec2], asked: &mut Asked) -> Vec<Vec2> {
        if let Some((_, leg)) = asked.driven.iter().find(|(known, _)| known == path) {
            return leg.clone();
        }
        let leg = self.around.legs.driven(self.on(), self.row, path);
        asked.driven.push((path.to_vec(), leg.clone()));
        leg
    }

    fn next_leg(&self, at: Vec2, heading: Vec2, her: Vec2, asked: &mut Asked) -> Vec<Vec2> {
        let side = self.side_of_the_street(at, heading, her);
        let is_it = |(from, going, on, _): &&(Vec2, Vec2, Side, Vec<Vec2>)| {
            *from == at && *going == heading && *on == side
        };
        if let Some((.., leg)) = asked.next.iter().find(is_it) {
            return leg.clone();
        }
        let ask = self.ask_of(at, heading, her);
        let leg = self.around.legs.next_leg(self.on(), &self.clear, &ask);
        asked.next.push((at, heading, side, leg.clone()));
        leg
    }

    fn leg_out_by(
        &self,
        at: Vec2,
        heading: Vec2,
        her: Vec2,
        out: Vec2,
        asked: &mut Asked,
    ) -> Vec<Vec2> {
        let is_it = |(from, going, by, _): &&(Vec2, Vec2, Vec2, Vec<Vec2>)| {
            *from == at && *going == heading && *by == out
        };
        if let Some((.., leg)) = asked.out.iter().find(is_it) {
            return leg.clone();
        }
        let ask = self.ask_of(at, heading, her);
        let leg = self
            .around
            .legs
            .leg_out_by(self.on(), &self.clear, &ask, out);
        asked.out.push((at, heading, out, leg.clone()));
        leg
    }

    /// Her side of the middle of the street a leg from `at` starts along.
    fn side_of_the_street(&self, at: Vec2, heading: Vec2, her: Vec2) -> Side {
        let vertical = is_vertical(heading);
        let lattice = self.around.on.ground.city()?.map.lattice();
        let street = lattice.streets(vertical);
        let across = |place: Vec2| if vertical { place.x() } else { place.y() };
        let index = CrowdLanes::corridor_at(street, across(at));
        let middle = junction_boxes::center(street, i32::try_from(index).ok()?);
        across(her).partial_cmp(&middle)
    }

    fn on(&self) -> WhatStands<'_> {
        WhatStands {
            world: &*self.around.on.ground,
            plans: &*self.around.on.plans,
        }
    }

    fn ask_of(&self, at: Vec2, heading: Vec2, her: Vec2) -> LegAsk {
        LegAsk {
            row: self.row.clone(),
            rule: GoesOnBy::TheDaysRule,
            at,
            heading,
            her,
        }
    }
}

/// As far past her as it came to her, held inside the map.
fn past_her_by(level: Vec2, going: Vec2, by: f64, (low, high): (f64, f64)) -> Vec2 {
    let far = level + going * by;
    if is_vertical(going) {
        Vec2::new(far.x(), floats::clampf(far.y(), low, high))
    } else {
        Vec2::new(floats::clampf(far.x(), low, high), far.y())
    }
}
