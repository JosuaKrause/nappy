//! A thing the day itself placed that a task rides on: it is put into the world wherever she is, and stays there.

use base::{Vec2, tuning};
use facts::{EventId, PlanId};
use ports::AroundHer;

/// Where the day's own `row` stands that is within a tile of `at` and is not over.
pub(super) fn where_the_days_own_stands(
    row: &str,
    at: Vec2,
    around: &AroundHer<'_>,
) -> Option<Vec2> {
    the_plan(row, at, around).map(|plan| around.on.plans.plan(plan).placed_at())
}

/// The event of the plan of `row` that stands within a tile of `at` and is not over, kept in the world from now on. The
/// day's own and not a second one beside it, so that its noise is counted once.
pub(super) fn the_days_own(row: &str, at: Vec2, around: &mut AroundHer<'_>) -> Option<EventId> {
    let plan = the_plan(row, at, around)?;
    let event = around
        .events
        .of_plan(plan)
        .or_else(|| around.events.stream(&mut around.on, plan, true));
    around.on.plans.today_mut(plan).keep_in_the_world();
    event
}

fn the_plan(row: &str, at: Vec2, around: &AroundHer<'_>) -> Option<PlanId> {
    let plans = &*around.on.plans;
    plans.ids().iter().copied().find(|&id| {
        let plan = plans.plan(id);
        plan.is_placed()
            && !plans.today(id).is_spent()
            && plan.row_id() == row
            && plan.placed_at().distance_to(at) < tuning::TILE_SIZE as f64
    })
}
