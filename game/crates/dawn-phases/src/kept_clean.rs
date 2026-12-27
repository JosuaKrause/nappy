//! The calm area a day keeps clean. Replaces `src/events/model/dawn_phases/dawn_calm_kept_clean.gd`.

use crate::{Given, Made};
use base::Cell;
use facts::{CalmAreas, DayEvents};

/// Where she has used every calm area of the act, one of them joins the ground nothing may reach, so that the day still
/// has a clean one. Decided over what the fixed parts and the scars spoil already.
pub(crate) fn keep_one_calm_area_clean(given: &Given<'_>, made: &mut Made) {
    if given.spec.keeps_the_unused_calm_clean() {
        let block = kept_clean(given.calm, made.events());
        made.keep_clean(block);
    }
}

/// None while an area that counts today is unused, since the calm rule keeps that one clear; else the one she used longest
/// ago that nothing spoils yet, else the least spoiled.
fn kept_clean(calm: &CalmAreas, events: &DayEvents) -> Cell {
    let used = calm.used();
    let mut counted = Vec::new();
    for block in calm.blocks() {
        if block == calm.besides() {
            continue;
        }
        if !used.contains(&block) {
            return CalmAreas::NONE;
        }
        counted.push(block);
    }
    let mut least = CalmAreas::NONE;
    for &block in used.iter().rev().filter(|block| counted.contains(block)) {
        if !events.is_spoiled(block) {
            return block;
        }
        if least == CalmAreas::NONE
            || events.spoilers_of(block).len() < events.spoilers_of(least).len()
        {
            least = block;
        }
    }
    least
}

#[cfg(test)]
mod tests;
