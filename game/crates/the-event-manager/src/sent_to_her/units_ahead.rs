//! The ground that is drawn as she comes near it, before she can see it: what is within reach of her at once, one unit
//! farther out in a step, and beyond that the draws worked out ahead for as long as a step may take.
//!
//! Replaces the units of `src/events/simulation/events_ahead.gd`.

use base::work_budgets::WORK_AHEAD_BUDGET_USEC;
use base::{Cell, Vec2, run_trace, tuning};
use facts::{EventPlan, PlanId};
use ports::{AroundHer, DaysPlans, DrawnStreet, Readiness, UnitId, WorkClock};

#[cfg(test)]
mod tests;

/// How far the world she is in stands round her.
const IN_THE_WORLD: f64 = tuning::EVENT_STREAM_RADIUS;

/// See the module.
#[derive(Clone, Debug, Default)]
pub(super) struct UnitsAhead {
    /// The tile she was asked about last. `None` where the next step has to ask again, whether she moved or not.
    asked_at: Option<Cell>,
    /// The tile from which every unit within reach was found worked out.
    all_ready_at: Option<Cell>,
    /// The way that is kept for a task, and the units round it.
    way: Vec<Cell>,
    round_the_way: Vec<UnitId>,
}

/// How long this step has worked ahead.
struct Spent<'a> {
    clock: &'a dyn WorkClock,
    began: i64,
}

impl Spent<'_> {
    fn is_over(&self) -> bool {
        self.clock.now() - self.began >= WORK_AHEAD_BUDGET_USEC
    }
}

impl UnitsAhead {
    /// One step. The plans that were drawn in it are the answer.
    pub(super) fn step(&mut self, around: &mut AroundHer<'_>) -> Vec<PlanId> {
        let spent = Spent {
            clock: around.clock,
            began: around.clock.now(),
        };
        let at = around.her.place;
        let tile = around.on.ground.world_to_tile(at);
        let mut drawn = Vec::new();
        if self.asked_at != Some(tile) {
            drawn = draw_what_is_wanted(at, around);
            let reach = IN_THE_WORLD + around.draw.draw_ahead();
            let is_more_wanted = !around.draw.undrawn_within(at, reach).is_empty();
            self.asked_at = (!is_more_wanted).then_some(tile);
        }
        if !spent.is_over() {
            self.work_the_units(at, tile, &spent, around);
            self.work_the_way(&spent, around);
        }
        drawn
    }

    fn work_the_units(
        &mut self,
        at: Vec2,
        tile: Cell,
        spent: &Spent<'_>,
        around: &mut AroundHer<'_>,
    ) {
        let Some(city) = around.on.ground.city() else {
            return;
        };
        let street = DrawnStreet {
            city,
            plans: &*around.on.plans,
            book: &*around.book,
        };
        let has_dropped_one = around.draw.read_one_again(street);
        if self.all_ready_at == Some(tile) && !has_dropped_one {
            return;
        }
        self.all_ready_at = None;
        let reach = IN_THE_WORLD + around.draw.draw_ahead() * 2.0;
        for unit in around.draw.undrawn_within(at, reach) {
            if !is_worked_out(unit, spent, street, around.draw) {
                return;
            }
        }
        self.all_ready_at = Some(tile);
    }

    /// The reach of the day is worked on, then the units round the way that is kept for a task.
    fn work_the_way(&mut self, spent: &Spent<'_>, around: &mut AroundHer<'_>) {
        let Some(city) = around.on.ground.city() else {
            return;
        };
        around.reach.work_ahead(city, &mut || spent.is_over());
        let Some(way) = around.reach.way_kept().filter(|way| !way.is_empty()) else {
            return;
        };
        if way != self.way {
            self.way = way.to_vec();
            self.round_the_way.clear();
            for point in ports::ground_round(way, &*around.on.ground) {
                for unit in around.draw.undrawn_within(point, around.draw.draw_ahead()) {
                    if !self.round_the_way.contains(&unit) {
                        self.round_the_way.push(unit);
                    }
                }
            }
        }
        let street = DrawnStreet {
            city,
            plans: &*around.on.plans,
            book: &*around.book,
        };
        for unit in &self.round_the_way {
            if spent.is_over() {
                return;
            }
            let middle = around
                .on
                .ground
                .tile_rect_to_world(around.draw.ground_of(*unit))
                .center();
            let is_drawn = !around.draw.undrawn_within(middle, 0.0).contains(unit);
            if !is_drawn && !is_worked_out(*unit, spent, street, around.draw) {
                return;
            }
        }
    }
}

/// Works on it until this step's time is over. True once it is worked out with time left.
fn is_worked_out(
    unit: UnitId,
    spent: &Spent<'_>,
    street: DrawnStreet<'_>,
    draw: &mut dyn ports::DawnsDraw,
) -> bool {
    draw.readiness(unit, street) == Readiness::Ready
        || (draw.work_towards(unit, street, &mut || spent.is_over()) && !spent.is_over())
}

/// Every unit within reach of what stands in the world, or where there is none, one of those farther out.
fn draw_what_is_wanted(at: Vec2, around: &mut AroundHer<'_>) -> Vec<PlanId> {
    let near = around.draw.undrawn_within(at, IN_THE_WORLD);
    if !near.is_empty() {
        return draw_these(&near, around);
    }
    let reach = IN_THE_WORLD + around.draw.draw_ahead();
    let Some(wanted) = around.draw.undrawn_within(at, reach).first().copied() else {
        return Vec::new();
    };
    let next = around.draw.next_towards(wanted);
    note_one_not_worked_out(next, at, around);
    draw_these(&[next], around)
}

/// Every unit within `reach` of `at`, at once: the plans they laid, `None` where nothing was left to draw.
pub(super) fn draw_round(at: Vec2, reach: f64, around: &mut AroundHer<'_>) -> Option<Vec<PlanId>> {
    let near = around.draw.undrawn_within(at, reach);
    (!near.is_empty()).then(|| draw_these(&near, around))
}

/// The next `few` units of those within `reach`, one at a time: each that touches another of lower rank waits for it, as in
/// [`draw_round`], so all of them come in that one's order.
pub(super) fn draw_a_few_round(
    at: Vec2,
    reach: f64,
    few: u32,
    around: &mut AroundHer<'_>,
) -> Option<Vec<PlanId>> {
    let mut all = None;
    for _ in 0..few {
        let Some(nearest) = around.draw.undrawn_within(at, reach).first().copied() else {
            break;
        };
        let next = around.draw.next_towards(nearest);
        let drawn = draw_these(&[next], around);
        all.get_or_insert_with(Vec::new).extend(drawn);
    }
    all
}

/// Those of `drawn` that are for her walk to place.
pub(super) fn for_her_walk(drawn: &[PlanId], plans: &dyn DaysPlans) -> Vec<PlanId> {
    let is_for_it = |id: &PlanId| {
        let plan = plans.plan(*id);
        !plan.is_placed() && plan.is_handed_to_her_walk()
    };
    drawn.iter().copied().filter(is_for_it).collect()
}

/// Draws them and shuts the ground of each to the day's reach.
fn draw_these(units: &[UnitId], around: &mut AroundHer<'_>) -> Vec<PlanId> {
    let mut all = Vec::new();
    for unit in units {
        let drawn = around.draw.draw(*unit, &mut around.on, &mut *around.book);
        if drawn.is_empty() {
            continue;
        }
        let plans = &*around.on.plans;
        let laid: Vec<&EventPlan> = drawn.iter().map(|id| plans.plan(*id)).collect();
        if let Some(city) = around.on.ground.city() {
            around.reach.shut_more(city, &laid);
        }
        all.extend(drawn);
    }
    all
}

/// A draw that was not ready in its step is what a player would feel as a hitch, so the log names it.
fn note_one_not_worked_out(unit: UnitId, at: Vec2, around: &mut AroundHer<'_>) {
    let Some(city) = around.on.ground.city() else {
        return;
    };
    let street = DrawnStreet {
        city,
        plans: &*around.on.plans,
        book: &*around.book,
    };
    let how_far = match around.draw.readiness(unit, street) {
        Readiness::Ready => return,
        Readiness::NotBegun => "not begun",
        Readiness::UnderWay => "under way",
        Readiness::Stale => "stale",
    };
    let text = format!(
        "{} is drawn on a tick with its draw {how_far}, {:.0}px from her at {}",
        around.draw.name_of(unit),
        around.draw.distance_from(unit, at),
        run_trace::tile(around.on.ground.world_to_tile(at)),
    );
    around.trace.note("ahead", text);
}
