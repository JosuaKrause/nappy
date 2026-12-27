//! A row's plan at a tile.
//!
//! Replaces `src/events/model/plan_builder.gd` for what is built; how a thing is turned stands in `facts::plan::placing`.

use base::floats::is_zero_approx;
use base::{Cell, Random, Vec2};
use facts::{CityNow, CrowdLanes, EventPlan, Mover, WorldMap, park_along};
use ports::{BuildAsk, BuildsPlans, mover_for};
use rows::{EventDef, event_def::Pavement, route_spec::Kind};

/// Builds plans on whatever city it is lent. It keeps nothing.
#[derive(Clone, Copy, Debug, Default)]
pub struct PlanBuilder;

impl BuildsPlans for PlanBuilder {
    fn build(&self, city: CityNow<'_>, asked: &BuildAsk, draws: &mut Random) -> Option<EventPlan> {
        let (row, tile) = (&asked.row, asked.tile);
        let at = city.tile_to_world(tile);
        if !row.moves() {
            let mut placed = EventPlan::new(row, at, &[]);
            if row.sidewalk_lane() == Pavement::AgainstTheBuilding {
                // It backs in, so it looks out of the wall it stands against.
                placed.face(-city.map.sidewalk_inward(tile).to_vec2());
            }
            park_along(&city, &mut placed);
            return Some(placed);
        }
        if row.route().kind() != Kind::AlongStreet {
            return Some(EventPlan::new(row, at, &[]));
        }
        let route = self.along_its_street(city, asked, draws)?;
        Some(EventPlan::new(row, at, &route))
    }

    fn room_along(&self, city: CityNow<'_>, tile: Cell, way: Cell) -> u32 {
        let margin = city.map.lattice().cross_streets(way.y != 0).period();
        let size = city.map.size_in_tiles();
        let room = if way.x > 0 {
            size.x - 1 - tile.x
        } else if way.x < 0 {
            tile.x
        } else if way.y > 0 {
            size.y - 1 - tile.y
        } else {
            tile.y
        };
        u32::try_from(i64::from(room) - margin).unwrap_or(0)
    }
}

impl PlanBuilder {
    /// A route down the street the tile is on, no longer than fits: short of whatever stops the row, of a street's end in
    /// a park and of the edge of the ground it is kept to; none where that leaves no way, or an end too near the city's
    /// edge. Which way is a draw where the whole route fits both ways, and only there.
    fn along_its_street(
        &self,
        city: CityNow<'_>,
        asked: &BuildAsk,
        draws: &mut Random,
    ) -> Option<[Vec2; 2]> {
        let (row, tile, map) = (&asked.row, asked.tile, city.map);
        let runs_up = map.corridor_offsets(tile).x >= 0;
        let forward = if runs_up {
            Cell::new(0, 1)
        } else {
            Cell::new(1, 0)
        };
        let most = row.route().tiles(runs_up);
        let room = |way: Cell| i64::from(self.room_along(city, tile, way));
        let (onward, back) = (room(forward), room(-forward));
        let goes_back = if back > onward && back >= most {
            true
        } else if onward >= most && back >= most {
            draws.randf() < 0.5
        } else {
            back > onward
        };
        let mut way = if goes_back { -forward } else { forward };
        // A car at its real size has no choice: it drives the way of the lane it stands in.
        let street = map.lattice().streets(runs_up);
        let lane = lane_it_drives_in(city, row, tile, runs_up);
        if let Some(lane) = lane {
            way = if CrowdLanes::road_direction(street, lane) > 0.0 {
                forward
            } else {
                -forward
            };
        }
        let mover = as_it_stops(mover_for(row), asked.passes_todays_bodies);
        let is_from_a_street = map.is_street(tile);
        let is_open = |next: Cell| {
            city.passable(next, mover)
                && (!is_from_a_street || map.is_street(next))
                && (!asked.within.has_area() || asked.within.has_cell(next))
        };
        let fits = most.min(room(way)) as i32;
        let length = (1..=fits)
            .find(|step| !is_open(tile + way * *step))
            .map_or(fits, |stopped| stopped - 1);
        if length <= 0 {
            return None;
        }
        let finish = tile + way * length;
        let edge = map.lattice().cross_streets(way.y != 0).period() as i32;
        let inner = map.size_in_tiles() - Cell::new(edge, edge);
        let ends_inside = if way.x != 0 {
            (edge..=inner.x).contains(&finish.x)
        } else {
            (edge..=inner.y).contains(&finish.y)
        };
        if !ends_inside {
            return None;
        }
        let mut ends = [city.tile_to_world(tile), city.tile_to_world(finish)];
        if let Some(lane) = lane {
            let across = if runs_up { ends[0].x() } else { ends[0].y() };
            let line =
                CrowdLanes::lane_center(street, CrowdLanes::corridor_at(street, across), lane);
            ends = ends.map(|at| {
                if runs_up {
                    Vec2::new(line, at.y())
                } else {
                    Vec2::new(at.x(), line)
                }
            });
        }
        Some(ends)
    }
}

/// The lane of the road a car at its real size stands in; none on the middle of a road of three, on a sidewalk and off the
/// streets, and for every other row.
fn lane_it_drives_in(city: CityNow<'_>, row: &EventDef, tile: Cell, runs_up: bool) -> Option<i64> {
    let offsets = city.map.corridor_offsets(tile);
    let offset = i64::from(if runs_up { offsets.x } else { offsets.y });
    let street = city.map.lattice().streets(runs_up);
    (row.drives_at_its_real_size() && street.road_lanes().contains(&offset)).then_some(offset)
}

/// What stops the row, today's bodies left out where the route goes through them.
fn as_it_stops(mover: Mover, passes_todays_bodies: bool) -> Mover {
    if !passes_todays_bodies || !mover.is_blocked_by(Mover::BODIES) {
        return mover;
    }
    let layers = mover.layers_blocked() & !Mover::BODIES;
    if is_zero_approx(mover.body_reach()) {
        Mover::of(layers)
    } else {
        Mover::new(layers, mover.body_reach())
    }
}

#[cfg(test)]
mod tests;
