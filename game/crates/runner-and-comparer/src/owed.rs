//! What both games may leave empty, and in which steps: decided by what the walk says of itself and by nothing else, so
//! that nobody takes what neither game wrote for what is the same in both.

use crate::groups::{GIVEN_NAME, GROUPS, place_of};
use crate::step::{Filled, Kept, Step, as_number, value_in};
use base::DayPhase;

/// In which steps something has to be there.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum InAStep {
    Always,
    /// In all but the walk's last.
    ButTheLast,
    /// In all but the walk's last, and in that one too unless the day is over in it: whatever ends the day stops the
    /// parts behind. A day that is called over in an earlier step excuses nothing.
    WhileTheDayRuns,
    /// In one in which the day is over.
    WhereTheDayIsOver,
    /// In one in which she comes to be held, led or hidden, or the mark over her comes up.
    WhereSheIsHeld,
    /// In all, but on day 1.
    AfterDayOne,
    Never,
}

/// Whether something has to be there in one step of the walk at the least.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum InTheWalk {
    Always,
    /// On all days but the first.
    AfterDayOne,
    WhereAnEventIsLive,
    Never,
}

/// What is asked of a group or a seam, and in words where both games may leave it empty, which
/// `game/recordings/steps/README.md` has too (`tools/ci_steps_readme.py` compares them).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct Owed {
    pub name: &'static str,
    pub in_a_step: InAStep,
    pub in_the_walk: InTheWalk,
    pub may_be_empty: &'static str,
}

const fn owed(
    name: &'static str,
    in_a_step: InAStep,
    in_the_walk: InTheWalk,
    may_be_empty: &'static str,
) -> Owed {
    Owed {
        name,
        in_a_step,
        in_the_walk,
        may_be_empty,
    }
}

/// The groups that may be empty in some steps. Every other has something in each.
pub(crate) const GROUPS_THAT_MAY: [Owed; 8] = [
    owed(
        GIVEN_NAME,
        InAStep::ButTheLast,
        InTheWalk::Always,
        "in the walk's last step",
    ),
    owed(
        "orders to her",
        InAStep::WhereSheIsHeld,
        InTheWalk::Never,
        "in a step in which neither a hold nor the mark over her comes up",
    ),
    owed(
        "cars",
        InAStep::AfterDayOne,
        InTheWalk::AfterDayOne,
        "in all steps of day 1, which holds them back until she is some way off",
    ),
    owed(
        "events",
        InAStep::Never,
        InTheWalk::Always,
        "in some steps, not in all",
    ),
    owed(
        "warnings",
        InAStep::Never,
        InTheWalk::Never,
        "in all steps: nothing is announced at the picture's edge",
    ),
    owed(
        "ground written",
        InAStep::Never,
        InTheWalk::Never,
        "in all steps: no body is laid on the ground or taken up",
    ),
    owed(
        "told",
        InAStep::WhereTheDayIsOver,
        InTheWalk::Always,
        "in some steps, not in all and not in the one in which the day ends",
    ),
    owed(
        "drawn",
        InAStep::ButTheLast,
        InTheWalk::Always,
        "in the walk's last step: the world stands still before it is drawn",
    ),
];

/// The places where one part asks another, as `ports` lists them, by their number in an answer.
pub(crate) const SEAMS: [Owed; 7] = [
    owed(
        "the live events",
        InAStep::WhileTheDayRuns,
        InTheWalk::Always,
        "in the step in which the day ends",
    ),
    owed(
        "the way-finder",
        InAStep::Never,
        InTheWalk::WhereAnEventIsLive,
        "in some steps, and in all where no event is live in any",
    ),
    owed(
        "the crowd's seams",
        InAStep::Never,
        InTheWalk::Never,
        "in all steps: no checkpoint has a hut, nobody takes a passer-by and no car makes way",
    ),
    owed(
        "what is in view",
        InAStep::WhileTheDayRuns,
        InTheWalk::Always,
        "in the step in which the day ends",
    ),
    owed(
        "the generator's checks",
        InAStep::Never,
        InTheWalk::Never,
        "in all steps: they are dawn's, before the first",
    ),
    owed(
        "a place judged and taken",
        InAStep::Never,
        InTheWalk::Never,
        "in all steps: she comes near no street that was not drawn yet",
    ),
    owed(
        "may it go on this way",
        InAStep::Never,
        InTheWalk::Never,
        "in all steps: no event comes to a corner",
    ),
];

const IN_EACH_STEP: Owed = owed("", InAStep::Always, InTheWalk::Always, "in no step");

/// What is asked of a group. The answers are asked for seam by seam.
pub(crate) fn of_group(group: usize) -> Owed {
    let name = GROUPS[group].name;
    let mut may = GROUPS_THAT_MAY.iter();
    *may.find(|one| one.name == name).unwrap_or(&IN_EACH_STEP)
}

/// What a step says of itself, by either of the two games.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct Says {
    pub is_day_one: bool,
    pub is_the_last: bool,
    /// The day is over at its end, as both say.
    pub is_over: bool,
    /// She is held, led or hidden and was not in the step before, or the mark over her is higher than it was, as one of
    /// them says; or neither says how she is, so that nothing says she was not. Never in the first step, before which
    /// nothing is.
    pub she_is_held: bool,
    /// An event is live, or one of them does not say.
    pub has_an_event: bool,
}

impl Says {
    /// What two steps of one number say, after `before`, which are the two of the step before.
    pub fn of(now: &(Step, Step), before: Option<&(Step, Step)>, day: u32, last: u32) -> Self {
        let over = DayPhase::Over as u8;
        let both = [&now.0, &now.1];
        let came_up = |step: &Step, before: &Step| {
            let of = |step, name| said(step, "her", name);
            let (hold, held) = (of(step, "hold")? as u8, of(before, "hold")? as u8);
            Some(hold & !held != 0 || of(step, "alert") > of(before, "alert"))
        };
        Self {
            is_day_one: day == 1,
            is_the_last: now.0.number == last,
            is_over: both
                .iter()
                .all(|step| said(step, "day", "phase") == Some(f64::from(over))),
            she_is_held: before.is_some_and(|before| {
                let came = [came_up(&now.0, &before.0), came_up(&now.1, &before.1)];
                came.contains(&Some(true)) || came == [None, None]
            }),
            has_an_event: both.iter().any(|step| {
                let events: &Filled = &step.groups[place_of("events")];
                events.kept == Kept::Unsaid || events.things > 0
            }),
        }
    }
}

/// A quantity of a group's only thing, `None` where the step does not have it whole.
fn said(step: &Step, group: &str, name: &str) -> Option<f64> {
    let group = place_of(group);
    let filled = &step.groups[group];
    if filled.kept != Kept::Whole || filled.things == 0 {
        return None;
    }
    let mut quantities = GROUPS[group].quantities.iter();
    let quantity = quantities
        .position(|(quantity, _)| *quantity == name)
        .expect("the group has it");
    as_number(value_in(group, &filled.bytes, quantity))
}

impl Owed {
    /// Whether something of it has to be there in the step that says this.
    pub fn is_owed_in(&self, says: Says) -> bool {
        match self.in_a_step {
            InAStep::Always => true,
            InAStep::ButTheLast => !says.is_the_last,
            InAStep::WhileTheDayRuns => !(says.is_over && says.is_the_last),
            InAStep::WhereTheDayIsOver => says.is_over,
            InAStep::WhereSheIsHeld => says.she_is_held,
            InAStep::AfterDayOne => !says.is_day_one,
            InAStep::Never => false,
        }
    }

    /// Whether something of it has to be there in one step at the least of a walk that is on day 1 or not, and has a live
    /// event in it or not.
    pub fn is_owed_in_a_walk(&self, is_day_one: bool, has_an_event: bool) -> bool {
        match self.in_the_walk {
            InTheWalk::Always => true,
            InTheWalk::AfterDayOne => !is_day_one,
            InTheWalk::WhereAnEventIsLive => has_an_event,
            InTheWalk::Never => false,
        }
    }
}

#[cfg(test)]
mod tests;
