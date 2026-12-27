//! The rows a day places for a reason of its own. Replaces `src/events/model/dawn_phases/dawn_scripted.gd` and
//! `src/events/model/scripted_phase.gd`.

use crate::{Given, Made};
use base::{Cell, EventKind, OrderedMap, Random, Vec2};
use facts::{EventPlan, Location};
use ports::{JudgeAsk, LocationId, PlaceJudge};
use rows::EventDef;
use rows::event_def::SpawnMode;
use rows::event_rules::role_for;
use std::rc::Rc;

/// The phase's stream of draws.
const SALT: i64 = 1;

/// **Each scripted row draws one of the day's open places** and takes it, by the rules every draw is judged by, so the draw
/// after passes over it. One sited while she walks is owed with no place.
pub(crate) fn stand_the_scripted_rows(given: &Given<'_>, made: &mut Made) {
    let rows = given.catalogue_rows(EventKind::Scripted);
    if rows.is_empty() {
        return;
    }
    let day = given.day();
    let asked = JudgeAsk {
        she_starts_at: Some(given.she_starts_at()),
        takes_the_roomiest: true,
        ..given.judge_ask()
    };
    let mut judge = made.judge(given, &asked);
    let mut draws = given.stream(SALT);
    for row in rows {
        if row.spawn_mode_on(day) == SpawnMode::Map {
            place(given, made, &mut *judge, &row.for_day(day), &mut draws);
        } else {
            made.add(EventPlan::new(&row, Vec2::INF, &[]));
        }
    }
}

/// `row` in one open place its ground takes, drawn by the place's weight. A place that takes nothing is passed over and the
/// draw goes on among the rest; where none is left the row does not happen.
fn place(
    given: &Given<'_>,
    made: &mut Made,
    judge: &mut dyn PlaceJudge,
    row: &Rc<EventDef>,
    draws: &mut Random,
) {
    let offers = made
        .ground()
        .offers_for_role(row, role_for(row, given.day()));
    let by_tile: OrderedMap<Cell, f64> = offers.iter().copied().collect();
    let mut pool: Vec<(LocationId, f64)> = Vec::new();
    for id in made.book().open() {
        let Some(place) = made.book().get(id) else {
            continue;
        };
        let weight = weight_in(given, place, &by_tile);
        if weight > 0.0 {
            pool.push((id, weight));
        }
    }
    while !pool.is_empty() {
        let mut total = 0.0;
        for (_, weight) in &pool {
            total += weight;
        }
        let mut pick = draws.randf() * total;
        let chosen = pool.iter().position(|(_, weight)| {
            pick -= weight;
            pick < 0.0
        });
        let (id, _) = pool.remove(chosen.unwrap_or(pool.len() - 1));
        let place = made.book().get(id).expect("the book named it");
        if let Some(plan) = judge.offer(given.city, row, place, &made.placed()) {
            made.stand_at(plan, id);
            return;
        }
    }
}

/// How often the day's ground offers the row on the tiles of `place`, together.
fn weight_in(given: &Given<'_>, place: &Location, by_tile: &OrderedMap<Cell, f64>) -> f64 {
    let mut weight = 0.0;
    for tile in given.city.map.rect_tiles(place.tiles()) {
        if let Some(times) = by_tile.get(&tile)
            && place.takes(given.city.tile_at(tile))
        {
            weight += times;
        }
    }
    weight
}

#[cfg(test)]
mod tests;
