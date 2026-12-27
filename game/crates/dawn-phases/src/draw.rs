//! The draw of every open place, prepared. Replaces `src/events/model/dawn_phases/dawn_draw.gd`.

use crate::{Given, Made};
use base::{EventKind, Vec2};
use facts::PlanId;
use ports::{DrawAsk, JudgeAsk};
use rows::{EventDef, resistance_steps};
use std::rc::Rc;

/// Whether a drawn row's route is cut at the end of its place's own street.
pub(crate) const ROUTES_STAY_ON_THE_RUN: bool = true;

/// **Makes the draw of the day's units, which goes on while she walks**: each comes out the same whenever it is drawn. A walk
/// drawn before she sets off is drawn here, whole, with its routes uncut, since each unit sees all drawn before it.
pub(crate) fn prepare_the_draw(given: &Given<'_>, made: &mut Made) {
    let is_whole = given.spec.draws_before_she_sets_off();
    let rows = rows_of(given);
    let asked = JudgeAsk {
        she_starts_at: Some(given.she_starts_at()),
        keeps_routes_on_the_run: ROUTES_STAY_ON_THE_RUN && !is_whole,
        passes_todays_bodies: true,
        ..given.judge_ask()
    };
    let judge = made.judge(given, &asked);
    let placed: Vec<PlanId> = (0u32..)
        .map(PlanId)
        .take(made.events().placements().len())
        .collect();
    let first = PlanId(u32::try_from(placed.len()).expect("a day holds hundreds of plans"));
    let asked = DrawAsk {
        spec: given.spec,
        seed: given.seed,
        rows: &rows,
        placed: &placed,
        corridor: given.corridor(),
    };
    let maker = given.makes_the_draw;
    let mut draw = maker.draw(given.city, &asked, made.book(), judge, given.makes_bags);
    if is_whole {
        let units = draw.undrawn_within(Vec2::ZERO, f64::INFINITY).len();
        let among = made.placed().into_iter().cloned().collect::<Vec<_>>();
        let among: Vec<_> = among.iter().collect();
        let drawn = draw.draw_them_all(given.city, &among, first, made.book_to_write());
        let text = format!(
            "every unit drawn before she sets off: {units} units, {} rows",
            drawn.len()
        );
        made.note("plan", text);
        for plan in drawn {
            made.add(plan);
        }
    }
    made.hold_the_draw(draw);
}

/// The rows the marbles name: the walk's own bag's where it has one, else every row that comes again and again and that a unit
/// draws today. The roadblocks beside the routes have a phase of their own and no marble.
fn rows_of(given: &Given<'_>) -> Vec<Rc<EventDef>> {
    if !given.spec.walk_bag().is_empty() {
        let rows = given.spec.walk_bag_rows(given.rows);
        return rows.iter().map(|(_, row)| Rc::clone(row)).collect();
    }
    let beside_the_routes = resistance_steps::guarded_row_on(given.day());
    let rows = given.catalogue_rows(EventKind::Recurring);
    rows.iter()
        .filter(|row| row.is_drawn_by_units(given.day(), beside_the_routes))
        .map(|row| row.for_day(given.day()))
        .collect()
}

#[cfg(test)]
mod tests;
