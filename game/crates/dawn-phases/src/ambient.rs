//! The rows that stand where their source is. Replaces `src/events/model/dawn_phases/dawn_ambient.gd`.

use crate::{Given, Made};
use base::{Cell, CellRect, EventKind, Rect, TileType, Vec2};
use facts::map::park_furniture::ParkFurniture;
use facts::{EventPlan, WorldMap};
use ports::is_clear_of_the_doors;
use rows::EventDef;
use rows::event_def::AmbientSource;
use std::rc::Rc;

/// The phase's stream of draws.
const SALT: i64 = 9;
/// How many tiles inside every edge of a park's calm ground a group of squirrels stands: far enough that the room every
/// row keeps from another stays inside ground the calm rule refuses anyway, so a group refuses nothing more.
const INSET_TILES: i32 = 3;
/// The least inset, in the park the opening shot shows, where the deeper tiles have no lawn: the player is shown a park
/// with its group.
const LEAST_INSET_TILES: i32 = 2;

/// **One plan for each playground, and one on the lawn of each park she has not used this act.** One whose field would
/// reach a door's clear ground is not made. A row that takes its ground holds its place; the squirrels hold none.
pub(crate) fn stand_the_ambient_rows(given: &Given<'_>, made: &mut Made) {
    let mut planned = Vec::new();
    for row in given.catalogue_rows(EventKind::Ambient) {
        match row.ambient_source() {
            AmbientSource::Playground => {
                for &ground in given.city.today.playground_rects() {
                    let middle = given.city.tile_rect_to_world(ground).center();
                    planned.push(EventPlan::new(&row, middle, &[]));
                }
            }
            AmbientSource::ParkLawn => planned.extend(on_the_lawns(given, &row)),
            AmbientSource::None => {}
        }
    }
    planned.retain(|plan| {
        is_clear_of_the_doors(
            plan.body_at(),
            plan.walks(),
            given.doors,
            plan.field_reach(),
        )
    });
    let ids: Vec<_> = planned.iter().map(|plan| made.add(plan.clone())).collect();
    for (plan, id) in planned.iter().zip(ids) {
        if plan.row().takes_its_ground() {
            made.hold_its_place(given, plan, id);
        }
    }
}

/// One plan on the lawn of each unused park. Every calm area draws once, used or not and with a lawn or not, so a park's
/// group stands where it does whichever others she has used.
fn on_the_lawns(given: &Given<'_>, row: &Rc<EventDef>) -> Vec<EventPlan> {
    let used = given.calm.used();
    let shown = given.tutorial.filter(|_| given.spec.opens_on_a_shot());
    let mut draws = given.stream(SALT);
    let mut planned = Vec::new();
    for block in given.calm.blocks() {
        let roll = draws.randf();
        if used.contains(&block) {
            continue;
        }
        let is_shown = shown.is_some_and(|route| route.park_block() == block);
        let least = if is_shown {
            LEAST_INSET_TILES
        } else {
            INSET_TILES
        };
        let lawn = lawn_of(given, given.calm.rect_of(block), least);
        if lawn.is_empty() {
            continue;
        }
        let park = given.city.map.park_furniture(block);
        let clear = off_the_parks_things(given, &lawn, park);
        let mut plan = standing(given, row, &clear, roll);
        if takes_every_bench(&plan, park) {
            for offered in [&clear, &lawn] {
                let leaves_a_bench =
                    |tile: &Cell| !takes_every_bench(&standing(given, row, &[*tile], 0.0), park);
                let leaving: Vec<Cell> = offered.iter().copied().filter(leaves_a_bench).collect();
                if !leaving.is_empty() {
                    plan = standing(given, row, &leaving, roll);
                    break;
                }
            }
        }
        planned.push(plan);
    }
    planned
}

/// `row` in the middle of the one of `tiles` that `roll`, from 0 to 1, falls on.
fn standing(given: &Given<'_>, row: &Rc<EventDef>, tiles: &[Cell], roll: f64) -> EventPlan {
    let line = ((roll * tiles.len() as f64) as usize).min(tiles.len() - 1);
    EventPlan::new(row, tile_ground(given, tiles[line]).center(), &[])
}

fn tile_ground(given: &Given<'_>, tile: Cell) -> Rect {
    given
        .city
        .tile_rect_to_world(CellRect::at(tile, Cell::new(1, 1)))
}

/// Whether the ground the animals keep reaches every bench of the park, so that nobody could sit there.
fn takes_every_bench(plan: &EventPlan, park: Option<&ParkFurniture>) -> bool {
    let Some(park) = park.filter(|park| !park.benches().is_empty()) else {
        return false;
    };
    let kept = plan
        .flock_ground(EventPlan::AMBIENT_ROOM)
        .grow(ParkFurniture::ROOM);
    park.benches()
        .iter()
        .all(|bench| bench.drawn().intersects(kept))
}

/// Those of `lawn` on the park's open lawn; where there are none, those nothing stands on and no path runs over; else all.
fn off_the_parks_things(
    given: &Given<'_>,
    lawn: &[Cell],
    park: Option<&ParkFurniture>,
) -> Vec<Cell> {
    let Some(park) = park else {
        return lawn.to_vec();
    };
    let is_open =
        |tile: &Cell| park.is_on_the_open_lawn(Rect::at(given.world_of(*tile), Vec2::ZERO));
    let is_free = |tile: &Cell| park.is_free(tile_ground(given, *tile));
    let open: Vec<Cell> = lawn.iter().copied().filter(is_open).collect();
    if !open.is_empty() {
        return open;
    }
    let free: Vec<Cell> = lawn.iter().copied().filter(is_free).collect();
    if free.is_empty() { lawn.to_vec() } else { free }
}

/// The open grass as far inside the calm ground as there is any, from the usual inset down to `least`.
fn lawn_of(given: &Given<'_>, calm_ground: CellRect, least: i32) -> Vec<Cell> {
    (least..=INSET_TILES)
        .rev()
        .map(|inset| lawn_inside(given, calm_ground, inset))
        .find(|lawn| !lawn.is_empty())
        .unwrap_or_default()
}

fn lawn_inside(given: &Given<'_>, calm_ground: CellRect, inset: i32) -> Vec<Cell> {
    let inside = calm_ground.grow(-inset);
    if inside.size.x <= 0 || inside.size.y <= 0 {
        return Vec::new();
    }
    let is_lawn =
        |tile: &Cell| given.city.tile_at(*tile) == TileType::Park && given.city.is_open(*tile);
    let tiles = given.city.map.rect_tiles(inside);
    tiles.into_iter().filter(is_lawn).collect()
}

#[cfg(test)]
mod tests;
