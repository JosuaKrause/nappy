//! **Day 9's district door**: she gets herself through one of the doors the walls leave. No distance completes it, only
//! her crossing of that door, let through after an inspection or walked under its raised boom.

use super::contact::Touch;
use super::pick::{self, Wanted};
use super::{Lent, OnOffer, REACH, Task, way};
use base::{Cell, Random, Vec2};
use facts::{EventPlan, RegionPlan, WorldMap};
use ports::{AroundHer, StartRule};
use rows::resistance_steps::Step;

/// How far along the way through a crossing may be from the door's own place, in px.
const AT_THE_DOOR: f64 = 1.0;
/// How well her way has to be the way through, as the part of it that is.
const ALONG_IT: f64 = 0.99;

#[derive(Default)]
pub(super) struct DistrictDoor {
    door: Option<Door>,
}

/// The day's door: the middle of its boom, and the way through.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Door {
    at: Vec2,
    axis: Vec2,
}

impl Task for DistrictDoor {
    fn place(&mut self, step: &Step, _mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        let districts = lent.task.districts;
        let candidates = facts::narrow_target_tiles(step, lent.around.on.ground.city()?, districts);
        let ground = way::openly_first(|by| {
            let wanted = Wanted {
                legal: StartRule::GroundEvenIfHeld,
                by,
                while_she_walks: true,
                row: None,
            };
            pick::pick_reachable(
                &candidates,
                wanted,
                lent.chance,
                lent.ways,
                lent.around,
                lent.task.confirms,
            )
        })?;
        lent.around.reach.keep_a_way_to(None);
        let (at, door) = districts
            .and_then(|districts| {
                a_gatehouse_at(ground, districts, &*lent.around.on.ground, lent.chance)
            })
            .map_or_else(
                || (lent.around.on.ground.tile_to_world(ground), None),
                |(at, door)| (at, Some(door)),
            );
        self.door = door;
        let offer = OnOffer::of_a_place(step.clone(), at, ground, Touch::Crossing, REACH);
        Some(offer)
    }

    fn door_crossed(&self, at: Vec2, axis: Vec2, around: &AroundHer<'_>) -> Option<Vec2> {
        let door = self.door?;
        let lattice = around.on.ground.lattice()?;
        let runs_up = door.axis.y().abs() > door.axis.x().abs();
        let half = lattice.streets(runs_up).width_px() * 0.5;
        let is_it = (at - door.at).dot(door.axis).abs() <= AT_THE_DOOR
            && axis.dot(door.axis).abs() >= ALONG_IT
            && at.distance_to(door.at) <= half;
        is_it.then_some(door.at)
    }
}

/// One of the huts of the door on `tile`, drawn, which is where the arrow points, and the door itself: its boom, or its
/// first hut from the west where it has none.
fn a_gatehouse_at(
    tile: Cell,
    districts: &RegionPlan,
    world: &dyn WorldMap,
    chance: &mut Random,
) -> Option<(Vec2, Door)> {
    let segment = districts
        .door_segments()
        .iter()
        .find(|segment| segment.tile_rect().has_cell(tile))?;
    let area = world.tile_rect_to_world(segment.tile_rect());
    let door_of = |plan: &EventPlan| Door {
        at: plan.placed_at(),
        axis: plan.faces(),
    };
    let mut boom = None;
    let mut huts: Vec<&EventPlan> = Vec::new();
    for plan in districts.door_plans() {
        if !area.has_point(plan.placed_at()) {
            continue;
        }
        if plan.is_a_boom() {
            boom = Some(door_of(plan));
        } else if plan.detains_again() {
            huts.push(plan);
        }
    }
    let place = |plan: &EventPlan| (plan.placed_at().x(), plan.placed_at().y());
    huts.sort_by(|a, b| place(a).partial_cmp(&place(b)).expect("places"));
    let door = boom.or_else(|| huts.first().map(|hut| door_of(hut)))?;
    let last = i64::try_from(huts.len()).expect("a few huts") - 1;
    if last < 0 {
        return Some((world.tile_to_world(tile), door));
    }
    let drawn = usize::try_from(chance.randi_range(0, last)).expect("one of them");
    Some((huts[drawn].placed_at(), door))
}

#[cfg(test)]
mod tests;
