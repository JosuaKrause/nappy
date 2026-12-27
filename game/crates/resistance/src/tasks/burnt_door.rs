//! **Day 8's burnt door**: she leaves the drawing at the door of the house that burned. The task rides on the shell the
//! run's own fire left; a run whose fire left none burns a front near the mark for it.

use super::contact::Touch;
use super::{Lent, OnOffer, Task, contact, mark, near};
use base::{Cell, Vec2, frontage, run_trace, tuning};
use facts::EventId;
use ports::{AroundHer, FrontOrder, Spawn, StartRule};
use rows::EventDef;
use rows::resistance_steps::Step;
use std::rc::Rc;

/// The row of the fire whose fronts a shell may stand before.
const FIRE: &str = "burning_building";

pub(super) struct BurntDoor;

impl Task for BurntDoor {
    fn place(&mut self, step: &Step, mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        let row = lent.around.rows.by_id(step.task_event_id)?;
        let index = step.index;
        let burned = lent.around.run.attempt_spend().scar_position(row.id());
        let shell = match burned {
            Some(at) => Some(the_runs_shell(&row, at, lent.around)),
            None => {
                let id = row.id();
                let line = format!(
                    "step {index}: no recorded scar for '{id}' \u{2014} a front the fire could have caught on stands in for it"
                );
                lent.around.trace.note("contact", line);
                None
            }
        };
        let at = match shell {
            Some(shell) => contact::there(lent.around, shell)?.place,
            None => {
                let fronts = fronts_a_fire_catches_on(lent.around);
                let tile = near::pick_near(&fronts, &row, mark, lent)?;
                lent.around.on.ground.tile_to_world(tile)
            }
        };
        let (door, ground) = the_door_behind(index, at, lent)?;
        let around = &mut *lent.around;
        around.reach.keep_a_way_to(None);
        let shell = shell.unwrap_or_else(|| {
            let shell = spawn(&row, at, around);
            let stands = contact::there(around, shell).map_or(at, |event| event.place);
            around.run.add_scar(row.id(), stands);
            around.fronts_do.push(FrontOrder::ShowTheBurnt);
            shell
        });
        let stands = contact::there(around, shell)?.place;
        let reach = frontage::door_reach(around.on.ground.lattice()?);
        // The place is reckoned from the shell, so that it is the same after it is asked again each step.
        let off = door - stands;
        let mut offer = OnOffer::of_a_place(step.clone(), stands + off, ground, Touch::Near, reach);
        offer.rider = Some(shell);
        offer.off_the_rider = off;
        Some(offer)
    }
}

/// The shell the run's fire left at `at`: the day's own where it stands there, kept in the world from now on, else a new one.
fn the_runs_shell(row: &Rc<EventDef>, at: Vec2, around: &mut AroundHer<'_>) -> EventId {
    let plans = &*around.on.plans;
    let days = plans.ids().iter().copied().find(|&id| {
        let plan = plans.plan(id);
        plan.is_placed()
            && !plans.today(id).is_spent()
            && plan.row_id() == row.id()
            && plan.placed_at().distance_to(at) < tuning::TILE_SIZE as f64
    });
    let kept = days.and_then(|plan| {
        let event = around
            .events
            .of_plan(plan)
            .or_else(|| around.events.stream(&mut around.on, plan, true));
        around.on.plans.today_mut(plan).keep_in_the_world();
        event
    });
    kept.unwrap_or_else(|| spawn(row, at, around))
}

fn spawn(row: &Rc<EventDef>, at: Vec2, around: &mut AroundHer<'_>) -> EventId {
    let facing = facts::unplanned_heading(&*around.on.ground, row, at);
    around
        .events
        .spawn(&mut around.on, &Spawn::at(row, at, facing))
}

fn fronts_a_fire_catches_on(around: &AroundHer<'_>) -> Vec<Cell> {
    let Some(fire) = around.rows.by_id(FIRE) else {
        return Vec::new();
    };
    let fronts = around.ground.offers_for(&fire, None);
    fronts.iter().map(|&(tile, _)| tile).collect()
}

/// The door of the house behind the shell at `at` and the sidewalk she is sent to for it, or the facade behind the shell
/// where that door has no ground within reach today. **The facade is taken even where no way to it is confirmed**, with
/// no tile of its own then: a task she was told of is not taken back for it.
fn the_door_behind(index: i64, at: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<(Vec2, Cell)> {
    if let Some(door) = lent.around.fronts.way_in_behind(at) {
        if let Some(ground) = sidewalk_before(door, lent) {
            return Some((door, ground));
        }
        let tile = run_trace::tile(lent.around.on.ground.world_to_tile(door));
        let line = format!(
            "step {index}: the burnt building's door at {tile} has no ground within reach today \u{2014} the facade behind the shell stands in"
        );
        lent.around.trace.note("contact", line);
    }
    let up = frontage::door_over_frontage(lent.around.on.ground.lattice()?);
    let door = at + Vec2::UP * up;
    let ground = sidewalk_before(door, lent).unwrap_or(NOWHERE);
    Some((door, ground))
}

/// The tile of a door no way to is confirmed.
const NOWHERE: Cell = Cell::new(-2, -2);

/// The tile she stands on to touch `door`: the one below it, else one beside that. Held ground will do, since the door is
/// the task whatever holds the street before it.
fn sidewalk_before(door: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<Cell> {
    let around = &mut *lent.around;
    let reach = frontage::door_reach(around.on.ground.lattice()?);
    let below = around.on.ground.world_to_tile(door) + Cell::DOWN;
    let stands = |around: &AroundHer<'_>, tile: Cell| {
        let at = around.on.ground.tile_to_world(tile);
        mark::is_open(around, &StartRule::HELD_CONTACT_GROUND, at)
    };
    let beside: Vec<Cell> = [0, -1, 1]
        .into_iter()
        .map(|across| below + Cell::new(across, 0))
        .filter(|&tile| {
            door.distance_to(around.on.ground.tile_to_world(tile)) <= reach
                && stands(around, tile)
                && around.reach.reaches(tile)
        })
        .collect();
    beside.into_iter().find(|&tile| {
        let mut still = |around: &mut AroundHer<'_>| stands(around, tile);
        lent.ways
            .lead_to(tile, &mut still, around, lent.task.confirms)
    })
}

#[cfg(test)]
mod tests;
