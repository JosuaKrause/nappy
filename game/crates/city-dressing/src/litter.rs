//! Litter on the sidewalks, the alleys and the squares, more on later days. Replaces `src/city/litter.gd`.

use base::hash::hash_text;
use base::tuning::degradation_for;
use base::{Cell, Json, Random, Rect, TileType, Vec2};
use facts::{ChalkMarks, CityNow, WorldMap};

/// The pictures of litter, the two drifts last.
pub(crate) const PICTURES: [&str; 10] = [
    "illustrated/garbage/litter_newspaper",
    "illustrated/garbage/litter_papers",
    "illustrated/garbage/litter_cup",
    "illustrated/garbage/litter_can",
    "illustrated/garbage/litter_bottle",
    "illustrated/garbage/litter_bag",
    "illustrated/garbage/litter_pizza_box",
    "illustrated/garbage/litter_apple",
    "illustrated/garbage/litter_drift_across",
    "illustrated/garbage/litter_drift_up",
];
const DRIFT_ACROSS: usize = 8;
const DRIFT_UP: usize = 9;
const LOOSE: i64 = 8;
const DRIFT_SHARE: f64 = 0.25;
const DRIFT_FROM_THE_EDGE: f64 = 5.0;
const DENSITY_SHARE: f64 = 0.05;
const JITTER: f64 = 8.0;
const WIDEST: f64 = 11.0;

/// Every piece of litter of this day: its picture, and where it lies. None hides a mark of `marks`, the day's own.
pub(crate) fn placed(city: CityNow<'_>, day: i64, marks: &ChalkMarks) -> Vec<(&'static str, Vec2)> {
    let mut found = Vec::new();
    let density = degradation_for(day) * DENSITY_SHARE;
    if density <= 0.0 {
        return found;
    }
    let size = city.size_in_tiles();
    for y in 0..size.y {
        for x in 0..size.x {
            let tile = Cell::new(x, y);
            if !matches!(
                city.tile_at(tile),
                TileType::Sidewalk | TileType::Alley | TileType::Square
            ) {
                continue;
            }
            let name = format!("litter:{}:{x}:{y}", city.map.city_seed());
            let mut draws = Random::new(hash_text(&name));
            if draws.randf() >= density {
                continue;
            }
            let mut picture = draws.randi_range(0, LOOSE - 1) as usize;
            let across = draws.randf_range(-JITTER, JITTER);
            let down = draws.randf_range(-JITTER, JITTER);
            let mut at = city.tile_to_world(tile) + Vec2::new(across, down);
            let edge = edge_beside(city, tile);
            if edge != Cell::ZERO && draws.randf() < DRIFT_SHARE {
                picture = if edge.x != 0 { DRIFT_UP } else { DRIFT_ACROSS };
                let reach =
                    city.grid().size_of(tile) * 0.5 - Vec2::new(1.0, 1.0) * DRIFT_FROM_THE_EDGE;
                at = city.tile_to_world(tile)
                    + Vec2::new(f64::from(edge.x), f64::from(edge.y)) * reach;
            }
            let around = Rect::at(at, Vec2::ZERO).grow(WIDEST);
            if !marks.is_hidden_by(around) {
                found.push((PICTURES[picture], at));
            }
        }
    }
    found
}

/// The side of the tile litter drifts against: the road behind it, or a building that is not below it.
fn edge_beside(city: CityNow<'_>, tile: Cell) -> Cell {
    let inward = city.map.sidewalk_inward(tile);
    if inward == Cell::ZERO {
        return inward;
    }
    if city.tile_at(tile - inward) == TileType::Road {
        return -inward;
    }
    if inward != Cell::DOWN && city.tile_at(tile + inward) == TileType::Building {
        inward
    } else {
        Cell::ZERO
    }
}

/// Where a thing of a scene's list stands: its `at`, `[x, y]` in world px.
pub(crate) fn place_of(listed: &Json) -> Option<Vec2> {
    let at = listed.get("at")?.as_list()?;
    Some(Vec2::new(at.first()?.as_f64()?, at.get(1)?.as_f64()?))
}

/// The litter a scene lists, in place of the day's own rolls: each piece named by the end of its picture's name
/// (`cup` for `illustrated/garbage/litter_cup`).
pub(crate) fn scene_litter(listed: &[Json]) -> Vec<(&'static str, Vec2)> {
    listed
        .iter()
        .filter_map(|piece| {
            let kind = piece.get("kind").and_then(Json::as_str)?;
            let picture = PICTURES
                .iter()
                .copied()
                .find(|name| name.strip_prefix("illustrated/garbage/litter_") == Some(kind))?;
            Some((picture, place_of(piece)?))
        })
        .collect()
}

#[cfg(test)]
mod tests;
