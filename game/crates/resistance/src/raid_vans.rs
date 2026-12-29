//! Where day 10's two riot vans stand across the street from her door, worked out from the city alone.
//!
//! Replaces `src/resistance/raid_vans.gd`.

use base::{Cell, TileType, Vec2};
use facts::{CityNow, EventPlan, WorldMap};
use rows::EventDef;
use std::rc::Rc;

/// How far along her street either van stands from her door, in tiles: far enough apart that the doorstep between them
/// is plainly open, near enough that both are at her building.
const OFFSET_TILES: i32 = 3;
/// The furthest from her door either stands, in tiles, where a street tree or a lamp takes its place: the last of her
/// street's own tiles on the side where it is longer.
const FURTHEST_TILES: i32 = 7;

/// Where the two vans of `van`'s row stand on the far sidewalk of her street: three tiles either side of her door, or,
/// where a van there would stand over a street tree's pit or a lamp's foot, on the two open sidewalk tiles that take the
/// pair the fewest tiles from there and leave the two clear of each other. One where the sidewalk has room for one
/// alone, none where it has none.
pub(crate) fn stand_on(city: CityNow<'_>, van: &Rc<EventDef>) -> Vec<Vec2> {
    let door = city.world_to_tile(city.map.doorstep_world_position());
    let street = city.map.lattice().across();
    let far_side = i64::from(door.y) - street.offset_at(i64::from(door.y)) + street.road_end();
    let far_side = i32::try_from(far_side).expect("a row of the map");
    let mut may = Vec::new();
    for along in -FURTHEST_TILES..=FURTHEST_TILES {
        let tile = Cell::new(door.x + along, far_side);
        if city.tile_at(tile) != TileType::Sidewalk || city.today.is_closed(tile) {
            continue;
        }
        let mut plan = EventPlan::new(van, city.tile_to_world(tile), &[]);
        facts::park_along(&city, &mut plan);
        if !ports::stands_over_a_foot(city, van, plan.placed_at(), plan.faces()) {
            may.push(plan);
        }
    }
    let wanted = |plan: &EventPlan, side: i32| {
        (city.world_to_tile(plan.placed_at()).x - door.x - side * OFFSET_TILES).abs()
    };
    let mut least = 0;
    let mut stand = Vec::new();
    for left in &may {
        for right in &may {
            let steps = wanted(left, -1) + wanted(right, 1);
            if left.placed_at().x() < right.placed_at().x()
                && (stand.is_empty() || steps < least)
                && !left.shares_ground_with(right)
            {
                stand = vec![left.placed_at(), right.placed_at()];
                least = steps;
            }
        }
    }
    if stand.is_empty() {
        stand.extend(may.first().map(EventPlan::placed_at));
    }
    stand
}

#[cfg(test)]
mod tests;
