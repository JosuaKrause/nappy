//! **Day 8's burnt door**: she leaves the drawing at the door of the house that burned. The task rides on the shell the
//! run's own fire left; a run whose fire left none an open way leads to burns a front near the mark for it.

use super::contact::Touch;
use super::{Lent, OnOffer, Task, contact, kept, mark, near, way};
use base::{Cell, Vec2, frontage, run_trace};
use facts::EventId;
use ports::{AroundHer, FrontOrder, Spawn, StartRule, WayOnFoot};
use rows::EventDef;
use rows::resistance_steps::Step;
use std::rc::Rc;

/// The row of the fire whose fronts a shell may stand before.
const FIRE: &str = "burning_building";

pub(super) struct BurntDoor;

/// A shell the task may ride on, with its door and the tile she is sent to for that.
struct Burnt {
    at: Vec2,
    door: Vec2,
    ground: Cell,
    /// Burned for the task, and no mark of the run's yet.
    is_new: bool,
}

impl Task for BurntDoor {
    fn place(&mut self, step: &Step, mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        let row = lent.around.rows.by_id(step.task_event_id)?;
        let burnt = way::openly_first(|by| {
            the_runs_own(step.index, &row, by, lent)
                .or_else(|| one_near_the_mark(step.index, &row, mark, by, lent))
        })?;
        let around = &mut *lent.around;
        around.reach.keep_a_way_to(None);
        let shell = if burnt.is_new {
            spawn(&row, burnt.at, around)
        } else {
            the_runs_shell(&row, burnt.at, around)
        };
        let stands = contact::there(around, shell)?.place;
        if burnt.is_new {
            around.run.add_scar(row.id(), stands);
            around.fronts_do.push(FrontOrder::ShowTheBurnt);
        }
        let reach = frontage::door_reach(around.on.ground.lattice()?);
        // The place is reckoned from the shell, so that it is the same after it is asked again each step.
        let off = burnt.door - stands;
        let at = stands + off;
        let mut offer = OnOffer::of_a_place(step.clone(), at, burnt.ground, Touch::Near, reach);
        offer.rider = Some(shell);
        offer.off_the_rider = off;
        Some(offer)
    }
}

/// The shell of the run's own fire, `None` where the run has none or no way of the kind `by` leads to its door.
fn the_runs_own(
    index: i64,
    row: &Rc<EventDef>,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<Burnt> {
    let Some(scar) = lent.around.run.attempt_spend().scar_position(row.id()) else {
        let id = row.id();
        let line = format!(
            "step {index}: no recorded scar for '{id}' \u{2014} a front the fire could have caught on stands in for it"
        );
        lent.around.trace.note("contact", line);
        return None;
    };
    let at = kept::where_the_days_own_stands(row.id(), scar, lent.around).unwrap_or(scar);
    let Some((door, ground)) = the_door_behind(index, at, by, lent) else {
        let tile = run_trace::tile(lent.around.on.ground.world_to_tile(at));
        let line = match by {
            WayOnFoot::Open => format!(
                "step {index}: no open way leads to the house the run's fire burned at {tile} today \u{2014} a front near the mark is looked for in its place"
            ),
            WayOnFoot::AlongARoad => {
                format!(
                    "step {index}: no way at all leads to the house the run's fire burned at {tile} today"
                )
            }
        };
        lent.around.trace.note("contact", line);
        return None;
    };
    Some(Burnt {
        at,
        door,
        ground,
        is_new: false,
    })
}

/// A front near the mark the fire could have caught on, out of her view.
fn one_near_the_mark(
    index: i64,
    row: &Rc<EventDef>,
    mark: Vec2,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<Burnt> {
    let fronts = fronts_a_fire_catches_on(lent.around);
    let tile = near::pick_near(&fronts, row, mark, by, lent)?;
    let at = lent.around.on.ground.tile_to_world(tile);
    let (door, ground) = the_door_behind(index, at, by, lent)?;
    Some(Burnt {
        at,
        door,
        ground,
        is_new: true,
    })
}

/// The shell the run's fire left at `at`: the day's own where it stands there, kept in the world from now on, else a new one.
fn the_runs_shell(row: &Rc<EventDef>, at: Vec2, around: &mut AroundHer<'_>) -> EventId {
    kept::the_days_own(row.id(), at, around).unwrap_or_else(|| spawn(row, at, around))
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
/// where that door has no ground within reach today. `None` where no way of the kind `by` leads to either.
fn the_door_behind(
    index: i64,
    at: Vec2,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<(Vec2, Cell)> {
    let way_in = lent.around.fronts.way_in_behind(at);
    if let Some(door) = way_in
        && let Some(ground) = sidewalk_before(door, by, lent)
    {
        return Some((door, ground));
    }
    let up = frontage::door_over_frontage(lent.around.on.ground.lattice()?);
    let facade = at + Vec2::UP * up;
    let ground = sidewalk_before(facade, by, lent)?;
    if let Some(door) = way_in {
        let tile = run_trace::tile(lent.around.on.ground.world_to_tile(door));
        let line = format!(
            "step {index}: the burnt building's door at {tile} has no ground within reach today \u{2014} the facade behind the shell stands in"
        );
        lent.around.trace.note("contact", line);
    }
    Some((facade, ground))
}

/// The tile she stands on to touch `door`: the one below it, else one beside that. Held ground will do, since the door is
/// the task whatever holds the street before it.
fn sidewalk_before(door: Vec2, by: WayOnFoot, lent: &mut Lent<'_, '_, '_>) -> Option<Cell> {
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
                && around.reach.reaches(tile, by)
        })
        .collect();
    beside.into_iter().find(|&tile| {
        let mut still = |around: &mut AroundHer<'_>| stands(around, tile);
        lent.ways
            .lead_to(tile, by, &mut still, around, lent.task.confirms)
    })
}

#[cfg(test)]
mod tests;
