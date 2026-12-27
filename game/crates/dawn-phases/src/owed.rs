//! What her walk is owed and dawn gives no place. Replaces `dawn_one_shots.gd`, `dawn_moments.gd` and `dawn_lesson.gd` of
//! `src/events/model/dawn_phases/`.

use crate::{Given, Made};
use base::{EventKind, Vec2, tuning};
use facts::EventPlan;
use rows::event_def::SpawnMode;
use rows::event_rules::role_for;
use rows::{EventDef, placement_density};
use std::rc::Rc;

/// The moments' stream of draws.
const SALT: i64 = 7;

/// `row` with no place, which is given while she walks.
fn without_a_place(row: &Rc<EventDef>) -> EventPlan {
    EventPlan::new(row, Vec2::INF, &[])
}

/// **Every one-shot the run has not spent**, whichever way she goes. It is spent where it becomes real, so a day lost before
/// she met it owes it again.
pub(crate) fn owe_the_one_shots(given: &Given<'_>, made: &mut Made) {
    for row in given.catalogue_rows(EventKind::OneShot) {
        if given.spent_one_shots.iter().any(|spent| spent == row.id()) {
            continue;
        }
        let mut owed = without_a_place(&row);
        owed.give_role(role_for(&row, given.day()));
        made.add(owed);
        let text = format!(
            "one-shot {}: owed to her walk, sited when her heading is clear",
            row.id()
        );
        made.note("roll", text);
    }
}

/// **The moments of the day**, as many as the density's table gives its act: rows sent at her or ahead of her, each drawn by
/// its weight and at most as often as it may come in a day. Where each happens is the director's.
pub(crate) fn owe_the_moments(given: &Given<'_>, made: &mut Made) {
    let day = given.day();
    let mut draws = given.stream(SALT);
    let mut rows = given.catalogue_rows(EventKind::Recurring);
    rows.retain(|row| {
        let mode = row.spawn_mode_on(day);
        mode == SpawnMode::AheadOfPlayer || mode == SpawnMode::TowardPlayer || row.is_sent_ahead()
    });
    let mut owed = vec![0; rows.len()];
    for _ in 0..placement_density::moments_on(day) {
        let mut open = Vec::new();
        let mut total = 0.0;
        for (line, row) in rows.iter().enumerate() {
            if owed[line] < row.most_in_a_day() {
                open.push(line);
                total += row.drawn_as_often();
            }
        }
        let Some(&last) = open.last() else {
            return;
        };
        let mut roll = draws.randf() * total;
        let chosen = open.into_iter().find(|&line| {
            roll -= rows[line].drawn_as_often();
            roll <= 0.0
        });
        let chosen = chosen.unwrap_or(last);
        owed[chosen] += 1;
        made.add(without_a_place(&rows[chosen]));
    }
}

/// **The day the run is taught owes her a pursuit**, whatever the draws gave: a lesson that comes only when the dice agree is
/// no lesson.
pub(crate) fn owe_the_run_lesson(given: &Given<'_>, made: &mut Made) {
    let day = given.day();
    if day != tuning::RUN_TAUGHT_DAY || made.events().has_a_pursuit() {
        return;
    }
    let rows = given.rows.available_on(day, given.heat);
    let teaches =
        |row: &&Rc<EventDef>| row.pursues() && row.spawn_mode_on(day) == SpawnMode::AheadOfPlayer;
    if let Some(row) = rows.iter().find(teaches) {
        made.add(without_a_place(row));
        let text = format!(
            "day {day} owes no pursuit, so the run lesson is added: {}",
            row.id()
        );
        made.note("plan", text);
    }
}

#[cfg(test)]
mod tests;
