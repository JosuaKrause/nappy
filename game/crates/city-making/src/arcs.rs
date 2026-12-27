//! What each block becomes in the course of the run, planned before it begins.

use crate::Purposes;
use crate::shuffle::shuffle;
use base::hash::hash_text;
use base::{BlockCause, BlockPurpose, Cell, CellRect, Random, tuning, whole::posmod};
use facts::{BlockPlan, CityDraft};
use rows::resistance_steps::swing_day;

/// The fewest blocks that are calm to the last day. A day is won on calm ground alone, so with none left the run could not be
/// won.
pub(crate) const MIN_CALM_BLOCKS_AT_END: usize = 2;

/// How likely a calm block that may be taken is taken, and the first day it can be: when the vans begin, the parks go as the
/// people do.
const REQUISITION_CHANCE: f64 = 0.55;
const REQUISITION_FIRST_DAY: i64 = 8;

/// How likely a commercial block goes dark, and the first day it can.
const BOARDING_CHANCE: f64 = 0.5;
const BOARDING_FIRST_DAY: i64 = 8;

/// How likely a built block's arc ends in ashes, and the first day it can. It waits for a fire there, so most never do.
const BURN_CHANCE: f64 = 0.45;
const BURN_FIRST_DAY: i64 = 3;

/// The last day anything can be planned for: the one before the run's last.
const LAST_DAY: i64 = tuning::RUN_LENGTH_DAYS - 1;

/// Plans every block's arc, in the order the purposes were decided. Which of the calm blocks may be taken is drawn first,
/// so that enough of them stay whatever else is drawn.
pub(crate) fn plan(city: &mut CityDraft, purposes: &Purposes, draws: &mut Random) {
    let mut calm: Vec<Cell> = purposes
        .iter()
        .filter(|(_, purpose)| BlockPlan::is_calm(**purpose))
        .map(|(block, _)| *block)
        .collect();
    calm.sort_by_key(|block| (block.x, block.y));
    shuffle(&mut calm, draws);
    calm.truncate(calm.len().saturating_sub(MIN_CALM_BLOCKS_AT_END));

    for (block, purpose) in purposes.iter() {
        let start = BlockPlan::of(*purpose);
        let plan = if BlockPlan::is_calm(*purpose) {
            if calm.contains(block) && draws.randf() < REQUISITION_CHANCE {
                let day = draws.randi_range(REQUISITION_FIRST_DAY, LAST_DAY);
                start.then(BlockPurpose::Requisitioned, day, BlockCause::Scheduled)
            } else {
                start
            }
        } else {
            plan_a_built_one(start, *purpose, draws)
        };
        city.plan_block(*block, plan);
    }
}

/// A built block goes dark before it burns, and only a commercial one goes dark at all.
fn plan_a_built_one(start: BlockPlan, purpose: BlockPurpose, draws: &mut Random) -> BlockPlan {
    let mut plan = start;
    if purpose == BlockPurpose::Commercial && draws.randf() < BOARDING_CHANCE {
        let day = draws.randi_range(BOARDING_FIRST_DAY, LAST_DAY);
        plan = plan.then(BlockPurpose::BoardedUp, day, BlockCause::Scheduled);
    }
    if draws.randf() < BURN_CHANCE {
        plan = plan.then(BlockPurpose::BurntOut, BURN_FIRST_DAY, BlockCause::Fire);
    }
    plan
}

/// Chooses the park that the task of day 12 sends her to. It is open on that day whatever its arc has reached, and once she
/// has been on the swing it stays taken.
///
/// **One the arcs take anyway is preferred**, so that as much calm is left at the end as they decided. Where they take none,
/// the chosen one gets a last step that waits for her. It is picked by the seed's hash and not drawn, so that it moves
/// nothing. A city with no park has none, and is given up.
pub(crate) fn plan_the_swing_park(city: &mut CityDraft) {
    let day = swing_day();
    if day <= 0 {
        return;
    }
    let map = city.laid();
    let mut parks = Vec::new();
    let mut taken = Vec::new();
    for block in CellRect::at(Cell::ZERO, tuning::CITY_BLOCKS).cells() {
        let Some(plan) = map.plan_of(block) else {
            continue;
        };
        let has_a_playground = map
            .layout_of(block)
            .is_some_and(|layout| layout.has_playground());
        if plan.starting_purpose() != BlockPurpose::Park || !has_a_playground {
            continue;
        }
        parks.push(block);
        let becomes_taken = plan
            .steps_in_order()
            .iter()
            .any(|step| step.becomes() == BlockPurpose::Requisitioned);
        if becomes_taken {
            taken.push(block);
        }
    }
    let pool = if taken.is_empty() { &parks } else { &taken };
    if pool.is_empty() {
        return;
    }
    let number = hash_text(&format!("swing park:{}", map.city_seed()));
    let chosen = pool[posmod(number, pool.len() as i64) as usize];
    let mut plan = map
        .plan_of(chosen)
        .expect("the park was chosen by its plan")
        .clone();
    plan.force_open_on(day);
    if taken.is_empty() {
        plan = plan.then(BlockPurpose::Requisitioned, day, BlockCause::Taken);
    }
    city.plan_block(chosen, plan);
}

#[cfg(test)]
mod tests;
