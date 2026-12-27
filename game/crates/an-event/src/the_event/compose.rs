//! Which abilities an event of a row has, and in which order they take their turns.
//!
//! Replaces `src/events/simulation/behaviours/event_behaviours.gd`.

use super::bump::Bump;
use super::hold::Hold;
use super::notice_run::NoticeRun;
use super::seen_warning::SeenWarning;
use super::set_off_run::SetOffRun;
use super::trail::Trail;
use super::unreachable::Unreachable;
use ports::{Ability, AbilityKind};
use rows::{EventDef, event_pictures};
use std::rc::Rc;

/// Makes the abilities that pursue, drive or leave, which are the other two modules'. It is asked for one of the kinds
/// [`compose`] does not make itself.
pub trait MakesTheOthers {
    fn make(&self, kind: AbilityKind, row: &Rc<EventDef>) -> Box<dyn Ability>;
}

/// The abilities of `row` in the order of their turns, read off what the row says and never off which row it is.
///
/// **The order is load-bearing**: birds move before anything can put them up, a chase runs before its man's stop is looked
/// for and his grab between the two, the walk has the place [`Ability::step`] names, and the trail comes last, so that it
/// keeps where the step ended, whatever moved the event.
pub fn compose(row: &Rc<EventDef>, others: &dyn MakesTheOthers) -> Vec<Box<dyn Ability>> {
    let mut list: Vec<Box<dyn Ability>> = Vec::new();
    let walk = if row.drives() {
        AbilityKind::CarDriving
    } else {
        AbilityKind::RouteWalk
    };
    let has_a_walk = row.moves() || row.drives();
    let waits_and_does_not_chase = row.waits_for_her() && !row.pursues() && !row.investigates();
    if row.warning().begins_when_she_sees_it() {
        list.push(Box::new(SeenWarning::default()));
    }
    list.push(others.make(AbilityKind::Departure, row));
    if row.is_a_flock() {
        list.push(others.make(AbilityKind::Flock, row));
    }
    if row.investigates() {
        list.push(others.make(AbilityKind::Investigation, row));
        if has_a_walk {
            list.push(others.make(walk, row));
        }
    }
    if row.pursues() {
        if has_a_walk && !row.investigates() {
            list.push(others.make(walk, row));
        }
        list.push(others.make(AbilityKind::Pursuit, row));
        if row.is_after_a_passer_by() {
            list.push(others.make(AbilityKind::Grab, row));
        }
        list.push(others.make(AbilityKind::Officer, row));
    }
    if row.leaves_its_body() {
        list.push(others.make(AbilityKind::BarrierPost, row));
    }
    if waits_and_does_not_chase {
        list.push(Box::new(NoticeRun));
    }
    if row.is_set_off_by_a_place() && row.moves() {
        list.push(Box::new(SetOffRun));
    }
    if has_a_walk && !row.investigates() && !row.pursues() {
        list.push(others.make(walk, row));
    }
    if row.detains_her() {
        list.push(Box::new(Hold::default()));
    }
    if row.comes_down_her_line() && !row.telegraphs_its_coming() {
        list.push(Box::new(Unreachable::default()));
    }
    if row.is_bumped_into() {
        list.push(Box::new(Bump::of(row)));
    }
    let trails = row.look().trails_behind();
    if trails > 0.0 && event_pictures::lies_where_it_ran(row.look().picture()) {
        list.push(Box::new(Trail::of(trails)));
    }
    list
}

#[cfg(test)]
mod tests;
