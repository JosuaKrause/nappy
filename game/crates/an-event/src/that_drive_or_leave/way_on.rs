//! The next leg of a route that is worked out as it goes, laid on the lanes.
//!
//! Replaces `src/events/simulation/way_on.gd`. A row of the road drives on from junction box to junction box: straight
//! through the next one where the street beyond is a through road, and else round the corner in it, the turn that leads
//! away from her first. A row on foot walks straight on. No draws: a leg is a function of where it stands, where she is
//! and the map. The old sweep cache only saved work and is not carried.

use base::floats::{ceili, roundi};
use base::{Cell, StreetKind, StreetSection, Vec2, VehicleFootprint, crowd_numbers, tuning};
use facts::{CrowdLanes, Mover, ThroughRoads, WorldMap};
use ports::{
    LaysLegs, LegAsk, MayGoOn, TurnAsk, TurnNow, Turns, WayFinder, WhatStands, junction_boxes,
    mover_for,
};
use rows::EventDef;
use std::rc::Rc;

/// The least a leg on foot may be, in tiles.
const LEAST_TILES: i64 = 2;
/// How many straight pieces a quarter turn is driven as; in four a car's nose stays on the road.
const TURN_PIECES: i32 = 4;
/// How far along its street a car takes to cross into the other lane and back, in px.
const SWERVE: f64 = tuning::TILE_SIZE as f64;
/// How finely the ground is asked along a leg off an axis, in px.
const ASKED_EVERY: f64 = tuning::TILE_SIZE as f64 * 0.5;

/// Lays the legs of the day. Made once a walk, over its through roads.
pub struct WayOn {
    roads: ThroughRoads,
    ways: Rc<dyn WayFinder>,
    turns: Rc<dyn Turns>,
}

/// One leg to lay, or one path to judge.
struct Asked<'a> {
    on: WhatStands<'a>,
    may: Option<(&'a dyn MayGoOn, &'a LegAsk)>,
    row: &'a Rc<EventDef>,
    her: Option<Vec2>,
}

impl Asked<'_> {
    fn may_take(&self, leg: &[Vec2]) -> bool {
        self.may
            .is_none_or(|(may, asked)| may.may_take(self.on, asked.rule, self.row, leg))
    }
}

/// The unit way `piece` runs along, zero where it runs along neither axis or is no length.
fn axis_of(piece: Vec2) -> Vec2 {
    let is_zero = |part: f64| part.abs() < 0.000_01;
    if is_zero(piece.x()) == is_zero(piece.y()) {
        Vec2::ZERO
    } else {
        piece.normalized()
    }
}

/// The way of four `heading` goes most.
fn way_of(heading: Vec2) -> Cell {
    if heading.y().abs() > heading.x().abs() {
        Cell::new(0, if heading.y() > 0.0 { 1 } else { -1 })
    } else {
        Cell::new(if heading.x() > 0.0 { 1 } else { -1 }, 0)
    }
}

fn as_place(cell: Cell) -> Vec2 {
    Vec2::new(f64::from(cell.x), f64::from(cell.y))
}

/// Whether a car may drive over `tile`: on the map, carriageway and no precinct's paving.
fn drives_over(world: &dyn WorldMap, tile: Cell) -> bool {
    world.in_bounds(tile)
        && world.is_carriageway(tile)
        && world.street_kind_at(true, tile) != StreetKind::Pedestrian
        && world.street_kind_at(false, tile) != StreetKind::Pedestrian
}

fn stands_on(world: &dyn WorldMap, tile: Cell, mover: Mover) -> bool {
    world.in_bounds(tile) && world.passable(tile, mover)
}

/// Whether a lane of a street that runs up or across is open at `tile`: no body in the street shuts it.
fn lane_is_open(world: &dyn WorldMap, vertical: bool, tile: Cell) -> bool {
    stands_on(world, tile, Mover::in_a_lane(vertical, 0))
}

/// The way from where a stretch at `from` driving `way` runs to the line of its street's other lane; zero where it runs
/// down no road.
fn to_the_other_lane(world: &dyn WorldMap, from: Vec2, way: Vec2) -> Vec2 {
    let Some(lattice) = world.lattice() else {
        return Vec2::ZERO;
    };
    let vertical = way.y() != 0.0;
    let street: &StreetSection = lattice.streets(vertical);
    let across = if vertical { from.x() } else { from.y() };
    let corridor = CrowdLanes::corridor_at(street, across);
    if corridor < 0 {
        return Vec2::ZERO;
    }
    let at = across - street.start_px(corridor);
    let lanes = street.road_lanes();
    let (Some(low), Some(high)) = (
        lanes.first().and_then(|&lane| street.lane(lane)),
        lanes.get(1).and_then(|&lane| street.lane(lane)),
    ) else {
        return Vec2::ZERO;
    };
    if !low.holds(at) && !high.holds(at) {
        return Vec2::ZERO;
    }
    let off = if low.holds(at) {
        high.line()
    } else {
        low.line()
    } - at;
    if vertical {
        Vec2::new(off, 0.0)
    } else {
        Vec2::new(0.0, off)
    }
}

/// Whether the lane `aside` from a stretch is carriageway the mover may stand on that no body shuts, from `low` to
/// `high` along it.
fn lane_free_beside(
    world: &dyn WorldMap,
    from: Vec2,
    way: Vec2,
    aside: Vec2,
    low: f64,
    high: f64,
    mover: Mover,
) -> bool {
    let mut along = low;
    while along <= high {
        let here = world.world_to_tile(from + way * along + aside);
        if !world.in_bounds(here)
            || !world.is_carriageway(here)
            || !world.passable(here, mover)
            || !lane_is_open(world, way.y() != 0.0, here)
        {
            return false;
        }
        along += ASKED_EVERY;
    }
    true
}

/// Where the straight stretch from `from` to `to` leaves its lane: for each run of its lane's tiles that stop the mover,
/// the distance to the run's near and far edge, in the 32 bits of a place, as x and y. A run is passed only where the stretch has a swerve of its own before
/// and after it and the other lane is free beside all three.
fn swerves_on(world: &dyn WorldMap, from: Vec2, to: Vec2, way: Vec2, mover: Mover) -> Vec<Vec2> {
    let vertical = way.y() != 0.0;
    let along = world.grid().axis(vertical);
    let step = Cell::new(roundi(way.x()) as i32, roundi(way.y()) as i32);
    let first = world.world_to_tile(from);
    let span = world.world_to_tile(to) - first;
    let tiles = (span.x * step.x + span.y * step.y).abs();
    let mut runs: Vec<Vec2> = Vec::new();
    for k in 0..=tiles {
        let here = first + Cell::new(step.x * k, step.y * k);
        if !world.in_bounds(here)
            || (world.passable(here, mover) && lane_is_open(world, vertical, here))
        {
            continue;
        }
        let middle = (world.tile_to_world(here) - from).dot(way);
        let half = along.size_of(i64::from(if vertical { here.y } else { here.x })) * 0.5;
        match runs.last_mut() {
            Some(last) if middle - half - last.y() < 2.0 * SWERVE => {
                *last = Vec2::new(last.x(), middle + half);
            }
            _ => runs.push(Vec2::new(middle - half, middle + half)),
        }
    }
    let length = from.distance_to(to);
    let aside = to_the_other_lane(world, from, way);
    runs.retain(|run| {
        let (near, far) = (run.x(), run.y());
        near - SWERVE >= 0.0
            && far + SWERVE <= length
            && aside != Vec2::ZERO
            && lane_free_beside(world, from, way, aside, near - SWERVE, far + SWERVE, mover)
    });
    runs
}

/// The path with each straight stretch of it taken round what stands in its lane by the street's other lane.
fn round_the_holes(world: &dyn WorldMap, row: &EventDef, path: &[Vec2]) -> Vec<Vec2> {
    let mover = mover_for(row);
    let mut out = vec![path[0]];
    let mut start = 0;
    while start < path.len() - 1 {
        let way = axis_of(path[start + 1] - path[start]);
        let mut end = start + 1;
        if way != Vec2::ZERO {
            while end < path.len() - 1 && axis_of(path[end + 1] - path[end]) == way {
                end += 1;
            }
            let from = path[start];
            let swerves = swerves_on(world, from, path[end], way, mover);
            let mut laid: Vec<(f64, Vec2)> = Vec::new();
            for &point in &path[start + 1..end] {
                let t = (point - from).dot(way);
                if !swerves
                    .iter()
                    .any(|run| t > run.x() - SWERVE && t < run.y() + SWERVE)
                {
                    laid.push((t, point));
                }
            }
            let aside = to_the_other_lane(world, from, way);
            for run in &swerves {
                let (near, far) = (run.x(), run.y());
                laid.push((near - SWERVE, from + way * (near - SWERVE)));
                laid.push((near, from + way * near + aside));
                laid.push((far, from + way * far + aside));
                laid.push((far + SWERVE, from + way * (far + SWERVE)));
            }
            base::sort::sort_custom(&mut laid, |a, b| a.0 < b.0);
            out.extend(laid.into_iter().map(|(_, point)| point));
        }
        out.push(path[end]);
        start = end;
    }
    out
}

impl WayOn {
    pub fn new(roads: ThroughRoads, ways: Rc<dyn WayFinder>, turns: Rc<dyn Turns>) -> Self {
        Self { roads, ways, turns }
    }

    /// Whether the row may drive every point of the path: carriageway, its lane open, and nothing that stops it.
    fn drives_clear(&self, world: &dyn WorldMap, row: &EventDef, path: &[Vec2]) -> bool {
        if path.len() < 2 {
            return false;
        }
        let mut asked = Cell::new(-1_000_000, -1_000_000);
        for leg in path.windows(2) {
            let piece = leg[1] - leg[0];
            if piece.x() == 0.0 || piece.y() == 0.0 {
                // Each tile from its first to its last, the last asked by the piece's own sum.
                let along_x = piece.y() == 0.0;
                let from = world.world_to_tile(leg[0]);
                let to = world.world_to_tile(leg[0] + piece);
                let (a, b, line) = if along_x {
                    (from.x, to.x, from.y)
                } else {
                    (from.y, to.y, from.x)
                };
                let tile = |index: i32| {
                    if along_x {
                        Cell::new(index, line)
                    } else {
                        Cell::new(line, index)
                    }
                };
                let mover = Mover::in_a_lane(!along_x, 0);
                if !(a.min(b)..=a.max(b)).all(|k| drives_over(world, tile(k)))
                    || !(a.min(b)..=a.max(b)).all(|k| stands_on(world, tile(k), mover))
                {
                    return false;
                }
                continue;
            }
            let asks = ceili(piece.length() / ASKED_EVERY).max(1);
            for k in 0..=asks {
                let tile = world.world_to_tile(leg[0] + piece * (k as f64 / asks as f64));
                if tile == asked {
                    continue;
                }
                asked = tile;
                if !drives_over(world, tile) {
                    return false;
                }
            }
        }
        self.ways.keeps_whole(world, path, mover_for(row))
    }

    /// The path as the row drives it, or empty where it may not.
    fn as_driven(&self, world: &dyn WorldMap, row: &EventDef, path: &[Vec2]) -> Vec<Vec2> {
        if path.len() < 2 {
            return Vec::new();
        }
        let swerved = round_the_holes(world, row, path);
        if self.drives_clear(world, row, &swerved) {
            swerved
        } else {
            Vec::new()
        }
    }

    /// The points from `at`, driving `way`, to where a car leaves the box by `out`. Empty where the turn would begin
    /// behind it.
    fn through(
        &self,
        world: &dyn WorldMap,
        at: Vec2,
        way: Cell,
        junction: Cell,
        out: Cell,
        ground: VehicleFootprint,
    ) -> Vec<Vec2> {
        let Some(lattice) = world.lattice() else {
            return Vec::new();
        };
        let vertical = way.y != 0;
        let out_vertical = out.y != 0;
        let edge = |runs_up: bool, toward: Cell| {
            junction_boxes::exit(
                lattice.cross_streets(runs_up),
                if runs_up { junction.y } else { junction.x },
                toward.x + toward.y > 0,
            )
        };
        if out == way {
            let edge = edge(vertical, way);
            let end = if vertical {
                Vec2::new(at.x(), edge)
            } else {
                Vec2::new(edge, at.y())
            };
            return vec![at, end];
        }
        let out_street = lattice.streets(out_vertical);
        let joins = CrowdLanes::road_lane(out_street, f64::from(out.x + out.y));
        let corridor = if out_vertical { junction.x } else { junction.y };
        let lane = CrowdLanes::lane_center(out_street, i64::from(corridor), joins);
        let Some(turn): Option<TurnNow> = self.turns.turn_into_an_arm(&TurnAsk {
            vehicle: ground,
            at,
            heading: as_place(way),
            junction,
            out,
        }) else {
            return Vec::new();
        };
        let direction = f64::from(way.x + way.y);
        let ahead_of = |place: Vec2| (place - at).dot(as_place(way));
        if crowd_numbers::is_for(&ground) {
            let round_it = self.turns.places_of_a_long_turn(&turn);
            let (Some(&first), Some(&last)) = (round_it.first(), round_it.last()) else {
                return Vec::new();
            };
            if ahead_of(first) < 0.0 {
                return Vec::new();
            }
            let mut leg = vec![at];
            leg.extend(round_it);
            let edge = edge(out_vertical, out);
            let leaves = if out_vertical {
                Vec2::new(last.x(), edge)
            } else {
                Vec2::new(edge, last.y())
            };
            if (leaves - last).dot(as_place(out)) > 0.0 {
                leg.push(leaves);
            }
            return leg;
        }
        let begins = if vertical {
            turn.entry.y()
        } else {
            turn.entry.x()
        };
        if (begins - if vertical { at.y() } else { at.x() }) * direction < 0.0 {
            return Vec::new();
        }
        let mut leg = vec![
            at,
            if vertical {
                Vec2::new(at.x(), begins)
            } else {
                Vec2::new(begins, at.y())
            },
        ];
        for i in 1..TURN_PIECES {
            let covered = turn.length * f64::from(i) / f64::from(TURN_PIECES);
            leg.push(self.turns.along(&turn, covered).0);
        }
        let ends = self.turns.along(&turn, turn.length).0;
        let edge_out = edge(out_vertical, out);
        // The arc's ends are written on the lanes' own lines, so the straights either side are straight to the digit.
        if out_vertical {
            leg.push(Vec2::new(lane, ends.y()));
            leg.push(Vec2::new(lane, edge_out));
        } else {
            leg.push(Vec2::new(ends.x(), lane));
            leg.push(Vec2::new(edge_out, lane));
        }
        leg
    }

    /// The leg of a row of the road. A way out is taken where the leg after it goes on too (`looks_on`), so a body put
    /// down across a street turns it at the box before; where none has, the first that drives clear.
    fn down_the_road(
        &self,
        asked: &Asked<'_>,
        at: Vec2,
        heading: Vec2,
        only: Option<Cell>,
        looks_on: bool,
    ) -> Vec<Vec2> {
        let world = asked.on.world;
        let Some(lattice) = world.lattice() else {
            return Vec::new();
        };
        let way = way_of(heading);
        let vertical = way.y != 0;
        let along = if vertical { at.y() } else { at.x() };
        let corridor = CrowdLanes::corridor_at(
            lattice.streets(vertical),
            if vertical { at.x() } else { at.y() },
        );
        if corridor < 0 {
            return Vec::new();
        }
        let corridor = corridor as i32;
        let forward = if vertical { way.y > 0 } else { way.x > 0 };
        let behind = junction_boxes::behind(lattice.cross_streets(vertical), along, forward);
        let from = if vertical {
            Cell::new(corridor, behind)
        } else {
            Cell::new(behind, corridor)
        };
        let junction = from + way;
        // Straight on first, then the two turns, the one that leads away from her first.
        let mut turns = [Cell::new(way.y, way.x), Cell::new(-way.y, -way.x)];
        if let Some(her) = asked.her {
            let center = Vec2::new(
                junction_boxes::center(lattice.streets(true), junction.x),
                junction_boxes::center(lattice.streets(false), junction.y),
            );
            if as_place(turns[0]).dot(her - center) > as_place(turns[1]).dot(her - center) {
                turns.reverse();
            }
        }
        let outs = match only {
            Some(only) => vec![only],
            None => vec![way, turns[0], turns[1]],
        };
        let mut dead_end = Vec::new();
        for out in outs {
            if !self.roads.goes_on(junction, out) {
                continue;
            }
            let path = self.through(world, at, way, junction, out, asked.row.turns_on());
            let leg = self.as_driven(world, asked.row, &path);
            if leg.is_empty() || !asked.may_take(&leg) {
                continue;
            }
            let goes_on = !looks_on
                || leg.last().is_some_and(|&end| {
                    !self
                        .down_the_road(asked, end, as_place(out), None, false)
                        .is_empty()
                });
            if goes_on {
                return leg;
            }
            if dead_end.is_empty() {
                dead_end = leg;
            }
        }
        dead_end
    }

    /// The leg of a row on foot: straight on down its street, at most a block and the box past it.
    fn on_foot(&self, asked: &Asked<'_>, at: Vec2, heading: Vec2) -> Vec<Vec2> {
        let world = asked.on.world;
        let Some(lattice) = world.lattice() else {
            return Vec::new();
        };
        let way = way_of(heading);
        let mover = mover_for(asked.row);
        let tile = world.world_to_tile(at);
        let along_y = way.y != 0;
        let mut tiles = 0;
        for step in 1..=lattice.cross_streets(along_y).period() {
            let next = tile + Cell::new(way.x * step as i32, way.y * step as i32);
            if !world.in_bounds(next) || !world.is_street(next) || !world.passable(next, mover) {
                break;
            }
            tiles = step;
        }
        if tiles < LEAST_TILES {
            return Vec::new();
        }
        let forward = i64::from(way.y + way.x);
        let grid = world.grid();
        let span = |count: i64| grid.span_from(at, along_y, forward * count).abs();
        let path = [at, at + as_place(way) * span(tiles)];
        let leg = self.ways.trim(world, &path, mover);
        if leg.len() < 2 || leg[0].distance_to(leg[1]) < span(LEAST_TILES) || !asked.may_take(&leg)
        {
            return Vec::new();
        }
        leg
    }
}

impl LaysLegs for WayOn {
    fn next_leg(&self, on: WhatStands<'_>, may: &dyn MayGoOn, ask: &LegAsk) -> Vec<Vec2> {
        let asked = Asked {
            on,
            may: Some((may, ask)),
            row: &ask.row,
            her: ask.her.is_finite().then_some(ask.her),
        };
        if ask.row.keeps_to_the_carriageway() {
            self.down_the_road(&asked, ask.at, ask.heading, None, true)
        } else {
            self.on_foot(&asked, ask.at, ask.heading)
        }
    }
    fn leg_out_by(
        &self,
        on: WhatStands<'_>,
        may: &dyn MayGoOn,
        ask: &LegAsk,
        out: Vec2,
    ) -> Vec<Vec2> {
        let asked = Asked {
            on,
            may: Some((may, ask)),
            row: &ask.row,
            her: ask.her.is_finite().then_some(ask.her),
        };
        let out = Cell::new(roundi(out.x()) as i32, roundi(out.y()) as i32);
        self.down_the_road(&asked, ask.at, ask.heading, Some(out), true)
    }
    fn driven(&self, on: WhatStands<'_>, row: &Rc<EventDef>, path: &[Vec2]) -> Vec<Vec2> {
        self.as_driven(on.world, row, path)
    }
}

#[cfg(test)]
mod tests;
