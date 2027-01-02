//! **Who and what is in the building, and where**: plans of the catalogue's rows, run by the day's events as any other
//! plan is. Replaces `src/finale/building_plan.gd`.
//!
//! At most one of each: the fire on the left stairs, the masked man on the right ones, the rat and the steam in the
//! basement, and the explosions outside. The two stairs belong together: the ceiling on her own floor sends her down the
//! left ones, the fire on them makes her cross the floor below, and the way past it has somebody on it. Nothing here is
//! drawn by chance, so a section she lost is the same one again.

use crate::building::Building;
use crate::layout::Door;
use base::floats::{fposmod, minf};
use base::{Cell, CellRect, Rect, UnshortenedGround, Vec2, tuning};
use facts::{EventPlan, WorldMap};
use rows::EventCatalogue;

/// How often each of the basement's vents blows, in seconds, in the order she meets them. No two share a factor in half
/// seconds, so the corridor is a puzzle and no rhythm; the shortest leaves two seconds of open corridor, and passing one
/// takes her half a second.
const STEAM_PERIODS: [f64; 3] = [4.0, 4.5, 5.5];

/// How far into their clocks the vents and the explosions are as she sets out, in seconds, so that what she finds in the
/// basement after walking there without a stop is what the corridor was found fair at.
const CLOCKS_AHEAD: f64 = 5.4;

/// How far down his line the masked man starts, in px, where one who runs still gets by him and one who walks does not.
const PURSUER_STARTS_DOWN: f64 = 50.0;

/// The steps below the fire that burn with it, in px: how far down, and how far to the left of its tile.
const BURNS_DOWN: f64 = 110.0;
const BURNS_ASIDE: f64 = 4.0 * tuning::TILE_SIZE as f64;

/// How far up from the fire's middle the edge lies that leads her past it, in px: one more than its body reaches, so that
/// she has the edge alone against her, and never the edge and the round of the fire at once.
const EDGE_ABOVE: f64 = 31.0;
/// How far to the left of the fire's tile that edge goes, in px: into the side of the flight, so that no line on the
/// stairs comes down below it.
const EDGE_ASIDE: f64 = 2.0 * tuning::TILE_SIZE as f64;

/// How long after she is off the masked man's stairs an explosion that fell due on them comes, in seconds.
const EXPLOSION_AFTER_THE_STAIRS: f64 = 1.0;

/// The building's plans in the order they come into the world.
pub(crate) fn plans(rows: &EventCatalogue, building: &Building) -> Vec<EventPlan> {
    let mut plans = Vec::new();
    if let Some(tile) = fire_tile(building) {
        let at = building.tile_to_world(tile);
        plans.push(EventPlan::new(rows.building_fire(), at, &[]));
    }
    plans.extend(the_masked_man(rows, building));
    plans.extend(the_basement(rows, building));
    plans.push(the_explosions_outside(rows, building));
    plans
}

/// The tile the fire stands on: one further in than the first floor's landing of the left stairs, so that it closes the
/// flight down and neither door. A walk that takes the way past it keeps off this tile. The flight from above leads onto it
/// as well as onto the landing, which is what [`before_the_fire`] is for.
fn fire_tile(building: &Building) -> Option<Cell> {
    let landing = building.plan.place("stairwell_left:landing_first")?;
    let tile = landing + Cell::DOWN;
    building.is_walkable(tile).then_some(tile)
}

/// **The ground before the fire, whose level upper edge leads her past it**, and which stops her alone. On a flight she
/// keeps the line she came onto it by, and the lower ones run straight into the fire: against its round body she would
/// stand there, with no key but the one back up. Along this edge she goes on to the landing from every line, and ends below
/// the door, no nearer the fire than who comes down the middle.
pub(crate) fn before_the_fire(building: &Building) -> Option<Rect> {
    let tile = fire_tile(building)?;
    let fire = building.tile_rect_to_world(CellRect::at(tile, Cell::ONE));
    let edge = building.tile_to_world(tile).y() - EDGE_ABOVE;
    Some(Rect::new(
        fire.position.x() - EDGE_ASIDE,
        edge,
        fire.size.x() + EDGE_ASIDE,
        fire.end().y() - edge,
    ))
}

/// **The steps below the fire, which stop her alone**: who comes up from the lobby is held below the lowest flame and sees
/// the fire whole. Nothing needs them, since the way out leaves these stairs by the door above the fire.
pub(crate) fn burning_steps(building: &Building) -> Option<Rect> {
    let fire = building.tile_rect_to_world(CellRect::at(fire_tile(building)?, Cell::ONE));
    Some(Rect::new(
        fire.position.x() - BURNS_ASIDE,
        fire.end().y(),
        fire.size.x() + BURNS_ASIDE,
        BURNS_DOWN,
    ))
}

/// The masked man, who runs down the right stairs from the top each time she steps through the door to their middle. He
/// sets off as she steps onto that door's sill, before the black has lifted, so nothing appears in her view.
fn the_masked_man(rows: &EventCatalogue, building: &Building) -> Option<EventPlan> {
    let line = building.run_down_the_right_stairs();
    let line = from_further_on(line, PURSUER_STARTS_DOWN, building.ground_rule().travel());
    let way_in: &Door = building.plan.door("hallway_first:right")?;
    let row = rows.by_id("masked_pursuer")?;
    if line.len() < 2 {
        return None;
    }
    let mut man = EventPlan::new(&row, line[0], &line);
    man.come_whenever_she_steps_on(
        building.tile_rect_to_world(CellRect::at(way_in.tile, Cell::ONE)),
    );
    Some(man)
}

/// `line` from `on` px along it, its last leg never cut away whole.
fn from_further_on(mut line: Vec<Vec2>, on: f64, ground: &UnshortenedGround) -> Vec<Vec2> {
    let mut left = on;
    while line.len() > 1 {
        let leg = ground.length(line[1] - line[0]);
        if leg > left || line.len() == 2 {
            line[0] = line[0].lerp(line[1], minf(left / leg, 0.5));
            break;
        }
        left -= leg;
        line.remove(0);
    }
    line
}

/// The rat a third of the way along the corridor, and a vent on each of its narrows.
fn the_basement(rows: &EventCatalogue, building: &Building) -> Vec<EventPlan> {
    let walk = building.basement_walk();
    let mut plans = Vec::new();
    if walk.len() < 4 {
        return plans;
    }
    let rat_at = building.tile_to_world(walk[walk.len() / 3]);
    plans.push(EventPlan::new(rows.building_rat(), rat_at, &[]));
    let narrows = &building.plan.narrows;
    let Some(steam) = rows.by_id("basement_steam") else {
        return plans;
    };
    let count = narrows.len() as f64;
    for (index, (tile, period)) in narrows.iter().zip(STEAM_PERIODS).enumerate() {
        let mut vent = EventPlan::new(&steam, building.tile_to_world(*tile), &[]);
        vent.come_again_every(period);
        vent.come_first_in(fposmod(
            period * (index + 1) as f64 / count - CLOCKS_AHEAD,
            period,
        ));
        plans.push(vent);
    }
    plans
}

/// The explosions outside, each where she is when it comes. None comes on the masked man's stairs, where she has him alone
/// to see and there is no window: the first is owed to her until she is off them.
fn the_explosions_outside(rows: &EventCatalogue, building: &Building) -> EventPlan {
    let row = rows.explosion_outside();
    let mut bang = EventPlan::new(row, Vec2::INF, &[]);
    bang.come_where_she_stands();
    bang.come_first_in(row.comes_again_every() - CLOCKS_AHEAD);
    bang.arrive_aged(row.telegraphs_for());
    bang.stay_off(
        building.tile_rect_to_world(building.right_stairs()),
        EXPLOSION_AFTER_THE_STAIRS,
    );
    bang
}

#[cfg(test)]
mod tests;
