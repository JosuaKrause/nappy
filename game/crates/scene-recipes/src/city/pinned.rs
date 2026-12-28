//! A whole city with a file's choices pinned: its lots, its dead ends, its power station, its trees. It keeps every
//! guarantee of a run's city but those the file names as broken.

use super::{BuiltWith, SceneCity, anchor_at, closures, fixtures_on, tile_of};
use crate::context::{is_a_street, pair, street_id};
use crate::schema::rect;
use crate::value::{int_or, list, object, text, whole_at};
use crate::words;
use base::tuning::{self, CITY_BLOCKS};
use base::words::{cell, cell_rect};
use base::{BlockPurpose, Cell, CellRect, Json, OrderedMap, RunTrace, StreetId, Vec2};
use city_making::{
    BUILT_TARGETS, CityPins, OPEN_CALM, PinnedDeadEnd, PinnedLot, PinnedStation, city_with_pins,
    validation_problems,
};
use facts::{AuthoredScene, CityDraft, CityMap, PrecinctSpan, StreetNetwork};
use rows::fixture::Kind;
use rows::tree_pictures;

pub(super) fn build(
    recipe: &Json,
    with: BuiltWith<'_>,
    trace: &mut RunTrace,
) -> Result<SceneCity, Vec<String>> {
    let asked = object(recipe, "city");
    let pins = pins_of(asked);
    let mut errors = too_much(&pins);
    choices(asked, &pins, with, &mut errors);
    refused(&mut errors)?;

    let seed = whole(asked, "context_seed");
    let mut city = city_with_pins(seed, with.rows.lattice(), &pins, with.checks, trace);
    city.lay_fixtures(fixtures_on(&city, with));
    let mut scene = AuthoredScene::default();
    move_trees(&mut city, &mut scene, asked, with, &mut errors);
    survived(&city, &pins, &mut errors);
    errors.extend(city.laid().diagnostics().iter().cloned());
    refused(&mut errors)?;

    let broken = broken_guarantees(recipe, &city, with, &mut errors);
    refused(&mut errors)?;
    let emptied;
    (scene.closures, emptied) = closures(recipe, &city, with, &mut errors);
    refused(&mut errors)?;

    let size = city.laid().size_in_tiles();
    let extent = object(recipe, "extent");
    let mut bounds = CellRect::new(0, 0, size.x, size.y);
    if text(extent, "scope") == "bounded" {
        bounds = rect(extent.get("bounds"));
        fits_the_window(city.laid(), &scene, bounds, &mut errors);
        scene.window = bounds;
        scene.has_exterior = true;
    }
    let anchors = anchors(recipe, city.laid(), bounds, &mut errors);
    refused(&mut errors)?;
    city.lay_a_scene(scene);
    Ok(SceneCity {
        map: city.finish(),
        anchors,
        emptied,
        broken,
    })
}

/// Ends the building where something was refused.
fn refused(errors: &mut Vec<String>) -> Result<(), Vec<String>> {
    if errors.is_empty() {
        Ok(())
    } else {
        Err(std::mem::take(errors))
    }
}

fn whole(from: &Json, key: &str) -> i64 {
    int_or(from.get(key), 0)
}

fn pins_of(asked: &Json) -> CityPins {
    let span = |span: &Json| PrecinctSpan {
        runs_up: whole_at(Some(span), 0) == 1,
        corridor: whole_at(Some(span), 1),
        from_block: whole_at(Some(span), 2),
        to_block: whole_at(Some(span), 3),
    };
    let lot = |pin: &Json| {
        Some(PinnedLot {
            blocks: rect(pin.get("blocks")),
            purpose: words::purpose(text(pin, "purpose"))?,
        })
    };
    let dead_end = |pin: &Json| {
        Some(PinnedDeadEnd {
            street: street_id(pin.get("segment"))?,
            at_a: text(pin, "end") == "a",
        })
    };
    let station = |pin: &Json| PinnedStation {
        blocks: rect(pin.get("blocks")),
        door_block: pair(pin.get("door_block")),
    };
    let listed = |key: &str| asked.get(key).and_then(Json::as_list);
    CityPins {
        main_road: asked.get("main_road").map(|_| whole(asked, "main_road")),
        precincts: listed("precincts").map(|spans| spans.iter().map(span).collect()),
        lots: list(asked, "lots").iter().filter_map(lot).collect(),
        layouts: list(asked, "layouts")
            .iter()
            .map(|pin| (pair(pin.get("block")), whole(pin, "seed")))
            .collect(),
        dead_ends: listed("dead_ends").map(|ends| ends.iter().filter_map(dead_end).collect()),
        power_station: asked.get("power_station").map(station),
    }
}

/// More lots of a kind than a run's city has.
fn too_much(pins: &CityPins) -> Vec<String> {
    let mut errors = Vec::new();
    let count = |of: &dyn Fn(&PinnedLot) -> bool| pins.lots.iter().filter(|lot| of(lot)).count();
    let is_wide = |lot: &PinnedLot| lot.blocks.size != Cell::new(1, 1);
    let is_calm = |lot: &PinnedLot| OPEN_CALM.contains(&lot.purpose);
    let is_court = |lot: &PinnedLot| lot.purpose == BlockPurpose::Courtyard;
    for (purpose, most) in BUILT_TARGETS {
        if count(&|lot| lot.purpose == purpose) > most {
            errors.push("lot.count: exceeds the ordinary purpose quota".to_owned());
        }
    }
    if count(&|lot| is_calm(lot) && is_wide(lot)) as i64 > tuning::MAX_CALM_ZONES
        || count(&|lot| is_court(lot) && is_wide(lot)) as i64 > tuning::MAX_APARTMENT_COMPLEXES
        || count(&|lot| is_court(lot) && !is_wide(lot)) as i64 > tuning::MAX_COURTYARD_BLOCKS
        || count(&is_calm) as i64 > tuning::MAX_CALM_BLOCKS
    {
        errors.push("lot.count: exceeds an ordinary calm-lot quota".to_owned());
    }
    errors
}

/// What is asked for that no city has.
fn choices(asked: &Json, pins: &CityPins, with: BuiltWith<'_>, errors: &mut Vec<String>) {
    if let Some([shore, inland]) = pins.precincts.as_deref() {
        if shore.runs_up || shore.corridor != i64::from(CITY_BLOCKS.y) {
            errors.push("precinct.shore: first span must be on the southern shore".to_owned());
        }
        if inland.corridor < 1 || inland.corridor >= i64::from(CITY_BLOCKS.x) {
            errors.push("precinct.inland: second span must be inland".to_owned());
        }
    }
    let dead_ends = list(asked, "dead_ends");
    if dead_ends.len() as i64 > tuning::MAX_CUL_DE_SACS {
        errors.push("dead_end.count: more pins than the ordinary generator permits".to_owned());
    }
    let blocks = CellRect::new(0, 0, CITY_BLOCKS.x, CITY_BLOCKS.y);
    for (block, _) in &pins.layouts {
        if !blocks.has_cell(*block) {
            errors.push("layout.block: pin outside the block lattice".to_owned());
        }
    }
    let network = StreetNetwork::new(with.rows.lattice());
    for pin in dead_ends {
        if !is_a_street(&network, pin.get("segment")) {
            errors.push("dead_end.segment: unknown lattice segment".to_owned());
        }
    }
}

/// Moves a real tree's pit to the other curb of its street. The city's fixtures are laid again with the moves, so the
/// tree, its pit and what keeps clear of it move together.
fn move_trees(
    city: &mut CityDraft,
    scene: &mut AuthoredScene,
    asked: &Json,
    with: BuiltWith<'_>,
    errors: &mut Vec<String>,
) {
    let moves = list(asked, "tree_moves");
    if moves.is_empty() {
        return;
    }
    let map = city.laid();
    let trees: Vec<(Cell, StreetId)> = map
        .fixtures()
        .of_kind(Kind::StreetTree)
        .iter()
        .map(|tree| (tree.tile(), tree.street()))
        .collect();
    let home = map.home_tile_rect();
    let door = Cell::new(home.position.x, home.end().y);
    let mut moved: OrderedMap<Cell, Cell> = OrderedMap::new();
    let mut taken: Vec<Cell> = Vec::new();
    for entry in moves {
        let (source, destination) = (pair(entry.get("from")), pair(entry.get("to")));
        let Some((_, street)) = trees.iter().find(|(tile, _)| *tile == source) else {
            errors.push(format!(
                "tree_moves.from: no existing street tree at {}",
                cell(source)
            ));
            continue;
        };
        // Reckoned in 64 bits, as the old game's distance in tiles is.
        let off = |to: i32, from: i32| (i64::from(to) - i64::from(from)).abs();
        let is_at_the_door = off(destination.x, door.x).max(off(destination.y, door.y)) <= 1;
        if destination != across_the_street(map, source, *street)
            || !city.so_far().is_open(destination)
            || is_at_the_door
        {
            errors.push(
                "tree_moves.to: must be the clear opposite curb of the same street".to_owned(),
            );
        }
        if moved.has(&source) || taken.contains(&destination) {
            errors.push("tree_moves: duplicate source or destination".to_owned());
        }
        moved.insert(source, destination);
        taken.push(destination);
    }
    let clear = tree_pictures::widest_reach(with.sizes) * 2.0;
    let stands: Vec<Vec2> = trees
        .iter()
        .map(|(tile, _)| map.grid().middle_of(*moved.get(tile).unwrap_or(tile)))
        .collect();
    for (index, at) in stands.iter().enumerate() {
        for (other, beside) in stands.iter().enumerate() {
            if index != other && at.distance_to(*beside) < clear {
                errors.push("tree_moves.to: overlaps an existing street tree".to_owned());
            }
        }
    }
    if errors.is_empty() {
        scene.tree_moves = moved;
        city.lay_a_scene(scene.clone());
        city.lay_fixtures(fixtures_on(city, with));
    }
}

/// The tile over the road from the curb tile `tile` of `street`.
fn across_the_street(map: &CityMap, tile: Cell, street: StreetId) -> Cell {
    let section = map.lattice().streets(street.runs_up);
    let curbs = section.curb_lanes();
    let over = (curbs[1] - curbs[0]) as i32;
    let along = if street.runs_up { tile.x } else { tile.y };
    let is_first = section.offset_at(i64::from(along)) == curbs[0];
    let step = if is_first { over } else { -over };
    if street.runs_up {
        tile + Cell::new(step, 0)
    } else {
        tile + Cell::new(0, step)
    }
}

/// Whether the city has what was pinned: a later choice of the maker's may have taken its place.
fn survived(city: &CityDraft, pins: &CityPins, errors: &mut Vec<String>) {
    let map = city.laid();
    for lot in &pins.lots {
        let at = lot.blocks.position;
        if map.lot_blocks(at) != lot.blocks || map.starting_purpose(at) != lot.purpose {
            errors.push(
                "lot.replaced: requested purpose or footprint did not survive construction"
                    .to_owned(),
            );
        }
    }
    if pins.precincts.is_some() {
        precincts_survived(map, errors);
    }
    for (block, _) in &pins.layouts {
        if map.layout_of(*block).is_none()
            || map.starting_purpose(*block) == BlockPurpose::BigBuilding
        {
            errors.push(
                "layout.unused: requested layout belongs to an absorbed or replaced lot".to_owned(),
            );
        }
    }
}

fn precincts_survived(map: &CityMap, errors: &mut Vec<String>) {
    let main_road = map.main_road_corridor();
    let spans = map.precinct_stretches();
    if let Some(inland) = spans.get(1)
        && inland.runs_up
        && (inland.corridor - main_road).abs() <= 1
    {
        errors.push(
            "precinct.spine: inland precinct cannot occupy the spine or its neighbor".to_owned(),
        );
    }
    for span in spans.iter().filter(|span| span.lies_across(main_road)) {
        errors.push(format!(
            "precinct.across: ({}, {}, {}, {}) lies across the main road (corridor {main_road}), \
             a dead end for its cars; end the span at the main road",
            i32::from(span.runs_up),
            span.corridor,
            span.from_block,
            span.to_block
        ));
    }
}

/// The guarantees the city breaks. Each has to be named by the file, and what the file names has to be broken.
fn broken_guarantees(
    recipe: &Json,
    city: &CityDraft,
    with: BuiltWith<'_>,
    errors: &mut Vec<String>,
) -> Vec<String> {
    let broken: Vec<String> = validation_problems(city.so_far(), with.checks)
        .iter()
        .map(|problem| format!("city.guarantee:{problem}"))
        .collect();
    let expected: Vec<&str> = list(recipe, "expected_violations")
        .iter()
        .filter_map(Json::as_str)
        .collect();
    let unexpected = broken
        .iter()
        .filter(|why| !expected.contains(&why.as_str()));
    errors.extend(unexpected.cloned());
    for why in expected {
        if !broken.iter().any(|known| known == why) {
            errors.push(format!("fixture.missing: {why}"));
        }
    }
    broken
}

/// A window keeps whole footprints: a building cut at its edge would have a body, a roof and a floor that disagree there.
fn fits_the_window(
    map: &CityMap,
    scene: &AuthoredScene,
    bounds: CellRect,
    errors: &mut Vec<String>,
) {
    for lot in map.building_lots().iter().chain(map.front_yard_lots()) {
        if lot.intersects(bounds) && !bounds.encloses(*lot) {
            errors.push(format!("extent.cuts_building: {}", cell_rect(*lot)));
        }
    }
    for closure in &scene.closures {
        if !closure.fits_within(bounds) {
            errors.push("extent.closure: authored closure must fit inside the bounds".to_owned());
        }
    }
    for (from, to) in scene.tree_moves.iter() {
        if !bounds.has_cell(*from) || !bounds.has_cell(*to) {
            errors.push(
                "extent.tree_moves: both sides of a selected tree move must fit inside bounds"
                    .to_owned(),
            );
        }
    }
}

fn anchors(
    recipe: &Json,
    map: &CityMap,
    bounds: CellRect,
    errors: &mut Vec<String>,
) -> OrderedMap<String, Vec2> {
    let mut anchors = OrderedMap::new();
    let named = object(recipe, "anchors").as_record();
    for (name, anchor) in named.into_iter().flat_map(|named| named.iter()) {
        if anchor.as_str() == Some("power_station_door") && !map.has_power_station() {
            errors.push("anchor.landmark: power station is absent".to_owned());
        }
        let at = anchor_at(map, anchor);
        if !bounds.has_cell(tile_of(map, at)) {
            errors.push(format!(
                "anchor.extent: {name} lies outside the authored bounds"
            ));
        }
        anchors.insert(name.clone(), at);
    }
    anchors
}

#[cfg(test)]
mod tests;
