//! What a recipe is built of: its extent, its city, its anchors and a stretch. Replaces the validation of
//! `src/dev/scene_recipe.gd`.

use crate::context;
use crate::value::*;
use crate::words::*;
use base::tuning::{CALM_ZONE_SHAPES, CITY_BLOCKS, PRECINCT_BLOCKS};
use base::{Cell, CellRect, Json, StreetLattice};

const TOP: [&str; 13] = [
    "version",
    "name",
    "seed",
    "kind",
    "classification",
    "expected_violations",
    "extent",
    "city",
    "anchors",
    "setup",
    "playback",
    "stretch",
    "draft",
];

/// The tile rect of a checked `[x, y, width, height]`.
pub(crate) fn rect(value: Option<&Json>) -> CellRect {
    CellRect::new(
        whole_at(value, 0) as i32,
        whole_at(value, 1) as i32,
        whole_at(value, 2) as i32,
        whole_at(value, 3) as i32,
    )
}

pub(crate) fn lies_within(inner: CellRect, outer: Cell) -> bool {
    inner.position.x >= 0
        && inner.position.y >= 0
        && inner.position.x + inner.size.x <= outer.x
        && inner.position.y + inner.size.y <= outer.y
}

pub(crate) fn has_area(rect: CellRect) -> bool {
    rect.size.x > 0 && rect.size.y > 0
}

fn overlaps(a: CellRect, b: CellRect) -> bool {
    a.position.x < b.position.x + b.size.x
        && b.position.x < a.position.x + a.size.x
        && a.position.y < b.position.y + b.size.y
        && b.position.y < a.position.y + a.size.y
}

/// What is wrong with the construction schema of `data`. What is wrong with its top is told alone, since nothing below
/// can be read then.
pub(crate) fn validate(data: &Json, lattice: &StreetLattice) -> Vec<String> {
    let mut errors = top(data);
    if !errors.is_empty() {
        return errors;
    }
    extent_and_stretch(data, lattice, &mut errors);
    city(object(data, "city"), &mut errors);
    anchors(object(data, "anchors"), &mut errors);
    errors
}

fn top(data: &Json) -> Vec<String> {
    let mut errors = Vec::new();
    let mut allowed = TOP.to_vec();
    allowed.push("context");
    unsupported(data, &allowed, "recipe", &mut errors);
    if !is_integer(data.get("version")) || data.get("version").and_then(number) != Some(1.0) {
        errors.push("recipe.version: expected 1".to_owned());
    }
    if text(data, "name").trim().is_empty() {
        errors.push("recipe.name: expected a nonempty string".to_owned());
    }
    if !is_integer(data.get("seed")) {
        errors.push("recipe.seed: expected an integer".to_owned());
    }
    let is_one_of = |key: &str, words: [&str; 2]| {
        data.get(key)
            .is_none_or(|value| value.as_str().is_some_and(|word| words.contains(&word)))
    };
    if !is_one_of("kind", ["city", "escape"]) {
        errors.push("recipe.kind: expected city or escape".to_owned());
    }
    if !is_one_of("classification", ["normal", "fixture"]) {
        errors.push("recipe.classification: expected normal or fixture".to_owned());
    }
    if is_no_list(data, "expected_violations") {
        errors.push("recipe.expected_violations: expected an array".to_owned());
    } else {
        let codes = list(data, "expected_violations");
        for (index, code) in codes.iter().enumerate() {
            let is_empty = code.as_str().is_none_or(str::is_empty);
            if is_empty || codes[..index].contains(code) {
                errors.push(
                    "recipe.expected_violations: empty, duplicate or non-string diagnostic"
                        .to_owned(),
                );
            }
        }
        let is_normal = data
            .get("classification")
            .is_none_or(|word| word.as_str() == Some("normal"));
        if is_normal && !codes.is_empty() {
            errors.push("recipe.expected_violations: normal scenes cannot waive checks".to_owned());
        }
    }
    for field in [
        "extent", "city", "anchors", "setup", "playback", "stretch", "draft", "context",
    ] {
        if is_no_object(data, field) {
            errors.push(format!("recipe.{field}: expected an object"));
        }
    }
    errors
}

fn extent_and_stretch(data: &Json, lattice: &StreetLattice, errors: &mut Vec<String>) {
    let extent = object(data, "extent");
    unsupported(extent, &["scope", "bounds"], "extent", errors);
    let scope = text(extent, "scope");
    if !["full", "bounded", "stretch"].contains(&scope) {
        errors.push("extent.scope: expected full, bounded or stretch".to_owned());
    }
    if (scope == "stretch") != data.get("stretch").is_some() {
        errors.push("stretch: a stretch scope and a stretch object come together".to_owned());
    } else if data.get("stretch").is_some() {
        stretch(object(data, "stretch"), errors);
        match data.get("context") {
            None => errors.push(
                "context: a stretch requires explicit saved city context; draft it first"
                    .to_owned(),
            ),
            Some(saved) => errors.extend(context::validate(saved, lattice)),
        }
    } else if data.get("context").is_some() {
        errors.push("context: saved city context belongs to a stretch".to_owned());
    }
    let draft = object(data, "draft");
    unsupported(draft, &["include"], "draft", errors);
    let listed = draft.get("include");
    if listed.is_some_and(|value| {
        value
            .as_list()
            .is_none_or(|tiles| !tiles.iter().all(|tile| is_tuple(Some(tile), 2, true)))
    }) {
        errors.push("draft.include: a list of tiles [x, y] whose ground the draft adds".to_owned());
    }
    if scope == "bounded" {
        if !is_tuple(extent.get("bounds"), 4, true) {
            errors.push("extent.bounds: expected [x,y,width,height] in integer tiles".to_owned());
        } else {
            let bounds = rect(extent.get("bounds"));
            if !has_area(bounds) || !lies_within(bounds, lattice.map_tiles()) {
                errors.push(
                    "extent.bounds: expected positive bounds inside the city lattice".to_owned(),
                );
            }
        }
    } else if extent.get("bounds").is_some() {
        errors.push("extent.bounds: only a bounded scope has bounds".to_owned());
    }
}

fn city(city: &Json, errors: &mut Vec<String>) {
    let fields = [
        "context_seed",
        "main_road",
        "precincts",
        "lots",
        "layouts",
        "dead_ends",
        "power_station",
        "closures",
        "tree_moves",
    ];
    unsupported(city, &fields, "city", errors);
    if is_no_list(city, "tree_moves") {
        errors.push("city.tree_moves: expected an array".to_owned());
    } else {
        for entry in list(city, "tree_moves") {
            if entry.as_record().is_none() {
                errors.push("city.tree_moves: expected from/to tile objects".to_owned());
                continue;
            }
            unsupported(entry, &["from", "to"], "city.tree_moves", errors);
            if !is_tuple(entry.get("from"), 2, true) || !is_tuple(entry.get("to"), 2, true) {
                errors.push("city.tree_moves: from/to must be integer tile pairs".to_owned());
            }
        }
    }
    if !is_integer(city.get("context_seed")) {
        errors.push("city.context_seed: explicit construction context is required".to_owned());
    }
    if let Some(road) = city.get("main_road") {
        let corridor = number(road).map_or(0, |number| number as i64);
        if !is_integer(Some(road)) || corridor < 3 || corridor > i64::from(CITY_BLOCKS.x) - 3 {
            errors.push("city.main_road: spine requires three corridors of clearance".to_owned());
        }
    }
    lots(city, errors);
    precincts(city, errors);
    pins(city, errors);
    power_station(city, errors);
}

fn lots(city: &Json, errors: &mut Vec<String>) {
    if is_no_list(city, "lots") {
        errors.push("city.lots: expected an array".to_owned());
        return;
    }
    let mut footprints: Vec<CellRect> = Vec::new();
    for pin in list(city, "lots") {
        if pin.as_record().is_none() {
            errors.push("city.lots: expected objects".to_owned());
            continue;
        }
        unsupported(pin, &["blocks", "purpose"], "city.lots", errors);
        let purpose = text(pin, "purpose");
        if !is_tuple(pin.get("blocks"), 4, true) || !STARTING_PURPOSES.contains(&purpose) {
            errors.push("city.lots: requires blocks [x,y,w,h] and a starting purpose".to_owned());
            continue;
        }
        let footprint = rect(pin.get("blocks"));
        if !has_area(footprint) || !lies_within(footprint, CITY_BLOCKS) {
            errors.push("city.lots: footprint outside the block lattice".to_owned());
        }
        if footprint.size != Cell::new(1, 1) {
            if !OPEN_PURPOSES.contains(&purpose) {
                errors.push("city.lots: built purposes require single blocks".to_owned());
            } else if purpose == "courtyard" && footprint.size != Cell::new(2, 2) {
                errors.push("city.lots: apartment complexes require a 2 by 2 footprint".to_owned());
            } else if !CALM_ZONE_SHAPES.contains(&footprint.size) {
                errors.push("city.lots: unsupported calm-zone footprint".to_owned());
            }
        }
        for other in &footprints {
            if overlaps(footprint, *other) {
                errors.push("city.lots: overlapping pins".to_owned());
            }
        }
        footprints.push(footprint);
    }
}

fn precincts(city: &Json, errors: &mut Vec<String>) {
    let Some(value) = city.get("precincts") else {
        return;
    };
    let Some(spans) = value.as_list().filter(|spans| spans.len() == 2) else {
        errors.push("city.precincts: exactly shore and inland spans are required".to_owned());
        return;
    };
    for span in spans {
        if !is_tuple(Some(span), 4, true) {
            errors.push("city.precincts: spans are [axis,corridor,start,end]".to_owned());
            continue;
        }
        let [axis, corridor, start, end] = [0, 1, 2, 3].map(|part| whole_at(Some(span), part));
        let along = |of: i64| {
            i64::from(if of == 0 {
                CITY_BLOCKS.x
            } else {
                CITY_BLOCKS.y
            })
        };
        // A street of one direction has one corridor more than the blocks it runs beside.
        if ![0, 1].contains(&axis)
            || corridor < 0
            || corridor > along(1 - axis)
            || start < 0
            || end >= along(axis)
            || end - start + 1 != PRECINCT_BLOCKS
        {
            errors.push("city.precincts: invalid precinct span".to_owned());
        }
    }
}

fn pins(city: &Json, errors: &mut Vec<String>) {
    for field in ["layouts", "dead_ends", "closures"] {
        if is_no_list(city, field) {
            errors.push(format!("city.{field}: expected an array"));
            continue;
        }
        let mut seen: Vec<String> = Vec::new();
        for pin in list(city, field) {
            if pin.as_record().is_none() {
                errors.push(format!("city.{field}: expected objects"));
                continue;
            }
            match field {
                "layouts" => {
                    unsupported(pin, &["block", "seed"], "city.layouts", errors);
                    if !is_tuple(pin.get("block"), 2, true) || !is_integer(pin.get("seed")) {
                        errors.push("city.layouts: requires integer block and seed".to_owned());
                    }
                }
                "dead_ends" => {
                    unsupported(pin, &["segment", "end"], "city.dead_ends", errors);
                    if !is_tuple(pin.get("segment"), 3, true)
                        || !["a", "b"].contains(&text(pin, "end"))
                    {
                        errors.push(
                            "city.dead_ends: requires segment [x,y,axis] and end a or b".to_owned(),
                        );
                    }
                }
                _ => {
                    unsupported(pin, &["segment", "kind"], "city.closures", errors);
                    if !is_tuple(pin.get("segment"), 3, true)
                        || closure_word(text(pin, "kind")).is_none()
                    {
                        errors.push(
                            "city.closures: requires segment [x,y,axis] and an ordinary street closure kind"
                                .to_owned(),
                        );
                    }
                }
            }
            let key = written(pin.get("block").or_else(|| pin.get("segment")));
            if seen.contains(&key) {
                errors.push(format!("city.{field}: duplicate pin {key}"));
            }
            seen.push(key);
        }
    }
}

fn power_station(city: &Json, errors: &mut Vec<String>) {
    let Some(station) = city.get("power_station") else {
        return;
    };
    if station.as_record().is_none() {
        errors.push("city.power_station: expected an object".to_owned());
        return;
    }
    unsupported(
        station,
        &["blocks", "door_block"],
        "city.power_station",
        errors,
    );
    if !is_tuple(station.get("blocks"), 4, true) || !is_tuple(station.get("door_block"), 2, true) {
        errors
            .push("city.power_station: requires blocks [x,y,2,1] and door_block [x,y]".to_owned());
        return;
    }
    let blocks = rect(station.get("blocks"));
    let is_interior = blocks.position.x >= 1
        && blocks.position.y >= 1
        && blocks.position.x + blocks.size.x < CITY_BLOCKS.x
        && blocks.position.y + blocks.size.y < CITY_BLOCKS.y;
    if blocks.size != Cell::new(2, 1) || !is_interior {
        errors.push("city.power_station: requires two horizontal interior blocks".to_owned());
    }
}

fn anchors(anchors: &Json, errors: &mut Vec<String>) {
    for (key, named) in anchors
        .as_record()
        .into_iter()
        .flat_map(|record| record.iter())
    {
        if key.is_empty() {
            errors.push("anchors: names must be nonempty strings".to_owned());
        }
        match named {
            Json::Text(word) => {
                if !["doorstep", "power_station_door"].contains(&word.as_str()) {
                    errors.push(format!("anchors.{key}: unknown landmark"));
                }
            }
            Json::Record(_) => anchor(key, named, errors),
            _ => errors.push(format!(
                "anchors.{key}: expected landmark string or position object"
            )),
        }
    }
}

fn anchor(key: &str, anchor: &Json, errors: &mut Vec<String>) {
    let at = format!("anchors.{key}");
    unsupported(anchor, &["tile", "world", "junction", "side"], &at, errors);
    let forms = ["tile", "world", "junction"];
    if forms
        .iter()
        .filter(|form| anchor.get(form).is_some())
        .count()
        != 1
    {
        errors.push(format!("{at}: choose exactly one position form"));
    }
    for form in forms {
        if anchor.get(form).is_some() && !is_tuple(anchor.get(form), 2, form != "world") {
            errors.push(format!("{at}.{form}: expected two coordinates"));
        }
    }
    let corners = ["northwest", "northeast", "southwest", "southeast"];
    if anchor.get("junction").is_some() && !corners.contains(&text(anchor, "side")) {
        errors.push(format!("{at}.side: expected a junction sidewalk corner"));
    }
    if anchor.get("side").is_some() && anchor.get("junction").is_none() {
        errors.push(format!("{at}.side: requires a junction"));
    }
}

/// The shape of a stretch. Whether each piece fits the saved context is the builder's to say.
fn stretch(stretch: &Json, errors: &mut Vec<String>) {
    unsupported(
        stretch,
        &["tiles", "buildings", "trees", "props", "litter", "cracks"],
        "stretch",
        errors,
    );
    match stretch.get("tiles").and_then(Json::as_record) {
        Some(tiles) if !tiles.is_empty() => {
            for (kind, runs) in tiles.iter() {
                if !TILE_TYPES.contains(&kind.as_str()) || kind == "building" {
                    errors.push(format!("stretch.tiles.{kind}: not a walkable tile type"));
                } else if let Some(runs) = runs.as_list() {
                    for run in runs {
                        if !is_tuple(Some(run), 3, true)
                            || whole_at(Some(run), 1) > whole_at(Some(run), 2)
                        {
                            errors.push(format!(
                                "stretch.tiles.{kind}: a run is [y, x_from, x_to] with x_from <= x_to"
                            ));
                        }
                    }
                } else {
                    errors.push(format!("stretch.tiles.{kind}: expected an array of runs"));
                }
            }
        }
        _ => errors.push(
            "stretch.tiles: expected an object of tile type -> [y, x_from, x_to] runs".to_owned(),
        ),
    }
    for field in ["buildings", "trees", "props", "litter", "cracks"] {
        if is_no_list(stretch, field) {
            errors.push(format!("stretch.{field}: expected an array"));
        }
    }
    if errors.is_empty() {
        pieces(stretch, errors);
    }
}

fn pieces(stretch: &Json, errors: &mut Vec<String>) {
    for building in list(stretch, "buildings") {
        if building.as_record().is_none() {
            errors.push("stretch.buildings: expected objects".to_owned());
            continue;
        }
        let fields = ["lot", "district", "variant", "height", "condition"];
        unsupported(building, &fields, "stretch.buildings", errors);
        let height = building.get("height").and_then(number).unwrap_or(0.0) as i64;
        if !is_tuple(building.get("lot"), 4, true)
            || !PURPOSES.contains(&text(building, "district"))
            || !is_integer(building.get("variant"))
            || !is_integer(building.get("height"))
            || height < 1
            || !CONDITIONS.contains(&text(building, "condition"))
        {
            errors.push("stretch.buildings: requires lot [x,y,w,h], a district, an integer variant, a height in tiles and a condition".to_owned());
        } else if height > 1 && height % base::front_grid::FLOOR_TILES != 0 {
            errors.push(format!(
                "stretch.buildings: a height is whole floors of {} tiles, or a front yard's one",
                base::front_grid::FLOOR_TILES
            ));
        }
    }
    for tree in list(stretch, "trees") {
        if !is_tuple(Some(tree), 2, true) {
            errors.push("stretch.trees: a street tree is its pit tile [x,y]".to_owned());
        }
    }
    for prop in list(stretch, "props") {
        if prop.as_record().is_none() {
            errors.push("stretch.props: expected objects".to_owned());
            continue;
        }
        let fields = ["kind", "at", "variant", "scale"];
        unsupported(prop, &fields, "stretch.props", errors);
        let scale = prop.get("scale").map_or(Some(1.0), number);
        if !PROPS.contains(&text(prop, "kind"))
            || !is_tuple(prop.get("at"), 2, false)
            || prop
                .get("variant")
                .is_some_and(|value| !is_integer(Some(value)))
            || scale.is_none_or(|scale| scale <= 0.0)
        {
            errors.push(
                "stretch.props: requires a kind, at [x,y], an integer variant and a positive scale"
                    .to_owned(),
            );
        }
    }
    for litter in list(stretch, "litter") {
        if litter.as_record().is_none() {
            errors.push("stretch.litter: expected objects".to_owned());
            continue;
        }
        unsupported(litter, &["kind", "at"], "stretch.litter", errors);
        if !LITTER.contains(&text(litter, "kind")) || !is_tuple(litter.get("at"), 2, false) {
            errors.push(format!(
                "stretch.litter: requires a kind ({}) and at [x,y]",
                LITTER.join(", ")
            ));
        }
    }
    for crack in list(stretch, "cracks") {
        let level = whole_at(Some(crack), 2);
        let pattern = whole_at(Some(crack), 3);
        if !is_tuple(Some(crack), 4, true)
            || !(0..=2).contains(&level)
            || !(0..=1).contains(&pattern)
        {
            errors.push("stretch.cracks: a crack is [x, y, level 0-2, pattern 0-1]".to_owned());
        }
    }
}

#[cfg(test)]
mod tests;
