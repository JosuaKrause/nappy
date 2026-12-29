//! Where the city's loudspeaker masts stand. Replaces `src/events/model/mast_sites.gd`.

use base::floats::minf;
use base::{Cell, OrderedSet, TileType, Vec2, tuning};
use facts::map::street_network::StreetNetwork;
use facts::plan::placing::{MastSite, a_mast_may_stand};
use facts::{CityNow, WorldMap};
use rows::EventCatalogue;

/// How many tiles round a point ground for a foot is looked for.
const SNAP_RADIUS: i32 = 8;

/// **The run's masts, spread over the city**: the place farthest from her door first, then each time the one farthest from
/// all chosen. It draws nothing, and the same city gives the same masts under the same names; the run works them out once,
/// on the city as built, since a later day's ground could give others.
pub fn mast_sites_of(rows: &EventCatalogue, city: CityNow<'_>) -> Vec<MastSite> {
    let mut candidates = candidates(rows, city);
    let doorstep = city.map.doorstep_world_position();
    let mut chosen: Vec<Vec2> = Vec::new();
    while !candidates.is_empty() && (chosen.len() as i64) < tuning::MAST_COUNT {
        let mut best = 0;
        let mut best_far = -1.0;
        for (line, at) in candidates.iter().enumerate() {
            let far = if chosen.is_empty() {
                at.distance_to(doorstep)
            } else {
                let mut nearest = f64::INFINITY;
                for site in &chosen {
                    nearest = minf(nearest, at.distance_to(*site));
                }
                nearest
            };
            // The first of equals stays, so that no tie is left to a rounding.
            if far > best_far {
                best_far = far;
                best = line;
            }
        }
        chosen.push(candidates.remove(best));
    }
    let named = |(line, foot)| MastSite {
        id: format!("mast_{line}"),
        foot,
    };
    chosen.into_iter().enumerate().map(named).collect()
}

/// Every place a mast may stand at, each once: the corners of the junctions, the squares, then the main road.
fn candidates(rows: &EventCatalogue, city: CityNow<'_>) -> Vec<Vec2> {
    let Some(mast) = rows.mast() else {
        return Vec::new();
    };
    let doors = city.map.possible_door_points();
    let mut seen = OrderedSet::default();
    let mut found = junctions(city);
    found.extend(squares(city));
    found.extend(main_road(city));
    found.retain(|at| {
        let point = Cell::new(at.x().round() as i32, at.y().round() as i32);
        seen.insert(point) && a_mast_may_stand(&mast, *at, city, &doors)
    });
    found
}

/// The nearest sidewalk or square to `from`, ring by ring. A foot never stands on a road or a crossing.
fn ground_for_a_foot(city: CityNow<'_>, from: Vec2) -> Option<Vec2> {
    let origin = city.world_to_tile(from);
    let holds = |tile: Cell| {
        city.in_bounds(tile) && matches!(city.tile_at(tile), TileType::Sidewalk | TileType::Square)
    };
    for radius in 0..=SNAP_RADIUS {
        for down in -radius..=radius {
            for across in -radius..=radius {
                let tile = origin + Cell::new(across, down);
                if across.abs().max(down.abs()) == radius && holds(tile) {
                    return Some(city.tile_to_world(tile));
                }
            }
        }
    }
    None
}

/// The sidewalk at each of the four corners of every junction.
fn junctions(city: CityNow<'_>) -> Vec<Vec2> {
    let lattice = city.map.lattice();
    let count = StreetNetwork::junction_count();
    let past = lattice.box_size();
    let corners = [
        Cell::new(-1, -1),
        Cell::new(past.x, -1),
        Cell::new(-1, past.y),
        past,
    ];
    let mut found = Vec::new();
    for y in 0..count.y {
        for x in 0..count.x {
            let origin = lattice.box_origin(Cell::new(x, y));
            for corner in corners {
                found.extend(ground_for_a_foot(city, city.tile_to_world(origin + corner)));
            }
        }
    }
    found
}

fn squares(city: CityNow<'_>) -> Vec<Vec2> {
    let lots = city.map.square_lots().iter();
    lots.filter_map(|lot| ground_for_a_foot(city, city.tile_rect_to_world(*lot).center()))
        .collect()
}

/// One for each block along the main road, at the block's middle and so at no junction.
fn main_road(city: CityNow<'_>) -> Vec<Vec2> {
    let main_road = city.map.main_road_corridor();
    if main_road < 0 {
        return Vec::new();
    }
    let lattice = city.map.lattice();
    let up = lattice.up();
    let x = up.start_of(main_road) + up.width() / 2;
    let blocks = 0..i64::from(StreetNetwork::junction_count().y - 1);
    let at = |block| {
        let y = lattice.across().block_middle(block);
        let tile = Cell::new(x as i32, y as i32);
        ground_for_a_foot(city, city.tile_to_world(tile))
    };
    blocks.filter_map(at).collect()
}

#[cfg(test)]
mod tests;
