//! The streets a house may burn on, and the streets kept open so that an engine can get there. Replaces the planning
//! half of `src/routes/fire_streets.gd`. It rolls nothing.

use super::DayToPlan;
use base::{Cell, CellRect, StreetId, TileType};
use facts::map::street_network::Segment;
use facts::{CityNow, FireStreets, RegionPlan, WorldMap};
use rows::EventCatalogue;

/// How many streets in a row are kept open for an engine, the one it burns on among them.
const IN_A_ROW: i32 = 3;

pub(super) fn plan(
    day: DayToPlan<'_>,
    rows: &EventCatalogue,
    city: CityNow<'_>,
    region: &RegionPlan,
) -> FireStreets {
    let mut streets = FireStreets::default();
    if !a_house_burns_on(rows, day.spec.day_number()) {
        return streets;
    }
    let refused: Vec<StreetId> = region
        .wall_segments()
        .iter()
        .chain(region.door_segments())
        .map(Segment::key)
        .collect();
    let map = city.map;
    let held: Vec<StreetId> = if day.spec.keeps_the_home_streets_clear() {
        map.street_network()
            .around_blocks(CellRect::at(map.home_block_coordinate(), Cell::ONE))
            .iter()
            .map(Segment::key)
            .collect()
    } else {
        Vec::new()
    };
    for &key in day.tree.streets_on_the_walk() {
        let Some(segment) = map.street_network().by_key(key) else {
            continue;
        };
        if segment.is_horizontal()
            && !held.contains(&key)
            && has_a_front_on_the_routes(city, day, segment)
        {
            keep_a_row_with(&mut streets, day, city, segment, &refused);
        }
    }
    streets
}

/// Whether a row of today's both burns a house front and calls a vehicle to it.
fn a_house_burns_on(rows: &EventCatalogue, day: i64) -> bool {
    rows.available_on(day, 0)
        .iter()
        .any(|row| row.burns_its_front() && !row.calls_in().is_empty())
}

/// Whether a house stands above the street where a route runs along it: a fire there is one she passes.
fn has_a_front_on_the_routes(city: CityNow<'_>, day: DayToPlan<'_>, segment: &Segment) -> bool {
    let rect = segment.tile_rect();
    (rect.position.x..rect.end().x).any(|x| {
        let tile = Cell::new(x, rect.position.y);
        let behind = tile + Cell::UP;
        city.in_bounds(behind)
            && city.tile_at(behind) == TileType::Building
            && day.tree.carries_a_route(tile)
    })
}

/// Keeps a row of streets through `segment` open: of the three ways it can lie along the row of blocks, the one that
/// shuts the fewest streets off the walk that were not already kept open.
fn keep_a_row_with(
    streets: &mut FireStreets,
    day: DayToPlan<'_>,
    city: CityNow<'_>,
    segment: &Segment,
    refused: &[StreetId],
) {
    let key = segment.key();
    let map = city.map;
    let mut best: Vec<StreetId> = Vec::new();
    let mut fewest = IN_A_ROW + 1;
    for before in [1, 0, 2] {
        let mut row = Vec::new();
        let mut more = 0;
        for x in (key.junction.x - before)..(key.junction.x - before + IN_A_ROW) {
            let at = StreetId {
                junction: Cell::new(x, key.junction.y),
                runs_up: key.runs_up,
            };
            let Some(street) = map.street_network().by_key(at) else {
                break;
            };
            if !map.has_street(at) || refused.contains(&at) || !carries_cars(city, street) {
                break;
            }
            row.push(at);
            if !streets.kept_open.has(&at) && !day.tree.walks_the_street(street) {
                more += 1;
            }
        }
        if row.len() == IN_A_ROW as usize && more < fewest {
            fewest = more;
            best = row;
        }
    }
    if best.is_empty() {
        return;
    }
    streets.may_burn.insert(key);
    for street in best {
        streets.kept_open.insert(street);
    }
}

/// Whether an engine can drive the street from one junction to the other.
fn carries_cars(city: CityNow<'_>, segment: &Segment) -> bool {
    let map = city.map;
    !map.is_a_precinct(segment)
        && [segment.a(), segment.b()]
            .into_iter()
            .all(|junction| map.is_driveable_at(false, map.lattice().box_rect(junction).center()))
}

#[cfg(test)]
mod tests;
