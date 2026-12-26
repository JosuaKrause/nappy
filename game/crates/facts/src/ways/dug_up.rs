//! The road of a closed street dug up, and how pieces are spread over a street.
//!
//! Replaces `src/routes/road_dug_up.gd`, `src/routes/street_spread.gd`.

use crate::below::*;
use base::{floats, sort};
use rows::street_filling::roadworks;

/// Where the road of a street closed for roadworks is dug up, wall to wall, and the ground that takes. Nobody walks
/// over a trench: its tiles are closed ground to everybody (`CityMap.close_streets()`), and its body stops her
/// (`City`). It is dug only where it is in nobody's way (`in_the_street()`). An alley or an archway may open on a
/// closed street between its two barriers, and whoever comes out of it walks there.
#[derive(Clone, Debug)]
pub struct RoadDugUp {
    filling: StreetFillingPicture,
    middle: Vec2,
    tiles: Vec<Cell>,
}

impl RoadDugUp {
    pub fn new(filling: StreetFillingPicture, at: Vec2, tiles_taken: &[Cell]) -> Self {
        Self {
            filling,
            middle: at,
            tiles: tiles_taken.to_vec(),
        }
    }

    /// The road of the street `closure` closes on `map` dug up, or none where every place for it is in somebody's
    /// way. `doors` is where the doors of the houses above a street running across are, in px across the screen: it
    /// keeps clear of them where it can.
    pub fn in_the_street(closure: &RoadClosure, map: &CityMap, doors: &[f64]) -> Option<RoadDugUp> {
        let street = closure.street()?;
        if map.is_a_precinct(street) {
            return None;
        }
        let filling = roadworks(closure.barrier_runs_across());
        let mut beside_a_door = None;
        for middle in places(closure, map) {
            let taken = tiles_under(&filling, middle, closure, map);
            if map
                .fixtures()
                .stand_on(filling.ground_at(middle), map.grid())
                || !is_in_nobodys_way(&taken, closure, map)
            {
                continue;
            }
            let dug_up = RoadDugUp::new(filling.clone(), middle, &taken);
            if !doors
                .iter()
                .any(|door| (door - middle.x()).abs() < CLEAR_OF_A_DOOR)
            {
                return Some(dug_up);
            }
            if beside_a_door.is_none() {
                beside_a_door = Some(dug_up);
            }
        }
        beside_a_door
    }

    /// What it is drawn from.
    pub fn filling(&self) -> StreetFillingPicture {
        self.filling.clone()
    }

    /// The middle of the street where it is dug up.
    pub fn middle(&self) -> Vec2 {
        self.middle
    }

    /// Every tile it takes.
    pub fn tiles(&self) -> &[Cell] {
        &self.tiles
    }
}

/// How far above the middle of the lower barrier the middle of a trench lies on a street running up, and how far
/// below the upper one's where it does not fit there: beside a barrier and not half way between the two, where
/// nobody before either would see it.
const FROM_THE_LOWER_BARRIER: f64 = 64.0;
const FROM_THE_UPPER_BARRIER: f64 = 100.0;
/// How far the middle of a trench on a street running across stays from the barrier to its left and to its right:
/// its sand and its gravel lie to its right.
const FROM_THE_LEFT_BARRIER: f64 = 90.0;
const FROM_THE_RIGHT_BARRIER: f64 = 170.0;
/// How far to either side of the middle of a trench a door of the house above it is kept out of, on a street
/// running across.
const CLEAR_OF_A_DOOR: f64 = 60.0;
/// How far apart the places tried on a street running across are.
const STEP: f64 = 8.0;
/// How much of a tile the trench may lie on and leave it open: a sliver at its rim, where nothing is dug.
const SLIVER: f64 = 4.0;

/// The places a trench may lie, the best first: on a street running up beside the lower barrier, then beside the
/// upper one; on one running across from the middle of the street outward.
fn places(closure: &RoadClosure, map: &CityMap) -> Vec<Vec2> {
    let mouths = closure.mouth_centers(map);
    if closure.barrier_runs_across() {
        return vec![
            mouths[1] - Vec2::new(0.0, FROM_THE_LOWER_BARRIER),
            mouths[0] + Vec2::new(0.0, FROM_THE_UPPER_BARRIER),
        ];
    }
    let middle = closure.cause_center(map);
    let from = mouths[0].x() + FROM_THE_LEFT_BARRIER;
    let to = mouths[1].x() - FROM_THE_RIGHT_BARRIER;
    let count = floats::ceili((to - from) / STEP) + 1;
    let mut found: Vec<Vec2> = (0..count)
        .map(|n| Vec2::new(floats::minf(from + n as f64 * STEP, to), middle.y()))
        .collect();
    // On a street of the game's own length no two places are as near the middle without being one. Streets of other
    // lengths have such pairs, and which of the two comes first is then the old sort's, which `sort_custom()` is and
    // the list's order is not.
    sort::sort_custom(&mut found, |one, other| {
        (one.x() - middle.x()).abs() < (other.x() - middle.x()).abs()
    });
    found
}

/// The tiles of the street under a trench at `middle`: whole rows of them, from wall to wall.
fn tiles_under(
    filling: &StreetFillingPicture,
    middle: Vec2,
    closure: &RoadClosure,
    map: &CityMap,
) -> Vec<Cell> {
    let ground = filling.ground_at(middle);
    let runs_across = closure.barrier_runs_across();
    closure
        .tiles(map)
        .into_iter()
        .filter(|tile| {
            let on = map.grid().rect_of(CellRect::at(*tile, Cell::ONE));
            let (from, to) = if runs_across {
                (
                    floats::maxf(on.position.y(), ground.position.y()),
                    floats::minf(on.end().y(), ground.end().y()),
                )
            } else {
                (
                    floats::maxf(on.position.x(), ground.position.x()),
                    floats::minf(on.end().x(), ground.end().x()),
                )
            };
            to - from > SLIVER
        })
        .collect()
}

/// Whether every opening on the street between its barriers, an alley, an archway or open ground beside it, is
/// clear of `taken` and to the same side of it.
fn is_in_nobodys_way(taken: &[Cell], closure: &RoadClosure, map: &CityMap) -> bool {
    let along = if closure.barrier_runs_across() {
        Cell::DOWN
    } else {
        Cell::RIGHT
    };
    let row_of = |tile: Cell| tile.x * along.x + tile.y * along.y;
    let rows: Vec<i32> = taken.iter().map(|tile| row_of(*tile)).collect();
    let mut before = false;
    let mut after = false;
    for tile in closure.tiles(map) {
        if !closure.opens_beside(tile, map) {
            continue;
        }
        let row = row_of(tile);
        if rows.contains(&row) {
            return false;
        }
        before = before || rows.iter().min().is_some_and(|least| row < *least);
        after = after || rows.iter().max().is_some_and(|most| row > *most);
    }
    !(before && after)
}

/// Whole vehicles one after the other across `world`, the most bodies reaching `half` either way that fit with none
/// over another, each touching the next and the row in the middle, so that what is left over, less than one body's
/// length, lies half at either wall. Shared out between them it would open a gap over the middle of a lane, which
/// the crowd's walkers read as a way through. One that does not fit is centered.
fn end_to_end(world: Rect, horizontal: bool, half: f64) -> Vec<Vec2> {
    let width = if horizontal {
        world.size.y()
    } else {
        world.size.x()
    };
    let copies = 1.max(floats::floori(width / (2.0 * half)));
    let offsets: Vec<f64> = (0..copies)
        .map(|i| width * 0.5 + (i as f64 - (copies - 1) as f64 * 0.5) * 2.0 * half)
        .collect();
    laid(world, horizontal, &offsets)
}

/// The fewest bodies of `radius_in` whose circles still touch across `world`, the outer two flush with the edges
/// and never past them, so that no body is drawn over the roofs beside the street; one wider than the street is
/// centered.
fn by_reach(world: Rect, horizontal: bool, radius_in: f64) -> Vec<Vec2> {
    let width = if horizontal {
        world.size.y()
    } else {
        world.size.x()
    };
    let radius = floats::maxf(1.0, radius_in);
    let copies = if 2.0 * radius >= width {
        1
    } else {
        floats::ceili(width / (2.0 * radius))
    };
    let offsets: Vec<f64> = if copies == 1 {
        vec![width * 0.5]
    } else {
        let spacing = (width - 2.0 * radius) / (copies - 1) as f64;
        (0..copies).map(|i| radius + spacing * i as f64).collect()
    };
    laid(world, horizontal, &offsets)
}

/// A body at each of `offsets` across `world`, at its middle along the street.
fn laid(world: Rect, horizontal: bool, offsets: &[f64]) -> Vec<Vec2> {
    if horizontal {
        let along = world.position.x() + world.size.x() * 0.5;
        offsets
            .iter()
            .map(|offset| Vec2::new(along, world.position.y() + offset))
            .collect()
    } else {
        let along = world.position.y() + world.size.y() * 0.5;
        offsets
            .iter()
            .map(|offset| Vec2::new(world.position.x() + offset, along))
            .collect()
    }
}

/// Where the bodies of what stands across a street stand, across the street's width and at the middle of the strip
/// it is stood on: a hard seal's bodies in a row from house to house (`of_a_row()`), and a region wall's and a
/// door's one body on each of the street's bands (`by_bands()`). Arithmetic only: it names no map and no row, and
/// `SealPlanner` and `RegionPlanner` ask it.
#[derive(Clone, Debug, PartialEq)]
pub struct StreetSpread {}

impl StreetSpread {
    /// The index in `by_bands()`'s answer of the body that stands on the road: the low sidewalk's first, the high
    /// one's last.
    pub const ROAD: i64 = 1;

    /// Where the bodies of a row of `body` stand across `world`: whole vehicles one after the other with none on
    /// top of the next (`_end_to_end()`), and any other body as close as its circles touch (`_by_reach()`).
    pub fn of_a_row(world: Rect, horizontal: bool, body: &BodySpec) -> Vec<Vec2> {
        if !body.loops_as().is_empty() {
            let size = if horizontal {
                world.size.y()
            } else {
                world.size.x()
            };
            return laid(world, horizontal, &[size * 0.5]);
        }
        let half = body.half_of_a_place_in_a_row(!horizontal);
        if half > 0.0 {
            end_to_end(world, horizontal, half)
        } else {
            by_reach(world, horizontal, body.obstructs_within())
        }
    }

    /// One body on the middle of each sidewalk and one on the middle of the road, the low sidewalk's first and the
    /// road's `ROAD`, whatever the street's width, asked of the street's section
    /// (`StreetSection.sidewalk_middle_px()`, `width_px()`) and not counted by a body's radius: what a region
    /// wall's and a door's three bodies are placed by.
    pub fn by_bands(world: Rect, horizontal: bool, street: &StreetSection) -> Vec<Vec2> {
        let offsets = [
            street.sidewalk_middle_px(0),
            street.width_px() * 0.5,
            street.sidewalk_middle_px(street.width() - 1),
        ];
        laid(world, horizontal, &offsets)
    }
}

#[cfg(test)]
mod tests;
