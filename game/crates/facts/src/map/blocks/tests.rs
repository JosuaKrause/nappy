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

// --------------------------------------------------------------------------------------------- a layout ---

#[test]
fn a_block_with_nothing_carved_has_nothing() {
    let layout = BlockLayout::new();
    assert!(!layout.has_open_ground() && !layout.has_playground() && !layout.has_square());
    assert!(!layout.has_alley() && !layout.has_monument());
    assert!(layout.passage_rects().is_empty());
    assert_eq!(layout.monument(), Monument::None);
}

#[test]
fn each_carve_is_given_back_as_it_was_cut() {
    let ground = |x| CellRect::new(x, 2 * x, 3, 4);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(ground(1));
    layout.carve_playground(ground(2));
    layout.carve_square(ground(3));
    layout.carve_alley(ground(4));
    layout.carve_monument(ground(5), Monument::Fountain);
    layout.carve_passage(ground(6));
    layout.carve_passage(ground(7));
    assert_eq!(layout.open_ground(), ground(1));
    assert_eq!(layout.playground_rect(), ground(2));
    assert_eq!(layout.square_rect(), ground(3));
    assert_eq!(layout.alley_rect(), ground(4));
    assert_eq!(layout.monument_rect(), ground(5));
    assert_eq!(layout.monument(), Monument::Fountain);
    assert_eq!(layout.passage_rects(), [ground(6), ground(7)], "as cut");
    assert!(layout.has_open_ground() && layout.has_playground() && layout.has_square());
    assert!(layout.has_alley() && layout.has_monument());
    assert_eq!(layout.copy(), layout);
}

#[test]
fn a_carve_without_ground_both_ways_is_none() {
    for size in [Cell::new(3, 0), Cell::new(0, 3), Cell::ZERO] {
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(CellRect::at(Cell::ONE, size));
        assert!(!layout.has_open_ground(), "{size:?}");
    }
}

// ------------------------------------------------------------------------------------------------ an arc ---

#[test]
fn an_arc_starts_on_day_one_by_the_clock() {
    let plan = BlockPlan::of(BlockPurpose::Forest);
    assert_eq!(plan.step_count(), 1);
    assert_eq!(plan.starting_purpose(), BlockPurpose::Forest);
    let first = plan.step_at(0);
    assert_eq!(first.becomes(), BlockPurpose::Forest);
    assert_eq!(first.earliest_day(), 1);
    assert_eq!(first.needs(), BlockCause::Scheduled);
    assert!(!plan.is_swing_park() && plan.forced_open_day() == 0);
}

#[test]
fn an_index_below_zero_counts_from_the_end_of_the_arc() {
    let plan = BlockPlan::of(BlockPurpose::Park)
        .then(BlockPurpose::Civic, 4, BlockCause::Fire)
        .then(BlockPurpose::BurntOut, 6, BlockCause::Military);
    assert_eq!(plan.step_at(-1).becomes(), BlockPurpose::BurntOut);
    assert_eq!(plan.step_at(-3).becomes(), BlockPurpose::Park);
    assert_eq!(
        plan.steps_in_order(),
        [plan.step_at(0), plan.step_at(1), plan.step_at(2)]
    );
}

#[test]
fn a_stored_step_keeps_its_own_day() {
    let mut plan =
        BlockPlan::of(BlockPurpose::Park).then(BlockPurpose::Civic, 9, BlockCause::Scheduled);
    plan.append_step(&PlanStep::new(BlockPurpose::Park, 2, BlockCause::Fire));
    assert_eq!(plan.step_at(2).earliest_day(), 2);
    assert_eq!(plan.copy(), plan);
}

#[test]
fn a_park_forced_open_is_the_swing_park_on_its_day_alone() {
    let mut plan = BlockPlan::of(BlockPurpose::Park);
    assert!(!plan.is_forced_open_on(12));
    plan.force_open_on(12);
    assert!(plan.is_swing_park() && plan.forced_open_day() == 12);
    assert!(plan.is_forced_open_on(12) && !plan.is_forced_open_on(11));
}

#[test]
fn a_day_is_won_on_four_kinds_of_ground() {
    use BlockPurpose as P;
    for purpose in [P::Park, P::Forest, P::QuietSquare, P::Courtyard] {
        assert!(BlockPlan::is_calm(purpose), "{purpose:?}");
    }
    for purpose in [
        P::Residential,
        P::Commercial,
        P::Industrial,
        P::Civic,
        P::Requisitioned,
        P::BoardedUp,
        P::BurntOut,
        P::BigBuilding,
    ] {
        assert!(!BlockPlan::is_calm(purpose), "{purpose:?}");
    }
}

#[test]
fn ground_stays_calm_only_where_every_step_is_calm() {
    let calm =
        BlockPlan::of(BlockPurpose::Park).then(BlockPurpose::Courtyard, 5, BlockCause::Scheduled);
    let taken = calm.then(BlockPurpose::Requisitioned, 8, BlockCause::Scheduled);
    let late =
        BlockPlan::of(BlockPurpose::Civic).then(BlockPurpose::Park, 5, BlockCause::Scheduled);
    assert!(calm.stays_calm());
    assert!(!taken.stays_calm() && !late.stays_calm());
}

// ------------------------------------------------------------------------------------------- the run's state ---

fn swing(cause: BlockCause) -> BlockPlans {
    let mut plan = BlockPlan::of(BlockPurpose::Park).then(BlockPurpose::Requisitioned, 13, cause);
    plan.force_open_on(12);
    [(BLOCK, plan)].into_iter().collect()
}

#[test]
fn a_block_nobody_planned_is_houses_and_nothing_happens_to_it() {
    let plans = plans(BlockCause::Fire);
    let other = Cell::new(9, 9);
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    assert_eq!(state.purpose_of(&plans, other), BlockPurpose::Residential);
    assert!(state.next_purpose(&plans, other).is_none());
    assert!(!state.apply_cause(&plans, other, BlockCause::Fire, 20, &mut trace));
    assert!(!state.advance_now(
        &plans,
        other,
        20,
        BlockPurpose::Requisitioned,
        BlockCause::Fire,
        &mut trace
    ));
    assert!(trace.take().is_empty());
}

#[test]
fn a_run_resumed_late_arrives_where_it_would_have_been() {
    let plan = BlockPlan::of(BlockPurpose::Park)
        .then(BlockPurpose::Civic, 3, BlockCause::Scheduled)
        .then(BlockPurpose::BoardedUp, 5, BlockCause::Scheduled)
        .then(BlockPurpose::BurntOut, 7, BlockCause::Fire);
    let plans: BlockPlans = [(BLOCK, plan)].into_iter().collect();
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    state.begin_day(&plans, 9, &mut trace);
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::BoardedUp);
    assert_eq!(
        state.next_purpose(&plans, BLOCK),
        Some(BlockPurpose::BurntOut)
    );
    assert_eq!(trace.take().len(), 2);
}

#[test]
fn an_arc_at_its_end_takes_no_step() {
    let plans = plans(BlockCause::Scheduled);
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    state.begin_day(&plans, STEP_DAY, &mut trace);
    assert!(state.next_purpose(&plans, BLOCK).is_none());
    for purpose in [BlockPurpose::Requisitioned, BlockPurpose::Park] {
        assert!(!state.advance_now(
            &plans,
            BLOCK,
            STEP_DAY,
            purpose,
            BlockCause::Fire,
            &mut trace
        ));
    }
}

#[test]
fn a_happening_takes_the_waiting_step_early_if_it_is_that_one() {
    let plans = plans(BlockCause::Scheduled);
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    assert!(!state.advance_now(
        &plans,
        BLOCK,
        2,
        BlockPurpose::BoardedUp,
        BlockCause::Military,
        &mut trace
    ));
    assert!(state.advance_now(
        &plans,
        BLOCK,
        2,
        BlockPurpose::Requisitioned,
        BlockCause::Military,
        &mut trace
    ));
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Requisitioned);
    assert_eq!(
        trace.take()[0].text,
        "block (3,2) park -> requisitioned (military)"
    );
}

#[test]
fn the_log_names_the_cause_that_moved_a_block() {
    for (cause, word) in [
        (BlockCause::Scheduled, "scheduled"),
        (BlockCause::Fire, "fire"),
        (BlockCause::Military, "military"),
        (BlockCause::Taken, "taken"),
    ] {
        let plans = plans(cause);
        let mut state = CityState::new();
        let mut trace = RunTrace::new();
        state.apply_cause(&plans, BLOCK, cause, STEP_DAY, &mut trace);
        assert_eq!(
            trace.take()[0].text,
            format!("block (3,2) park -> requisitioned ({word})")
        );
    }
}

#[test]
fn the_swing_park_is_open_on_its_day_until_she_takes_it() {
    let plans = swing(BlockCause::Scheduled);
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    state.begin_day(&plans, 11, &mut trace);
    assert!(!state.is_forced_open(BLOCK));
    assert!(!state.take(&plans, BLOCK, 11, &mut trace));
    state.begin_day(&plans, 12, &mut trace);
    assert!(state.is_forced_open(BLOCK));
    state.begin_day(&plans, 13, &mut trace);
    assert!(!state.is_forced_open(BLOCK), "open for one day");
}

#[test]
fn a_park_forced_open_reads_as_a_park_though_its_arc_is_past_that() {
    let mut plan = BlockPlan::of(BlockPurpose::Park).then(
        BlockPurpose::Requisitioned,
        3,
        BlockCause::Scheduled,
    );
    plan.force_open_on(12);
    let plans: BlockPlans = [(BLOCK, plan)].into_iter().collect();
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    state.begin_day(&plans, 12, &mut trace);
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Park);
    assert!(state.take(&plans, BLOCK, 12, &mut trace), "it was open");
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Requisitioned);
}

#[test]
fn taking_the_swing_park_takes_its_step_a_day_early() {
    let plans = swing(BlockCause::Scheduled);
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    state.begin_day(&plans, 12, &mut trace);
    trace.take();
    assert!(state.take(&plans, BLOCK, 12, &mut trace));
    assert!(!state.is_forced_open(BLOCK));
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Requisitioned);
    assert_eq!(
        trace.take()[0].text,
        "block (3,2) park -> requisitioned (taken)"
    );
    assert!(!state.take(&plans, BLOCK, 12, &mut trace), "once");
}

fn record(stage: &[(i64, i64, i64)], changed_on: &[(i64, i64, i64)]) -> Json {
    let list = |entries: &[(i64, i64, i64)]| {
        Json::List(
            entries
                .iter()
                .map(|&(x, y, v)| {
                    Json::Record(
                        [("x", x), ("y", y), ("v", v)]
                            .into_iter()
                            .map(|(name, value)| (name.to_string(), Json::Whole(value)))
                            .collect(),
                    )
                })
                .collect(),
        )
    };
    Json::Record(
        [
            ("stage".to_string(), list(stage)),
            ("changed_on".to_string(), list(changed_on)),
        ]
        .into_iter()
        .collect(),
    )
}

#[test]
fn the_save_holds_how_far_each_block_came_and_on_which_day() {
    let plans = plans(BlockCause::Scheduled);
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    state.begin_day(&plans, STEP_DAY, &mut trace);
    assert_eq!(state.to_data(), record(&[(3, 2, 1)], &[(3, 2, 8)]));
}

#[test]
fn a_save_is_read_back_as_it_was_written() {
    let saved = record(&[(3, 2, 1)], &[(3, 2, 8), (4, 5, 6)]);
    let mut state = CityState::new();
    state.restore(&saved);
    assert_eq!(state.to_data(), saved);
    assert_eq!(
        state.purpose_of(&plans(BlockCause::Fire), BLOCK),
        BlockPurpose::Requisitioned
    );
    state.restore(&record(&[(3, 2, 7)], &[]));
    assert_eq!(
        state.purpose_of(&plans(BlockCause::Fire), BLOCK),
        BlockPurpose::Requisitioned,
        "a stage past the end of the arc is the last step"
    );
    state.reset();
    assert_eq!(state.to_data(), record(&[], &[]));
}

#[test]
fn a_reset_closes_the_park_that_was_open() {
    let plans = swing(BlockCause::Scheduled);
    let mut state = CityState::new();
    state.begin_day(&plans, 12, &mut RunTrace::new());
    state.reset();
    assert!(!state.is_forced_open(BLOCK));
    assert_eq!(state, CityState::new());
}

#[test]
fn the_calm_blocks_are_listed_in_the_order_of_their_place() {
    let park = |x, y| (Cell::new(x, y), BlockPlan::of(BlockPurpose::Park));
    let plans: BlockPlans = [
        park(4, 1),
        park(2, 9),
        (Cell::new(1, 1), BlockPlan::of(BlockPurpose::Civic)),
        park(2, 3),
    ]
    .into_iter()
    .collect();
    let state = CityState::new();
    assert_eq!(
        state.calm_blocks(&plans),
        [Cell::new(2, 3), Cell::new(2, 9), Cell::new(4, 1)]
    );
}

// -------------------------------------------------------------------------------------- a broken save ---

/// The stage of one block as a save's text says it, restored.
fn restored_at_stage(stage: &str) -> CityState {
    let text = format!(r#"{{"stage":[{{"x":3,"y":2,"v":{stage}}}],"changed_on":[]}}"#);
    let mut state = CityState::new();
    state.restore(&Json::parse(&text).expect("a text of a save"));
    state
}

/// Woods, then a civic block from day 4.
fn two_steps() -> BlockPlans {
    let plan =
        BlockPlan::of(BlockPurpose::Forest).then(BlockPurpose::Civic, 4, BlockCause::Scheduled);
    [(BLOCK, plan)].into_iter().collect()
}

#[test]
fn a_stage_from_before_the_arc_reads_as_a_park_that_takes_no_step() {
    let plans = two_steps();
    // The last two come to the least whole number, as the old game reads what no whole number holds.
    for (stage, kept) in [
        ("-9", -9),
        ("-1e30", i64::MIN),
        ("1e30", i64::MIN),
        ("9223372036854775807", i64::MIN),
    ] {
        let mut state = restored_at_stage(stage);
        let mut trace = RunTrace::new();
        assert_eq!(
            state.purpose_of(&plans, BLOCK),
            BlockPurpose::Park,
            "{stage}"
        );
        assert_eq!(state.next_purpose(&plans, BLOCK), Some(BlockPurpose::Park));
        for purpose in [BlockPurpose::Park, BlockPurpose::Civic] {
            assert!(!state.advance_now(&plans, BLOCK, 9, purpose, BlockCause::Fire, &mut trace));
        }
        assert!(!state.apply_cause(&plans, BLOCK, BlockCause::Scheduled, 9, &mut trace));
        state.begin_day(&plans, 9, &mut trace);
        assert!(trace.take().is_empty(), "{stage}");
        assert_eq!(state.calm_blocks(&plans), [BLOCK]);
        assert_eq!(state.to_data(), record(&[(3, 2, kept)], &[]));
    }
}

#[test]
fn a_stage_just_before_the_arc_counts_from_its_end() {
    let plans = two_steps();
    let state = restored_at_stage("-1");
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Civic);
    assert_eq!(
        state.next_purpose(&plans, BLOCK),
        Some(BlockPurpose::Forest)
    );
    let mut state = restored_at_stage("-2");
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Forest);
    let mut trace = RunTrace::new();
    state.begin_day(&plans, 9, &mut trace);
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Civic);
    assert_eq!(trace.take().len(), 3, "back to the start and on to the end");
}

#[test]
fn a_stage_past_the_end_of_the_arc_reads_as_its_last_step_and_takes_none() {
    let plans = two_steps();
    let mut state = restored_at_stage("7.5");
    let mut trace = RunTrace::new();
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Civic);
    assert!(state.next_purpose(&plans, BLOCK).is_none());
    state.begin_day(&plans, 9, &mut trace);
    assert!(!state.apply_cause(&plans, BLOCK, BlockCause::Scheduled, 9, &mut trace));
    assert!(trace.take().is_empty());
    assert_eq!(state.to_data(), record(&[(3, 2, 7)], &[]));
}

/// The day's blocks move first and the day's park opens after, so the log says what the block was before.
#[test]
fn a_block_moves_before_its_park_is_opened_for_the_day() {
    let mut plan = BlockPlan::of(BlockPurpose::Park)
        .then(BlockPurpose::BoardedUp, 5, BlockCause::Scheduled)
        .then(BlockPurpose::Civic, 12, BlockCause::Scheduled);
    plan.force_open_on(12);
    let plans: BlockPlans = [(BLOCK, plan)].into_iter().collect();
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    state.begin_day(&plans, 12, &mut trace);
    let told: Vec<String> = trace.take().into_iter().map(|note| note.text).collect();
    assert_eq!(
        told,
        [
            "block (3,2) park -> boarded_up (scheduled)",
            "block (3,2) boarded_up -> civic (scheduled)"
        ]
    );
    assert_eq!(state.purpose_of(&plans, BLOCK), BlockPurpose::Park);
}
