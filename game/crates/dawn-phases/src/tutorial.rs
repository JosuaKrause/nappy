//! The lessons of the first two days. Replaces `src/events/model/dawn_phases/dawn_tutorial.gd`.

use crate::{Given, Made};
use base::sort::sort_custom;
use base::{Cell, CellRect, OrderedSet, StreetLattice, run_trace};
use facts::{TutorialRoute, WorldMap};
use ports::{JudgeAsk, PlaceJudge};
use rows::EventDef;
use rows::tutorial_lessons::{From, Sidewalk, Slot};
use std::rc::Rc;

/// **Each lesson stands on the sidewalk of its street, and every other place of the route is drawn empty.** A lesson no tile
/// of its sidewalk takes is not placed, and the log says so. They stand outside the bags, since a lesson that comes only when
/// the draw agrees is none. Once they stand, nothing placed later may be loud on the route's quiet ground.
pub(crate) fn stand_the_lessons(given: &Given<'_>, made: &mut Made) {
    let Some(route) = given.tutorial else {
        return;
    };
    let day = given.day();
    let asked = JudgeAsk {
        takes_the_roomiest: true,
        keeps_routes_on_the_run: true,
        ..given.judge_ask()
    };
    let mut judge = made.judge(given, &asked);
    for slot in route.lesson_slots() {
        let Some(row) = given.heated(slot.row_id()) else {
            continue;
        };
        let tiles = tiles_for(given, route, slot);
        let stood = stand(given, made, &mut *judge, &row.for_day(day), &tiles);
        let what = stood.map_or_else(
            || "has no tile of its slot the day's rules allow".to_owned(),
            |tile| format!("at {}", run_trace::tile(tile)),
        );
        let text = format!("day {day}'s tutorial: {} {what}", slot.row_id());
        made.note("plan", text);
    }
    let quiet = route.quiet_ground();
    made.keep_quiet(
        quiet
            .into_iter()
            .map(|unit| given.city.tile_rect_to_world(unit))
            .collect(),
    );
    let past_the_first = route.units_past_the_first_block();
    let empty: OrderedSet<CellRect> = past_the_first
        .into_iter()
        .chain(route.left_open_units())
        .collect();
    for id in made.book().open() {
        let place = made.book().get(id);
        if place.is_some_and(|place| empty.has(&place.part_of())) {
            made.book_to_write().record(id, None);
        }
    }
}

/// The tiles of the slot's sidewalk, the nearest first to its middle or to the junction she comes by, ties in reading order.
/// None where the route has no such street.
fn tiles_for(given: &Given<'_>, route: &TutorialRoute, slot: &Slot) -> Vec<Cell> {
    let map = given.city.map;
    let lattice: &StreetLattice = map.lattice();
    let streets = route.lesson_streets();
    let Some(street) = usize::try_from(slot.street())
        .ok()
        .and_then(|line| streets.get(line))
    else {
        return Vec::new();
    };
    let Some(street) = map.street_network().by_key(*street) else {
        return Vec::new();
    };
    let band = match slot.sidewalk() {
        Sidewalk::Line => route.line_sidewalk(street),
        Sidewalk::Far => route.far_sidewalk(street),
    };
    let from = match slot.from() {
        From::Middle => band.center().to_vec2(),
        From::ArrivalBox => lattice.box_middle(route.arrives_at(street)),
    };
    let mut tiles = map.rect_tiles(band);
    sort_custom(&mut tiles, |&a, &b| {
        let one = (a.to_vec2() - from).length_squared();
        let other = (b.to_vec2() - from).length_squared();
        one < other || one == other && (a.y < b.y || a.y == b.y && a.x < b.x)
    });
    tiles
}

/// Stands `row` on the first of `tiles` that is its ground today and that the rules allow; answers the tile it stands on.
fn stand(
    given: &Given<'_>,
    made: &mut Made,
    judge: &mut dyn PlaceJudge,
    row: &Rc<EventDef>,
    tiles: &[Cell],
) -> Option<Cell> {
    let offers = made.ground().offers_for(row, None);
    let own: OrderedSet<Cell> = offers.iter().map(|(tile, _)| *tile).collect();
    for &tile in tiles.iter().filter(|tile| own.has(tile)) {
        let Some(id) = made.book().holding(tile, given.city.tile_at(tile)) else {
            continue;
        };
        let Some(place) = made.book().get(id).filter(|place| place.is_open()) else {
            continue;
        };
        if let Some(plan) = judge.offer_on(given.city, row, place, &[tile], &made.placed()) {
            let at = given.tile_of(plan.placed_at());
            made.stand_at(plan, id);
            return Some(at);
        }
    }
    None
}

#[cfg(test)]
mod tests;
