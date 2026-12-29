//! A row stood by somebody who names its place: the resistance's roadblock across a section, and the rows of a scene
//! recipe. Replaces `across_the_section()`, `street_ground()` and `recipe_placement()` of
//! `src/events/model/event_scheduler.gd`.

use crate::draw::ROUTES_STAY_ON_THE_RUN;
use crate::spoilers::nearest_first;
use base::{Cell, CellRect, OrderedMap, Random, TileType, Vec2};
use facts::plan::placing::is_on_the_main_road;
use facts::{CityNow, EventPlan, Location, Segment, WorldMap};
use ports::{BuildAsk, BuildsPlans, GroundForRows, PlaceBook, RoomOnTheStreet, stands_over_a_foot};
use rows::event_def::SpawnMode;
use rows::event_rules::{clearance_around_her, role_for};
use rows::{EventDef, resistance_steps};
use std::rc::Rc;

/// **`row`, which spans the street, stood across `section`** on the road tile nearest its middle that is over no tree's or
/// lamp's foot. None on the main road, and none where no tile is. Nothing else is judged: it takes the place of all the
/// section held.
pub fn across_the_section(
    row: &Rc<EventDef>,
    builds: &dyn BuildsPlans,
    city: CityNow<'_>,
    section: &Location,
    draws: &mut Random,
) -> Option<EventPlan> {
    if is_on_the_main_road(city.map, section) {
        return None;
    }
    let mut roads = city.map.rect_tiles(section.tiles());
    roads.retain(|tile| city.tile_at(*tile) == TileType::Road);
    let order = nearest_first(&roads, city.world_to_tile(section.center()));
    order.into_iter().find_map(|tile| {
        let plan = builds.build(city, &on(row, tile, CellRect::default()), draws)?;
        (!stands_over_a_foot(city, plan.row(), plan.placed_at(), plan.faces())).then_some(plan)
    })
}

fn on(row: &Rc<EventDef>, tile: Cell, within: CellRect) -> BuildAsk {
    BuildAsk {
        row: Rc::clone(row),
        tile,
        within,
        passes_todays_bodies: false,
    }
}

/// The tiles of one street a row may stand on, each as often as the day's ground offers it, none so near where she starts
/// that she would stand in the row's body or its deadly field.
pub fn street_ground(
    city: CityNow<'_>,
    ground: &dyn GroundForRows,
    segment: &Segment,
    row: &Rc<EventDef>,
    she_starts_at: Vec2,
) -> Vec<Cell> {
    let offers: OrderedMap<Cell, f64> = ground.offers_for(row, None).iter().copied().collect();
    let clear = clearance_around_her(row);
    let mut found = Vec::new();
    for tile in city.map.rect_tiles(segment.tile_rect()) {
        if let Some(&times) = offers.get(&tile)
            && city.tile_to_world(tile).distance_to(she_starts_at) > clear
        {
            found.extend(std::iter::repeat_n(tile, times as usize));
        }
    }
    found
}

/// A row a scene recipe names, and what it is judged by: the scene's ground, places and rules, made once for all its rows.
#[derive(Clone, Copy)]
pub struct RecipeRow<'a> {
    pub row: &'a Rc<EventDef>,
    pub day: i64,
    /// The middle of the tile it stands on.
    pub at: Vec2,
    pub seed: i64,
    pub already: &'a [EventPlan],
    pub standing: &'a [EventPlan],
    pub ground: &'a dyn GroundForRows,
    pub builds: &'a dyn BuildsPlans,
    pub book: &'a dyn PlaceBook,
}

/// **The row at the place its tile names, or why it cannot stand there.** One place is asked once: a scene that cannot be
/// laid as it is written fails, and nothing is moved.
pub fn recipe_placement(
    asked: &RecipeRow<'_>,
    city: CityNow<'_>,
    rules: &mut dyn RoomOnTheStreet,
) -> Result<EventPlan, String> {
    let RecipeRow { day, at, .. } = *asked;
    let id = asked.row.id();
    if !asked.row.available_on(day) || asked.row.spawn_mode_on(day) != SpawnMode::Map {
        return Err(format!("{id} is not placed on the map on day {day}"));
    }
    let row = asked.row.for_day(day);
    let tile = city.world_to_tile(at);
    let named = base::words::cell(tile);
    if !city.tile_to_world(tile).is_equal_approx(at) {
        return Err(format!("{id} is not at the middle of a tile"));
    }
    let place = asked
        .book
        .holding(tile, city.tile_at(tile))
        .and_then(|id| asked.book.get(id));
    let Some(place) = place else {
        return Err(format!("no location holds tile {named}"));
    };
    // The ground of the role the row takes today: a wall's is never a tile a route runs along.
    let role = role_for(&row, day);
    let is_offered = place.takes(city.tile_at(tile))
        && asked
            .ground
            .offers_for_role(&row, role)
            .iter()
            .any(|(offered, _)| *offered == tile);
    if !is_offered && !asked.ground.fronts_short_of_road(&row).contains(&tile) {
        return Err(format!(
            "the location holding tile {named} does not take {id} there"
        ));
    }
    let beside = resistance_steps::guarded_row_on(day);
    let run = if row.is_drawn_by_units(day, beside) && ROUTES_STAY_ON_THE_RUN {
        place.run()
    } else {
        CellRect::default()
    };
    let mut draws = Random::new(asked.seed);
    let built = asked.builds.build(city, &on(&row, tile, run), &mut draws);
    let Some(mut plan) = built else {
        return Err(format!("{id} cannot be built on tile {named}"));
    };
    let among: Vec<&EventPlan> = asked.already.iter().chain(asked.standing).collect();
    if rules.room(city, &plan, role, tile, &among).room == f64::NEG_INFINITY {
        return Err(format!("the day's rules refuse {id} on tile {named}"));
    }
    plan.give_role(rules.role_it_takes(city, &plan, role));
    Ok(plan)
}

#[cfg(test)]
mod tests;
