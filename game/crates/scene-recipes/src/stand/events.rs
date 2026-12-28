//! The events a file names, each placed by the rule that places its kind on a day: a loudspeaker mast where the day's
//! masts may stand, one that is sent to her where the day would send it, any other on ground the day offers its row.

use super::escape::Escape;
use super::{Asked, NamedEvent, charging_refusal, hold_refusal, relentless_refusal};
use crate::value::{flag, int_or, list, number, object, text};
use base::floats::{maxf, to_whole};
use base::{Json, Random, TileType, Vec2, offscreen, tuning};
use dawn_draws::DawnDraws;
use dawn_phases::{RecipeRow, recipe_placement};
use facts::plan::placing::a_mast_may_stand;
use facts::{CityNow, EventPlan, RegionPlan, WorldMap};
use picture_tables::PlacementPictures;
use ports::{BuildAsk, BuildsPlans, MakesTheDraw, MakesTheRules, RulesAsk};
use rows::event_def::SpawnMode;
use rows::event_rules::added_mast_id;
use rows::{EventDef, resistance_steps};
use std::rc::Rc;
use street_judge::{PlanBuilder, StreetRules};

pub(super) fn stand(
    asked: &Asked<'_>,
    now: CityNow<'_>,
    (starts_at, region): (Vec2, &RegionPlan),
    escape: Option<&Escape>,
    plans: &mut Vec<EventPlan>,
    errors: &mut Vec<String>,
) -> Vec<NamedEvent> {
    let day = asked.day.spec.day_number();
    let doors: Vec<Vec2> = region
        .door_plans()
        .iter()
        .map(EventPlan::placed_at)
        .collect();
    let walk = asked.day.streets.walk();
    // The escape has no routes of a day, and its two ways are asked street by street ([`Escape::places`]).
    let corridor = walk.corridor().filter(|_| escape.is_none());
    let makes = StreetRules::new(Rc::new(PlacementPictures::new(Rc::new(
        asked.with.sizes.clone(),
    ))));
    let from_her_door = asked.day.spec.keeps_the_home_streets_clear();
    // Made once, with the seals on the ground: which tiles a row may stand on, and the places they lie in.
    let ground = makes.ground(now, corridor, from_her_door);
    let book = DawnDraws.book(now, walk);
    let mut named = Vec::new();
    for entry in list(asked.setup, "events") {
        let name = text(entry, "name");
        // The first event after anything was refused, here or before, ends the loop.
        let at = asked.position(entry.get("at"), errors);
        let (Some(at), true) = (at, errors.is_empty()) else {
            break;
        };
        if !asked.holds(at) {
            errors.push(format!("event {name} is outside authored bounds"));
            continue;
        }
        let Some(row) = asked.with.rows.by_id(text(entry, "row")) else {
            continue;
        };
        let heat = entry.get("heat").and_then(number);
        let row = heat.map_or_else(
            || Rc::clone(&row),
            |heat| asked.with.rows.heated(&row, to_whole(heat)),
        );
        let placed = if row.is_a_mast() {
            a_mast(&row, now, at, plans, &makes, day).ok_or_else(String::new)
        } else if let Some(escape) = escape {
            let seed = route_seed(entry);
            let ground = (&*ground, &makes);
            escape
                .places(asked, now, ground, &row, (at, starts_at), seed, plans)
                .ok_or_else(String::new)
        } else if row.spawn_mode_on(day) != SpawnMode::Map {
            let facing = object(asked.setup, "player").get("facing");
            let heading = heading(facing.and_then(Json::as_str).unwrap_or("south"));
            if let Some(plan) = sent_to_her(&row, now, at, (starts_at, heading), &doors, day) {
                Ok(plan)
            } else {
                errors.push(format!("event {name} fails its ordinary director siting"));
                continue;
            }
        } else {
            let mut rules = makes.room(
                now,
                &RulesAsk {
                    corridor,
                    leave_alone: asked.day.leave_alone,
                    doors: &doors,
                    keeps_the_main_road_open: !asked.day.spec.seals_off_the_main_road(),
                    judges_what_is_drawn: true,
                    ..RulesAsk::default()
                },
            );
            let of = RecipeRow {
                row: &row,
                day,
                at,
                seed: route_seed(entry),
                already: plans,
                standing: &[],
                ground: &*ground,
                builds: &PlanBuilder,
                book: &*book,
            };
            recipe_placement(&of, now, &mut *rules).map_err(|why| format!(": {why}"))
        };
        let mut plan = match placed {
            Ok(plan) => plan,
            Err(why) => {
                errors.push(format!(
                    "event {name} fails ordinary day/ground/route/spacing placement{why}"
                ));
                continue;
            }
        };
        let is_drawn = row.is_drawn_by_units(day, resistance_steps::guarded_row_on(day));
        let most = row.most_in_a_day();
        let same = |event: &&NamedEvent| plans[event.at].row_id() == row.id();
        if !is_drawn && most > 0 && named.iter().filter(same).count() as i64 >= most {
            errors.push(format!("event {name} exceeds the ordinary per-day cap"));
        }
        its_way(asked, entry, &plan, errors);
        let age = entry.get("age").and_then(number).unwrap_or(0.0);
        plan.arrive_aged(age);
        if age > plan.telegraphs_for() {
            errors.push(format!(
                "event {name}.age cannot skip active simulation; use playback warmup"
            ));
        }
        if row.is_a_mast() {
            let id = text(entry, "mast_id");
            if id.is_empty() {
                plan.stand_as_a_mast(&added_mast_id(plan.placed_at()));
            } else {
                plan.stand_as_a_mast(id);
            }
        }
        named.push(asked_of_it(entry, &row, &plan, plans.len(), errors));
        plans.push(plan);
    }
    named
}

/// The seed of the way the event takes, 1 where the file names none.
fn route_seed(entry: &Json) -> i64 {
    int_or(entry.get("route_seed"), 1)
}

/// What the file asks of the event beside standing there, with a refusal of each its row cannot do.
fn asked_of_it(
    entry: &Json,
    row: &EventDef,
    plan: &EventPlan,
    at: usize,
    errors: &mut Vec<String>,
) -> NamedEvent {
    let name = text(entry, "name");
    let placed = plan.row();
    for (field, why, id) in [
        ("hold", hold_refusal(row), row.id()),
        ("charging", charging_refusal(placed), placed.id()),
        ("relentless", relentless_refusal(placed), placed.id()),
    ] {
        if let (true, Some(why)) = (flag(entry, field), why) {
            errors.push(format!("event {name}.{field} is refused: row {id} {why}"));
        }
    }
    NamedEvent {
        name: name.to_owned(),
        at,
        is_held: flag(entry, "hold"),
        charges: flag(entry, "charging"),
        is_relentless: flag(entry, "relentless"),
    }
}

/// The way the file expects it to take is the one it takes, and the scene shows all of it.
fn its_way(asked: &Asked<'_>, entry: &Json, plan: &EventPlan, errors: &mut Vec<String>) {
    let name = text(entry, "name");
    // A point that names no place is told, and leaves the way another one than the file's.
    let expected: Vec<Option<Vec2>> = list(entry, "path")
        .iter()
        .map(|point| asked.position(Some(point), errors))
        .collect();
    let walked = plan.walks().iter().copied().map(Some);
    if !expected.is_empty() && !expected.iter().copied().eq(walked) {
        errors.push(format!(
            "event {name}.path is not its production route for route_seed"
        ));
    }
    for point in plan.walks() {
        if !asked.holds(*point) {
            errors.push(format!("event {name} route leaves the authored extent"));
        }
    }
}

fn heading(word: &str) -> Vec2 {
    match word {
        "north" => Vec2::UP,
        "east" => Vec2::RIGHT,
        "west" => Vec2::LEFT,
        _ => Vec2::DOWN,
    }
}

/// A mast on a day that has masts, at the middle of a sidewalk's or a square's tile that is open and held by nothing.
fn a_mast(
    row: &Rc<EventDef>,
    now: CityNow<'_>,
    at: Vec2,
    already: &[EventPlan],
    makes: &StreetRules,
    day: i64,
) -> Option<EventPlan> {
    let tile = now.world_to_tile(at);
    let is_ground = matches!(now.tile_at(tile), TileType::Sidewalk | TileType::Square);
    let mast = now.map.possible_door_points();
    if day < tuning::MAST_FIRST_DAY
        || !now.tile_to_world(tile).is_equal_approx(at)
        || !is_ground
        || now.today.is_closed(tile)
        || now.is_held_at(tile)
        || now.map.is_on_home_block(tile)
        || !a_mast_may_stand(row, at, now, &mast)
    {
        return None;
    }
    let ask = BuildAsk {
        row: Rc::clone(row),
        tile,
        within: base::CellRect::default(),
        passes_todays_bodies: false,
    };
    let plan = PlanBuilder.build(now, &ask, &mut Random::new(0))?;
    let among: Vec<&EventPlan> = already.iter().collect();
    let room = makes
        .room(now, &RulesAsk::default())
        .room(now, &plan, plan.role(), tile, &among);
    (room.room != f64::NEG_INFINITY).then_some(plan)
}

/// One that comes for her stands where the day would send it from: straight ahead of where she starts, as far off as its
/// warning needs, clear of the doors.
fn sent_to_her(
    row: &Rc<EventDef>,
    now: CityNow<'_>,
    at: Vec2,
    (starts_at, heading): (Vec2, Vec2),
    doors: &[Vec2],
    day: i64,
) -> Option<EventPlan> {
    if !row.available_on(day) || !row.pursues() {
        return None;
    }
    let closing = row.chase_speed() + tuning::WALK_SPEED;
    let ahead = starts_at + heading * offscreen::lead(heading, closing, row.warned_for());
    let is_passable = now.passable(now.world_to_tile(ahead), ports::mover_for(row));
    let keeps_off = tuning::CHECKPOINT_EVENT_GAP + maxf(row.field_reach(), 0.0);
    let is_clear = doors.iter().all(|door| door.distance_to(at) >= keeps_off);
    (is_passable && ahead.is_equal_approx(at) && is_clear)
        .then(|| EventPlan::new(row, at, &[ahead]))
}

#[cfg(test)]
mod tests;
