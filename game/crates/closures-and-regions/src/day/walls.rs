//! The walls and doors of a day, on the boundary between two regions. Replaces the day half of
//! `src/routes/region_planner.gd`.
//!
//! **A boundary street the routes cross, or the main road, is a door**: a hut on each sidewalk and a gate over the road.
//! Every other one is a wall, and so is a through-alley that would let her cross.

use super::DayToPlan;
use crate::regions::{alley_borders, region_at};
use base::{CellRect, FrontPlaces, GroundShape, Vec2};
use facts::map::street_network::Segment;
use facts::plan::barriers::{
    alley_mouth_body_reach, alley_mouth_wall, lights_in_a_wall, place_hard_on, sealed_draft,
    sealed_variant,
};
use facts::{CityMap, CityNow, EventPlan, GateState, RegionPlan, WorldMap};
use rows::EventCatalogue;

/// The row whose bodies are a wall.
const WALL_ROW: &str = "roadblock";

/// The row that stands on a door's road, and the one on each of its sidewalks.
const GATE_ROW: &str = "checkpoint_gate";
const HUT_ROW: &str = "checkpoint_hut";

/// Which of a door's three places is the road's.
const ROAD_PLACE: usize = 1;

pub(super) fn plan(
    day: DayToPlan<'_>,
    rows: &EventCatalogue,
    city: CityNow<'_>,
    house_doors: Option<&FrontPlaces>,
) -> RegionPlan {
    let mut plan = RegionPlan::new();
    if !day.spec.region_wall_stands() {
        return plan;
    }
    let map = city.map;
    for segment in map.boundary_segments() {
        if day.tree.is_on_the_tree(segment.key()) || map.is_main_road_segment(segment) {
            stand_door(rows, city, segment, &mut plan);
        } else {
            plan.add_wall(*segment);
        }
    }
    for &lot in map.alley_lots() {
        if is_a_crossing(city, lot) {
            plan.add_walled_alley(lot);
        }
    }
    for segment in plan.wall_segments().to_vec() {
        let wall = place_hard_on(
            rows,
            city,
            &segment,
            WALL_ROW,
            wall_end(city, &segment),
            house_doors,
        );
        let lights = lights_in_a_wall(city, &segment, &wall);
        plan.add_wall_plans(wall);
        plan.take_down_lights(&lights);
    }
    // Only the street doors: the alley's walls are not yet among them.
    let street_doors = plan.door_plans().to_vec();
    for lot in plan.walled_alleys().to_vec() {
        if alley_borders(city, lot).is_none() {
            continue;
        }
        let runs_up = lot.size.x < lot.size.y;
        for at_start in [true, false] {
            plan.add_wall_plan(alley_wall(rows, map, lot, runs_up, at_start, &street_doors));
        }
    }
    plan
}

/// Which end of a wall's street the wall stands at: by default the lower region's.
fn wall_end(city: CityNow<'_>, segment: &Segment) -> bool {
    city.map.wall_stands_at_a(
        segment.key(),
        region_at(city, segment.a()) < region_at(city, segment.b()),
    )
}

/// Whether the alley in `lot` comes out in two regions, so that walking it would get round the wall.
fn is_a_crossing(city: CityNow<'_>, lot: CellRect) -> bool {
    let Some((key_a, key_b)) = alley_borders(city, lot) else {
        return false;
    };
    let network = city.map.street_network();
    let ground = |key| {
        let segment = network.by_key(key).expect("found by its key above");
        ground_of_an_end(city, segment)
    };
    let a = ground(key_a);
    let b = ground(key_b);
    a >= 0 && b >= 0 && a != b
}

/// The region of the ground an alley's mouth opens on: the street's, or, where the city has no street there, that of the
/// one junction the ground still reaches; -1 where neither says.
fn ground_of_an_end(city: CityNow<'_>, segment: &Segment) -> i64 {
    let map = city.map;
    if map.has_street(segment.key()) {
        return map.ground_region_of(segment).unwrap_or(-1);
    }
    let rect = segment.tile_rect();
    let (near_a, near_b) = if segment.is_horizontal() {
        let y = rect.position.y + rect.size.y / 2;
        (
            base::Cell::new(rect.position.x, y),
            base::Cell::new(rect.end().x - 1, y),
        )
    } else {
        let x = rect.position.x + rect.size.x / 2;
        (
            base::Cell::new(x, rect.position.y),
            base::Cell::new(x, rect.end().y - 1),
        )
    };
    match (city.is_walkable(near_a), city.is_walkable(near_b)) {
        (true, false) => region_at(city, segment.a()),
        (false, true) => region_at(city, segment.b()),
        _ => -1,
    }
}

/// A door on `segment`: its two huts and its gate, whose boom never lowers for cars on the main road.
pub(super) fn stand_door(
    rows: &EventCatalogue,
    city: CityNow<'_>,
    segment: &Segment,
    plan: &mut RegionPlan,
) {
    plan.add_door(*segment);
    let places = city.map.door_positions(segment);
    let axis = if segment.is_horizontal() {
        Vec2::RIGHT
    } else {
        Vec2::DOWN
    };
    let gate = plan.add_gate(GateState::new(
        places[ROAD_PLACE],
        !city.map.is_main_road_segment(segment),
    ));
    for (index, place) in places.into_iter().enumerate() {
        let id = if index == ROAD_PLACE {
            GATE_ROW
        } else {
            HUT_ROW
        };
        let row = sealed_variant(&rows.by_id(id).expect("the door's rows are rows"), true);
        let mut body = EventPlan::new(&row, place, &[]);
        body.face(axis);
        if index == ROAD_PLACE {
            body.stand_as_the_boom_of(gate);
        }
        body.stand_as_a_door();
        plan.add_door_plan(body);
    }
}

/// One of the two bodies that wall a crossing alley, with its guard only on the side of its own street.
fn alley_wall(
    rows: &EventCatalogue,
    map: &CityMap,
    lot: CellRect,
    runs_up: bool,
    at_start: bool,
    doors: &[EventPlan],
) -> EventPlan {
    let wall = rows.by_id(WALL_ROW).expect("the wall's row is a row");
    let mut draft = sealed_draft(&wall, true);
    draft.body = wall
        .body()
        .reshaped(GroundShape::point(alley_mouth_body_reach(
            map.lattice(),
            runs_up,
        )));
    draft.look = wall.look().guarded_on(&[if at_start { -1 } else { 1 }]);
    alley_mouth_wall(map, lot, runs_up, at_start, &draft.build(), doors)
}

#[cfg(test)]
mod tests;
