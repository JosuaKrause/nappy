//! The two edges of a flight of stairs, which are straight lines along its slope and not the corners of its tiles.
//!
//! A flight is two tiles wide on each row, but the corners of the solid tiles beside it lie on two lines 22.6 px apart, and
//! her body is 28 px across: between whole tiles she would walk down in a zigzag. So each solid tile beside a flight has
//! the part of it inside the flight's band cut off. Replaces the part of `src/interior/interior_map_plan.gd` under "the
//! flights".

use crate::layout::Layout;
use base::floats::signf;
use base::{Cell, OrderedSet, Vec2, tuning};
use facts::map::tiles::{InteriorTile, InteriorTileKind as Kind};

/// Half a band's width across the slope, in units of 22.6 px. At this width the middle of the landing tile beside a flight's
/// first tread is inside the band, so whoever presses from there walks down the whole flight without touching an edge.
const HALF_WIDTH: f64 = 1.125;

/// How far short of the landing the point of the wedge between two flights is cut off, in tiles: wherever she comes against
/// the wedge her middle is past the landing's edge, where the flight down has her.
const WEDGE_SHORT_OF_THE_LANDING: f64 =
    (tuning::PLAYER_BODY_RADIUS + 1.5) / tuning::TILE_SIZE as f64;

/// A tile's middle, from its corner, in tiles.
const HALF: Vec2 = Vec2::new(0.5, 0.5);

/// One flight.
#[derive(Clone, Debug)]
pub(crate) struct Band {
    /// Across the slope and up the screen: 1 or -1, and -1.
    normal: Vec2,
    /// Where its middle line lies along `normal`.
    center: f64,
    /// The solid tiles beside it.
    beside: OrderedSet<Cell>,
}

impl Band {
    /// The solid tiles beside it, which are the ones its edges cut.
    pub fn beside(&self) -> impl Iterator<Item = Cell> {
        self.beside.iter().copied()
    }
}

/// Every flight of the building. One is all the tiles of one slope that touch, by a corner too.
pub(crate) fn bands_of(plan: &Layout) -> Vec<Band> {
    let mut bands = Vec::new();
    let mut seen = OrderedSet::new();
    for (start, kind) in plan.floor.iter() {
        let slope = InteriorTile::flight_direction(*kind);
        if slope == 0 || seen.has(start) {
            continue;
        }
        let normal = Vec2::new(slope as f64, -1.0);
        let mut total = 0.0;
        let mut count = 0;
        let mut beside = OrderedSet::new();
        let mut open = vec![*start];
        seen.insert(*start);
        while let Some(tile) = open.pop() {
            total += normal.dot(tile.to_vec2() + HALF);
            count += 1;
            for next in around(tile) {
                if InteriorTile::flight_direction(plan.kind_at(next)) == slope {
                    if seen.insert(next) {
                        open.push(next);
                    }
                } else if !plan.is_walkable(next) {
                    beside.insert(next);
                }
            }
        }
        bands.push(Band {
            normal,
            center: total / f64::from(count),
            beside,
        });
    }
    bands
}

/// The eight tiles round `tile`, row by row.
fn around(tile: Cell) -> impl Iterator<Item = Cell> {
    (-1..=1)
        .flat_map(|dy| (-1..=1).map(move |dx| Cell::new(dx, dy)))
        .filter(|step| *step != Cell::ZERO)
        .map(move |step| tile + step)
}

/// What stays solid of `tile` beside a flight, in px round its middle; `None` where the whole tile does.
///
/// The wedge between two flights that meet at a landing loses its point too: against a point a press down and to the side
/// would hold her still beside the very stairs it is for.
pub(crate) fn cut_outline(plan: &Layout, bands: &[Band], tile: Cell) -> Option<Vec<Vec2>> {
    let corner = tile.to_vec2();
    let whole = vec![
        corner,
        corner + Vec2::new(1.0, 0.0),
        corner + Vec2::new(1.0, 1.0),
        corner + Vec2::new(0.0, 1.0),
    ];
    let mut outline = whole.clone();
    let mut is_beside_one = false;
    for band in bands.iter().filter(|band| band.beside.has(&tile)) {
        let side = signf(band.normal.dot(corner + HALF) - band.center);
        outline = beyond(
            &outline,
            band.normal * side,
            side * band.center + HALF_WIDTH,
        );
        is_beside_one = true;
    }
    if slope_down_from_the_wedge(plan, bands, tile) != 0 {
        let way = if plan.kind_at(tile + Cell::RIGHT) == Kind::StairwellFloor {
            1.0
        } else {
            -1.0
        };
        let face = f64::from(tile.x) + 0.5 + way * (0.5 - WEDGE_SHORT_OF_THE_LANDING);
        outline = beyond(&outline, Vec2::new(-way, 0.0), -way * face);
    }
    (is_beside_one && outline != whole).then(|| {
        outline
            .iter()
            .map(|point| (*point - corner - HALF) * tuning::TILE_SIZE as f64)
            .collect()
    })
}

/// The slope of the flight down where `tile` is the wedge between it and the flight that comes down to the same landing:
/// beside the landing, with a flight above it and one below. 0 for any other tile.
pub(crate) fn slope_down_from_the_wedge(plan: &Layout, bands: &[Band], tile: Cell) -> i64 {
    if ![Cell::RIGHT, Cell::LEFT]
        .iter()
        .any(|side| plan.kind_at(tile + *side) == Kind::StairwellFloor)
    {
        return 0;
    }
    let mut has_one_above = false;
    let mut below = 0;
    for band in bands.iter().filter(|band| band.beside.has(&tile)) {
        // The normal points up the screen, so a tile past the middle line lies above the flight.
        if band.normal.dot(tile.to_vec2() + HALF) > band.center {
            below = band.normal.x() as i64;
        } else {
            has_one_above = true;
        }
    }
    if has_one_above { below } else { 0 }
}

/// The part of an outline bent outward everywhere that lies at `limit` or more along `normal`.
fn beyond(outline: &[Vec2], normal: Vec2, limit: f64) -> Vec<Vec2> {
    let mut kept = Vec::new();
    for (index, a) in outline.iter().enumerate() {
        let b = outline[(index + 1) % outline.len()];
        let from = normal.dot(*a) - limit;
        let to = normal.dot(b) - limit;
        if from >= 0.0 {
            kept.push(*a);
        }
        if (from >= 0.0) != (to >= 0.0) {
            kept.push(a.lerp(b, from / (from - to)));
        }
    }
    kept
}

#[cfg(test)]
mod tests;
