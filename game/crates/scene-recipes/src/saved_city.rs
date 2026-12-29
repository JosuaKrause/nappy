//! The saved city a stretch carries, read into the city it was saved from. Replaces `restore()` of
//! `src/city/recipe_city_context.gd`.

use crate::context::{pair, street_id};
use crate::schema::rect;
use crate::value::{int_or, list, text, whole_at};
use crate::words;
use base::{Cell, CellRect, Json, StreetId, StreetLattice, TileType};
use facts::map::blocks::PlanStep;
use facts::map::city_map::PowerStation;
use facts::{BlockLayout, BlockPlan, CityDraft, CityFacts, PrecinctSpan};

fn whole(value: Option<&Json>) -> i64 {
    int_or(value, 0)
}

fn rects(data: &Json, field: &str) -> Vec<CellRect> {
    list(data, field)
        .iter()
        .map(|value| rect(Some(value)))
        .collect()
}

/// The street of a checked key; only a hand's mistake that the checks let through has none.
fn street(value: Option<&Json>) -> StreetId {
    street_id(value).unwrap_or(StreetId {
        junction: Cell::new(-1, -1),
        runs_up: false,
    })
}

/// The city a saved one describes, `data` having passed `context::validate()` for the same `lattice`, and its street
/// trees. Its lamps are not in it: nothing stands at a stretch's crossings that the scene does not list.
pub(crate) fn restore(data: &Json, lattice: &StreetLattice) -> (CityDraft, Vec<Cell>) {
    let mut facts = CityFacts::nothing_laid(pair(data.get("size")));
    facts.seed = whole(data.get("seed"));
    facts.main_road = whole(data.get("main_road"));
    facts.home_block = pair(data.get("home_block"));
    facts.home_rect = rect(data.get("home_rect"));
    let station = rect(data.get("power_station"));
    if station.has_area() {
        facts.power_station = Some(PowerStation {
            blocks: station,
            door_street: street(data.get("power_station_door_key")),
            door: rect(data.get("power_station_door")),
        });
    }
    facts.tiles = tiles(data);
    facts.building_lots = rects(data, "building_rects");
    facts.front_yards = rects(data, "front_yard_rects");
    facts.big_buildings = rects(data, "big_buildings");
    facts.alleys = rects(data, "alley_rects");
    facts.squares = rects(data, "square_rects");
    facts.courtyards = rects(data, "courtyard_rects");
    for block in list(data, "blocks") {
        let at = pair(block.get("at"));
        facts.block_plans.insert(at, plan(block));
        facts.block_layouts.insert(at, layout(block.get("layout")));
    }
    // The old game keeps a span as a `Vector4i`, so each of its numbers is one of 32 bits.
    let part = |span: &Json, at: usize| i64::from(whole_at(Some(span), at) as i32);
    facts.precincts = list(data, "precincts")
        .iter()
        .map(|span| PrecinctSpan {
            runs_up: part(span, 0) == 1,
            corridor: part(span, 1),
            from_block: part(span, 2),
            to_block: part(span, 3),
        })
        .collect();
    facts.absent_streets = list(data, "absent_segments")
        .iter()
        .map(|key| street(Some(key)))
        .collect();
    facts.built_over = list(data, "built_over")
        .iter()
        .map(|entry| (street(entry.get("segment")), rect(entry.get("rect"))))
        .collect();
    facts.boundary_wall_at_a = list(data, "boundary_wall_at_a")
        .iter()
        .map(|entry| {
            let at_a = entry.get("at_a").and_then(Json::as_bool);
            (street(entry.get("segment")), at_a.unwrap_or(false))
        })
        .collect();
    facts.region_of_junction = list(data, "region_of_junction")
        .iter()
        .map(|region| whole(Some(region)) as i32)
        .collect();
    facts.region_has_calm = list(data, "region_has_calm")
        .iter()
        .map(|calm| whole(Some(calm)) != 0)
        .collect();
    let mut city = CityDraft::of_facts(facts, lattice, lattice.ground_rule());
    for zone in rects(data, "zones") {
        city.record_zone(zone.position, zone);
        for block in zone.cells() {
            city.record_zone_member(block, zone.position);
        }
    }
    let trees = list(data, "trees");
    let trees = trees.iter().map(|tree| pair(Some(tree))).collect();
    (city, trees)
}

fn tiles(data: &Json) -> Vec<u8> {
    let runs = list(data, "tiles").iter().filter_map(Json::as_list);
    runs.flatten()
        .flat_map(|run| {
            let word = run
                .as_list()
                .and_then(<[Json]>::first)
                .and_then(Json::as_str);
            let kind = word.and_then(|word| words::tile_type(&word.to_lowercase()));
            let length = usize::try_from(whole_at(Some(run), 1)).unwrap_or(0);
            std::iter::repeat_n(kind.unwrap_or(TileType::Building) as u8, length)
        })
        .collect()
}

/// The arc of a saved block. What day its first step is on and why says nothing: a block begins as it.
fn plan(block: &Json) -> BlockPlan {
    let steps: Vec<PlanStep> = list(block, "steps")
        .iter()
        .filter_map(|step| {
            let word = |at: usize| Some(step.as_list()?.get(at)?.as_str()?.to_lowercase());
            Some(PlanStep::new(
                words::purpose(&word(0)?)?,
                whole_at(Some(step), 1),
                words::cause(&word(2)?)?,
            ))
        })
        .collect();
    let (first, later) = steps.split_first().expect("a checked arc has a step");
    let mut plan = BlockPlan::of(first.becomes());
    for step in later {
        plan.append_step(step);
    }
    plan.force_open_on(whole(block.get("forced_open_on")));
    plan
}

fn layout(saved: Option<&Json>) -> BlockLayout {
    let mut layout = BlockLayout::new();
    let Some(saved) = saved else {
        return layout;
    };
    layout.carve_open_ground(rect(saved.get("open_rect")));
    layout.carve_playground(rect(saved.get("playground")));
    layout.carve_square(rect(saved.get("square")));
    layout.carve_alley(rect(saved.get("alley")));
    let first = rect(saved.get("passage"));
    for passage in std::iter::once(first).chain(rects(saved, "more_passages")) {
        if passage.has_area() {
            layout.carve_passage(passage);
        }
    }
    if let Some(kind) = words::monument(&text(saved, "monument_kind").to_lowercase()) {
        layout.carve_monument(rect(saved.get("monument")), kind);
    }
    layout
}

#[cfg(test)]
mod tests;
