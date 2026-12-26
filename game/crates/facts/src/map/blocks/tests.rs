//! A block's arc and the run's place in it, on arcs built by hand, so the day a step falls on is the case's own.

use super::*;

const BLOCK: Cell = Cell::new(3, 2);
const STEP_DAY: i64 = 8;

fn plans(cause: BlockCause) -> BlockPlans {
    let plan = BlockPlan::of(BlockPurpose::Park).then(BlockPurpose::Requisitioned, STEP_DAY, cause);
    [(BLOCK, plan)].into_iter().collect()
}

#[test]
fn a_scheduled_step_is_taken_on_its_own_day() {
    let plans = plans(BlockCause::Scheduled);
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    state.begin_day(&plans, STEP_DAY - 1, &mut trace);
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Park);
    state.begin_day(&plans, STEP_DAY, &mut trace);
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Requisitioned);
}

#[test]
fn a_cause_takes_its_step_on_its_own_day() {
    let plans = plans(BlockCause::Fire);
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    assert!(!state.apply_cause(&plans, BLOCK, BlockCause::Fire, STEP_DAY - 1, &mut trace));
    assert!(state.apply_cause(&plans, BLOCK, BlockCause::Fire, STEP_DAY, &mut trace));
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Requisitioned);
}

#[test]
fn a_step_is_told_to_the_log_in_the_old_words() {
    let plans = plans(BlockCause::Fire);
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    state.apply_cause(&plans, BLOCK, BlockCause::Fire, STEP_DAY, &mut trace);
    let notes = trace.take();
    assert_eq!(notes.len(), 1);
    assert_eq!(notes[0].kind, "arc");
    assert_eq!(notes[0].text, "block (3,2) park -> requisitioned (fire)");
}

#[test]
fn an_arc_never_goes_back_in_time() {
    let plan = BlockPlan::of(BlockPurpose::Park)
        .then(BlockPurpose::Requisitioned, 8, BlockCause::Scheduled)
        .then(BlockPurpose::Park, 3, BlockCause::Scheduled);
    assert_eq!(plan.step_at(2).earliest_day(), 8);
}
