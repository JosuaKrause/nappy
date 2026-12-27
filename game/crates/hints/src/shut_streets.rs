//! Which streets are shut to her today.
//!
//! Replaces `src/player/hints/shut_streets.gd`.

use base::{Cell, CellRect};
use facts::{CityNow, Mover, WorldMap};

/// **Whether the street `tile` is on is shut today**: both its sidewalks blocked, neither walkable from one end of
/// the street to the other by a figure on foot, or a seal that shuts it by its noise, free sidewalks
/// notwithstanding. False off a street (a junction box, an alley, open ground).
pub(crate) fn is_shut(city: CityNow<'_>, tile: Cell) -> bool {
    let Some(street) = city.map.street_network().segment_containing(tile) else {
        return false;
    };
    if !city.map.has_street(street.key()) {
        return false;
    }
    if city.today.held_streets().is_shut_by_noise(street.key()) {
        return true;
    }
    let horizontal = street.is_horizontal();
    !city
        .map
        .lattice()
        .sidewalk_bands(street.tile_rect(), horizontal)
        .into_iter()
        .any(|band| walks_through(city, band, horizontal))
}

/// **Whether a body standing on `tile` is a barrier that shuts its street**: the street is shut, and the body is a
/// soft seal's, or stands on a street held with a body across it. A cafe, a district door's hut and one of a pair
/// thinned to one body are none.
pub(crate) fn shuts_its_street(city: CityNow<'_>, tile: Cell) -> bool {
    (city.is_barred_at(tile) || city.today.soft_sealed_tiles().has(&tile)) && is_shut(city, tile)
}

/// Whether `band`, one sidewalk of a street, can be walked from its first row to its last without leaving it.
fn walks_through(city: CityNow<'_>, band: CellRect, horizontal: bool) -> bool {
    let mover = Mover::on_foot(0.0);
    let mut reached = Vec::new();
    for tile in city.map.rect_tiles(band) {
        let at_the_start = if horizontal {
            tile.x == band.position.x
        } else {
            tile.y == band.position.y
        };
        if at_the_start && city.passable(tile, mover) {
            reached.push(tile);
        }
    }
    let mut head = 0;
    while head < reached.len() {
        let here = reached[head];
        head += 1;
        let is_at_the_end = if horizontal {
            here.x == band.end().x - 1
        } else {
            here.y == band.end().y - 1
        };
        if is_at_the_end {
            return true;
        }
        for step in [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN] {
            let next = here + step;
            if band.has_cell(next) && !reached.contains(&next) && city.passable(next, mover) {
                reached.push(next);
            }
        }
    }
    false
}

#[cfg(test)]
mod tests;
