//! Where the engine that is called to a front stops for it.
//!
//! Replaces `RoadsToAFront.stops_for()` of `src/events/model/roads_to_a_front.gd`; whether a front is short of road is
//! `ports::is_short_of_road`, and the roads to a stop are `ports::roads_to_a_stop`.

use base::floats::clampf;
use base::{Cell, StreetSection, Vec2, VehicleFootprint, sort, tuning};
use facts::{CityNow, CrowdLanes, WorldMap};
use ports::{FrontStop, StopOnAWay, is_short_of_road};

const ENGINE: &str = "fire_truck";

/// What the engine keeps clear of a junction's box beside its own length, in px.
const CLEAR: f64 = tuning::TILE_SIZE as f64 * 0.25;

fn on_the_line(runs_up: bool, line: f64, along: f64) -> Vec2 {
    if runs_up {
        Vec2::new(line, along)
    } else {
        Vec2::new(along, line)
    }
}

/// The stop before the front, and for a front whose own road is cut short those where road ends near it, nearest first.
pub(crate) fn stops_for(city: CityNow<'_>, at: Vec2, within: f64, burning: Vec2) -> Vec<FrontStop> {
    let front = city.world_to_tile(at);
    let inward = city.map.sidewalk_inward(front);
    if inward == Cell::ZERO {
        return Vec::new();
    }
    let mut stops: Vec<FrontStop> = before(city, burning, front, inward.y == 0)
        .into_iter()
        .collect();
    if inward.y != 0 && is_short_of_road(city, front) {
        stops.extend(where_road_ends(city, at, front, within));
    }
    stops
}

fn before(city: CityNow<'_>, burning: Vec2, front: Cell, runs_up: bool) -> Option<FrontStop> {
    let lattice = city.map.lattice();
    let street = lattice.streets(runs_up);
    let index = street.index_at(i64::from(if runs_up { front.x } else { front.y }));
    let crossing = lattice.cross_streets(runs_up);
    let wanted = if runs_up { burning.y() } else { burning.x() };
    let reach = VehicleFootprint::of(ENGINE).half_length(runs_up) + CLEAR;
    let past = crossing.index_at_px(wanted);
    let is_over_a_box = wanted < crossing.end_px(past);
    let mut found: Option<(f64, Vec2)> = None;
    for one in [Some(past), is_over_a_box.then_some(past - 1)]
        .into_iter()
        .flatten()
    {
        let block = Vec2::new(
            crossing.end_px(one) + reach,
            crossing.start_px(one + 1) - reach,
        );
        let there = clampf(wanted, block.x(), block.y());
        let is_nearer =
            found.is_none_or(|(kept, _)| (there - wanted).abs() < (kept - wanted).abs());
        let tile = city.world_to_tile(on_the_line(runs_up, street.middle_px(index), there));
        let is_paved = city.in_bounds(tile) && !city.map.is_driveable_at(false, tile);
        if is_nearer && !is_paved {
            found = Some((there, block));
        }
    }
    let (along, block) = found?;
    let stop = |onward: f64| {
        let lane = CrowdLanes::road_lane(street, -onward);
        let line = CrowdLanes::lane_center(street, index, lane);
        let furthest = if onward > 0.0 { block.x() } else { block.y() };
        StopOnAWay {
            out: if runs_up {
                Vec2::new(0.0, onward)
            } else {
                Vec2::new(onward, 0.0)
            },
            at: on_the_line(runs_up, line, along),
            furthest: on_the_line(runs_up, line, furthest),
        }
    };
    Some(FrontStop(vec![stop(1.0), stop(-1.0)]))
}

/// The ends of road at the two junctions beside the front, on each arm that is no part of its own block.
fn where_road_ends(city: CityNow<'_>, at: Vec2, front: Cell, within: f64) -> Vec<FrontStop> {
    let lattice = city.map.lattice();
    let (up, across): (&StreetSection, &StreetSection) = (lattice.up(), lattice.across());
    let engine = VehicleFootprint::of(ENGINE);
    let own = across.index_at(i64::from(front.y));
    let west = up.index_at(i64::from(front.x));
    let reach_up = engine.half_length(true) + CLEAR;
    let reach_across = engine.half_length(false) + CLEAR;
    let mut ends: Vec<StopOnAWay> = Vec::new();
    let mut add = |place: Vec2, out: Vec2, reach: f64| {
        let is_road = |share: f64| {
            let tile = city.world_to_tile(place + out * reach * share);
            city.in_bounds(tile)
                && (city.map.is_carriageway(tile) || city.map.is_crossing(tile))
                && city.map.is_driveable_at(false, tile)
                && !city.today.is_closed(tile)
        };
        let is_near = city.map.ground_rule().reach().length(place - at) <= within;
        if is_near && [-0.9, 0.0, 1.0].into_iter().all(is_road) {
            ends.push(StopOnAWay {
                out,
                at: place,
                furthest: place,
            });
        }
    };
    for (side, crossing) in [(-1.0, west), (1.0, west + 1)] {
        for heading in [-1.0, 1.0] {
            let edge = if heading < 0.0 {
                across.start_px(own)
            } else {
                across.end_px(own)
            };
            let x = CrowdLanes::lane_center(up, crossing, CrowdLanes::road_lane(up, -heading));
            let place = Vec2::new(x, edge + heading * reach_up);
            add(place, Vec2::new(0.0, heading), reach_up);
        }
        let beyond = if side < 0.0 {
            up.start_px(crossing)
        } else {
            up.end_px(crossing)
        };
        let y = CrowdLanes::lane_center(across, own, CrowdLanes::road_lane(across, -side));
        let place = Vec2::new(beyond + side * reach_across, y);
        add(place, Vec2::new(side, 0.0), reach_across);
    }
    let ground = city.map.ground_rule().reach();
    sort::sort_custom(&mut ends, |one, other| {
        ground.length(one.at - at) < ground.length(other.at - at)
    });
    ends.into_iter().map(|end| FrontStop(vec![end])).collect()
}

#[cfg(test)]
mod tests;
