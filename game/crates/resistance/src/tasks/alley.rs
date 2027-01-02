//! The two ends of a chalk mark's alley. A mark stands one tile in from the street, in an alley that leads through or in
//! the passage to a courtyard; its guard stands on the line between them.

use base::{Cell, TileType, Vec2, floats::clampf};
use facts::{ChalkMarks, CityNow, WorldMap};

/// The ways out of a tile, in the order an alley's end is looked for.
const STEPS: [Cell; 4] = [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT];

/// The middles of the alley's end tiles, seen from the mark.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(super) struct Ends {
    pub(super) near: Vec2,
    pub(super) far: Vec2,
}

/// The ends of the alley the mark at `at` stands in, `None` where it stands in none: of an alley that leads through, or
/// the street's end of a passage and the courtyard's far side, straight on from it.
pub(super) fn ends_from(city: CityNow<'_>, marks: &ChalkMarks, at: Vec2) -> Option<Ends> {
    let tile = city.world_to_tile(at);
    through_alley(city, at, tile).or_else(|| past_a_passage(city, marks, tile))
}

/// The edges of the alley that leads through, along the line of the mark: its whole length, from the outer edge of one
/// end tile to that of the other. `None` in a passage to a courtyard.
pub(super) fn edges_of_a_through_alley(city: CityNow<'_>, at: Vec2) -> Option<Ends> {
    let ends = through_alley(city, at, city.world_to_tile(at))?;
    let axis = (ends.far - ends.near).normalized();
    let half = tile_along(city, ends.near, axis) * 0.5;
    Some(Ends {
        near: ends.near - axis * half,
        far: ends.far + axis * half,
    })
}

/// How far in from the middle of its mouth tile the mark at `at` stands, along `axis` from the near edge: at most a tile.
pub(super) fn depth_of_the_mark(city: CityNow<'_>, at: Vec2, near_edge: Vec2, axis: Vec2) -> f64 {
    let tile = tile_along(city, at, axis);
    clampf((at - near_edge).dot(axis) - tile * 0.5, 0.0, tile)
}

/// How long the tile at `at` is along `axis`, in px.
pub(super) fn tile_along(city: CityNow<'_>, at: Vec2, axis: Vec2) -> f64 {
    city.map
        .grid()
        .size_of(city.world_to_tile(at))
        .dot(axis)
        .abs()
}

fn through_alley(city: CityNow<'_>, at: Vec2, tile: Cell) -> Option<Ends> {
    let lot = city
        .map
        .alley_lots()
        .iter()
        .find(|lot| lot.has_cell(tile))?;
    let end = lot.position + lot.size;
    let (first, last) = if lot.size.y >= lot.size.x {
        (
            Cell::new(tile.x, lot.position.y),
            Cell::new(tile.x, end.y - 1),
        )
    } else {
        (
            Cell::new(lot.position.x, tile.y),
            Cell::new(end.x - 1, tile.y),
        )
    };
    let (first, last) = (city.tile_to_world(first), city.tile_to_world(last));
    Some(if at.distance_to(first) <= at.distance_to(last) {
        Ends {
            near: first,
            far: last,
        }
    } else {
        Ends {
            near: last,
            far: first,
        }
    })
}

fn past_a_passage(city: CityNow<'_>, marks: &ChalkMarks, tile: Cell) -> Option<Ends> {
    // **Straight on, and not the courtyard's farthest corner**: a passage is a tile wide, so whoever stands out of its
    // line and whoever reads the mark in it do not see each other.
    let far_side = |entrance: Cell, step: Cell| {
        let courts = city.map.courtyard_lots();
        let court = courts.iter().find(|court| court.has_cell(entrance))?;
        Some(city.tile_to_world(last_of(entrance, step, |tile| court.has_cell(tile))))
    };
    let is_alley = |tile| city.tile_at(tile) == TileType::Alley;
    match city.tile_at(tile) {
        // A passage of one tile has its mark on the courtyard's tile just past it.
        TileType::Courtyard => STEPS.iter().find_map(|&step| {
            let mouth = tile + step;
            if !marks.belongs_to(tile, mouth) {
                return None;
            }
            Some(Ends {
                near: city.tile_to_world(mouth),
                far: far_side(tile, Cell::new(-step.x, -step.y))?,
            })
        }),
        TileType::Alley => STEPS.iter().find_map(|&step| {
            let inner = last_of(tile, step, is_alley);
            if city.tile_at(inner + step) != TileType::Courtyard {
                return None;
            }
            let back = Cell::new(-step.x, -step.y);
            Some(Ends {
                near: city.tile_to_world(last_of(tile, back, is_alley)),
                far: far_side(inner + step, step)?,
            })
        }),
        _ => None,
    }
}

/// The last tile from `from` on, going by `step`, that is still `of_it`.
fn last_of(from: Cell, step: Cell, of_it: impl Fn(Cell) -> bool) -> Cell {
    let mut tile = from;
    while of_it(tile + step) {
        tile += step;
    }
    tile
}

#[cfg(test)]
mod tests;
