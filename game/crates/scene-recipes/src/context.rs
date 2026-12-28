//! The saved city a stretch carries, refused before anything is read out of it. Replaces the validation of
//! `src/city/recipe_city_context.gd`.

use crate::schema::{has_area, lies_within, rect};
use crate::value::*;
use crate::words::*;
use base::tuning::{CITY_BLOCKS, REGION_COUNT};
use base::{Cell, CellRect, Json, OrderedMap, StreetId, StreetLattice};
use facts::StreetNetwork;

const PAIRS: [&str; 2] = ["size", "home_block"];
const RECTS: [&str; 3] = ["home_rect", "power_station", "power_station_door"];
const RECT_LISTS: [&str; 6] = [
    "building_rects",
    "front_yard_rects",
    "big_buildings",
    "alley_rects",
    "square_rects",
    "courtyard_rects",
];
const LAYOUT_RECTS: [&str; 5] = ["open_rect", "playground", "square", "alley", "passage"];

/// Every field a saved city has, all of them required.
fn fields() -> Vec<&'static str> {
    let mut fields = vec![
        "size",
        "seed",
        "main_road",
        "home_block",
        "power_station_door_key",
        "tiles",
        "blocks",
        "zones",
        "precincts",
        "built_over",
        "region_of_junction",
        "region_has_calm",
        "boundary_wall_at_a",
        "trees",
    ];
    fields.extend(RECTS);
    fields.extend(RECT_LISTS);
    fields.push("absent_segments");
    fields
}

/// The street of a checked `[x, y, axis]`, axis 0 across the screen and 1 up it; `None` for any other axis.
pub(crate) fn street_id(value: Option<&Json>) -> Option<StreetId> {
    // As a `Vector3i` holds it, which the old game makes of the three.
    let axis = whole_at(value, 2) as i32;
    let junction = Cell::new(whole_at(value, 0) as i32, whole_at(value, 1) as i32);
    [0, 1].contains(&axis).then_some(StreetId {
        junction,
        runs_up: axis == 1,
    })
}

/// Whether the lattice has the street a checked `[x, y, axis]` names.
pub(crate) fn is_a_street(network: &StreetNetwork, value: Option<&Json>) -> bool {
    street_id(value).is_some_and(|id| network.by_key(id).is_some())
}

pub(crate) fn pair(value: Option<&Json>) -> Cell {
    Cell::new(whole_at(value, 0) as i32, whole_at(value, 1) as i32)
}

/// What is wrong with a saved city. Nothing is generated to hold it against: editing a placement is allowed, naming
/// impossible data is not.
pub(crate) fn validate(data: &Json, lattice: &StreetLattice) -> Vec<String> {
    let allowed = fields();
    let mut errors = Vec::new();
    for key in data
        .as_record()
        .into_iter()
        .flat_map(|record| record.keys())
    {
        if !allowed.contains(&key.as_str()) {
            errors.push(format!("context.{key}: unknown field"));
        }
    }
    for field in &allowed {
        if data.get(field).is_none() {
            errors.push(format!("context.{field}: required"));
        }
    }
    if !errors.is_empty() {
        return errors;
    }
    kinds_of(data, &allowed, &mut errors);
    if !errors.is_empty() {
        return errors;
    }
    let network = StreetNetwork::new(lattice);
    rects(data, lattice, &mut errors);
    streets(data, lattice, &network, &mut errors);
    regions(data, &mut errors);
    walls(data, &network, &mut errors);
    blocks(data, lattice.map_tiles(), &mut errors);
    tiles(data, lattice, &mut errors);
    errors
}

fn kinds_of(data: &Json, allowed: &[&str], errors: &mut Vec<String>) {
    for field in PAIRS {
        if !is_tuple(data.get(field), 2, true) {
            errors.push(format!("context.{field}: expected integer pair"));
        }
    }
    if !is_tuple(data.get("power_station_door_key"), 3, true) {
        errors.push("context.power_station_door_key: expected segment key".to_owned());
    }
    for field in ["seed", "main_road"] {
        if !is_integer(data.get(field)) {
            errors.push(format!("context.{field}: expected integer"));
        }
    }
    for field in RECTS {
        if !is_tuple(data.get(field), 4, true) {
            errors.push(format!("context.{field}: expected tile rectangle"));
        }
    }
    let scalars = [
        "size",
        "home_block",
        "power_station_door_key",
        "seed",
        "main_road",
    ];
    for field in allowed {
        if !RECTS.contains(field) && !scalars.contains(field) && is_no_list(data, field) {
            errors.push(format!("context.{field}: expected array"));
        }
    }
}

fn rects(data: &Json, lattice: &StreetLattice, errors: &mut Vec<String>) {
    let bounds = lattice.map_tiles();
    if pair(data.get("size")) != bounds {
        errors.push("context.size: must fit the street lattice".to_owned());
    }
    let home = pair(data.get("home_block"));
    let main_road = int_or(data.get("main_road"), 0);
    let is_a_block = home.x >= 0 && home.y >= 0 && home.x < CITY_BLOCKS.x && home.y < CITY_BLOCKS.y;
    if !is_a_block || main_road < 0 || main_road > i64::from(CITY_BLOCKS.x) {
        errors.push("context: home block or main road outside the lattice".to_owned());
    }
    for field in RECTS {
        let rect = rect(data.get(field));
        if rect.size.x < 0 || rect.size.y < 0 || has_area(rect) && !lies_within(rect, bounds) {
            errors.push(format!("context.{field}: rectangle outside map"));
        }
    }
    for field in RECT_LISTS.into_iter().chain(["zones", "precincts"]) {
        for value in list(data, field) {
            if !is_tuple(Some(value), 4, true) {
                errors.push(format!("context.{field}: expected integer quadruples"));
            } else if field != "precincts" {
                let rect = rect(Some(value));
                let limit = if field == "zones" {
                    CITY_BLOCKS
                } else {
                    bounds
                };
                if !has_area(rect) || !lies_within(rect, limit) {
                    errors.push(format!("context.{field}: rectangle outside its lattice"));
                }
            }
        }
    }
}

fn streets(
    data: &Json,
    lattice: &StreetLattice,
    network: &StreetNetwork,
    errors: &mut Vec<String>,
) {
    for value in list(data, "absent_segments") {
        if !is_tuple(Some(value), 3, true) || !is_a_street(network, Some(value)) {
            errors.push("context.absent_segments: invalid segment".to_owned());
        }
    }
    let bounds = lattice.map_tiles();
    for tree in list(data, "trees") {
        if !is_tuple(Some(tree), 2, true) {
            errors.push("context.trees: expected tile pairs".to_owned());
            continue;
        }
        let tile = pair(Some(tree));
        let is_in_the_map = tile.x >= 0 && tile.y >= 0 && tile.x < bounds.x && tile.y < bounds.y;
        if !is_in_the_map || network.segment_containing(tile).is_none() {
            errors.push("context.trees: tile outside a street".to_owned());
        }
    }
}

fn regions(data: &Json, errors: &mut Vec<String>) {
    for field in ["region_of_junction", "region_has_calm"] {
        for value in list(data, field) {
            if !is_integer(Some(value)) {
                errors.push(format!("context.{field}: expected integers"));
                continue;
            }
            let region = int_or(Some(value), 0);
            let is_wrong = if field == "region_of_junction" {
                !(-1..REGION_COUNT).contains(&region)
            } else {
                ![0, 1].contains(&region)
            };
            if is_wrong {
                errors.push(format!("context.{field}: invalid region value"));
            }
        }
    }
    let junctions = (CITY_BLOCKS.x + 1) * (CITY_BLOCKS.y + 1);
    if list(data, "region_of_junction").len() != junctions as usize
        || list(data, "region_has_calm").len() != REGION_COUNT as usize
    {
        errors.push("context.regions: wrong lattice dimensions".to_owned());
    }
}

fn walls(data: &Json, network: &StreetNetwork, errors: &mut Vec<String>) {
    for field in ["built_over", "boundary_wall_at_a"] {
        for value in list(data, field) {
            if value.as_record().is_none() || !is_tuple(value.get("segment"), 3, true) {
                errors.push(format!("context.{field}: expected segment objects"));
                continue;
            }
            if field == "built_over" && !is_tuple(value.get("rect"), 4, true) {
                errors.push("context.built_over: expected tile rectangle".to_owned());
            }
            if !is_a_street(network, value.get("segment")) {
                errors.push(format!("context.{field}: invalid segment"));
            }
            if field == "boundary_wall_at_a" && value.get("at_a").and_then(Json::as_bool).is_none()
            {
                errors.push("context.boundary_wall_at_a: expected boolean".to_owned());
            }
        }
    }
}

fn has_block_fields(block: &Json) -> bool {
    is_tuple(block.get("at"), 2, true)
        && block.get("steps").and_then(Json::as_list).is_some()
        && block.get("layout").and_then(Json::as_record).is_some()
        && is_integer(block.get("forced_open_on"))
}

/// **What the blocks' ground may cover.** It is gone through tile by tile, so a file that names billions keeps the
/// program for ever, and one that gives every block a ground as large as the map keeps it for minutes. In a city the
/// ground of one kind lies apart from block to block: no side of it, and not all of it together, is larger than the map.
/// The old game takes some of what is refused here, and never comes back from the rest.
struct Grounds {
    map: Cell,
    /// The tiles of each kind of ground, over the blocks so far.
    covered: OrderedMap<&'static str, i64>,
}

impl Grounds {
    fn take(&mut self, kind: &'static str, field: &str, rect: CellRect, errors: &mut Vec<String>) {
        if rect.size.x > self.map.x || rect.size.y > self.map.y {
            errors.push(format!(
                "context.blocks.layout.{field}: larger than the map"
            ));
            return;
        }
        let tiles = i64::from(rect.size.x.max(0)) * i64::from(rect.size.y.max(0));
        let before = self.covered.get(&kind).copied().unwrap_or(0);
        self.covered.insert(kind, before + tiles);
        let map = i64::from(self.map.x) * i64::from(self.map.y);
        // Told once, at the rect that takes the kind past the map.
        if before <= map && before + tiles > map {
            errors.push(format!(
                "context.blocks.layout.{field}: together larger than the map"
            ));
        }
    }
}

fn blocks(data: &Json, map: Cell, errors: &mut Vec<String>) {
    let mut seen: Vec<Cell> = Vec::new();
    let mut grounds = Grounds {
        map,
        covered: OrderedMap::new(),
    };
    for block in list(data, "blocks") {
        if block.as_record().is_none() || !has_block_fields(block) {
            errors.push("context.blocks: expected at, steps, layout and forced_open_on".to_owned());
            continue;
        }
        let at = pair(block.get("at"));
        let is_a_block = at.x >= 0 && at.y >= 0 && at.x < CITY_BLOCKS.x && at.y < CITY_BLOCKS.y;
        if seen.contains(&at) || !is_a_block {
            errors.push("context.blocks: duplicate or out-of-bounds block".to_owned());
        }
        seen.push(at);
        steps(list(block, "steps"), errors);
        layout(object(block, "layout"), &mut grounds, errors);
    }
}

fn steps(steps: &[Json], errors: &mut Vec<String>) {
    if steps.is_empty() {
        errors.push("context.blocks.steps: empty arc".to_owned());
    }
    for step in steps {
        let Some(parts) = step.as_list().filter(|parts| parts.len() == 3) else {
            errors.push("context.blocks.steps: expected [purpose, day, cause]".to_owned());
            continue;
        };
        let word = |index: usize| written(parts.get(index)).to_lowercase();
        if purpose(&word(0)).is_none() || !is_integer(parts.get(1)) || cause(&word(2)).is_none() {
            errors.push("context.blocks.steps: unknown purpose, day or cause".to_owned());
        }
    }
}

fn layout(layout: &Json, grounds: &mut Grounds, errors: &mut Vec<String>) {
    for field in LAYOUT_RECTS {
        if is_tuple(layout.get(field), 4, true) {
            grounds.take(field, field, rect(layout.get(field)), errors);
        } else {
            errors.push(format!("context.blocks.layout.{field}: expected rectangle"));
        }
    }
    if let Some(more) = layout.get("more_passages") {
        match more.as_list() {
            None => errors.push(
                "context.blocks.layout.more_passages: expected a list of rectangles".to_owned(),
            ),
            Some(archways) => {
                for archway in archways {
                    if is_tuple(Some(archway), 4, true) {
                        grounds.take("passage", "more_passages", rect(Some(archway)), errors);
                    } else {
                        errors.push(
                            "context.blocks.layout.more_passages: expected rectangle".to_owned(),
                        );
                    }
                }
            }
        }
    }
    let kind = written(layout.get("monument_kind")).to_lowercase();
    if layout.get("monument").is_some() {
        if is_tuple(layout.get("monument"), 4, true) && monument(&kind).is_some() {
            grounds.take("monument", "monument", rect(layout.get("monument")), errors);
        } else {
            errors.push(
                "context.blocks.layout.monument: expected rectangle and a monument_kind".to_owned(),
            );
        }
    }
}

fn tiles(data: &Json, lattice: &StreetLattice, errors: &mut Vec<String>) {
    let size = lattice.map_tiles();
    let rows = list(data, "tiles");
    if rows.len() != size.y as usize {
        errors.push("context.tiles: missing rows".to_owned());
    }
    for row in rows {
        let mut width: i64 = 0;
        let Some(runs) = row.as_list() else {
            errors.push("context.tiles: expected rows of [type, length] runs".to_owned());
            continue;
        };
        for run in runs {
            let Some(parts) = run.as_list().filter(|parts| parts.len() == 2) else {
                errors.push("context.tiles: malformed run".to_owned());
                continue;
            };
            let kind = written(parts.first()).to_lowercase();
            let length = int_or(parts.get(1), 0);
            if tile_type(&kind).is_none() || !is_integer(parts.get(1)) || length <= 0 {
                errors.push("context.tiles: unknown type or nonpositive length".to_owned());
            } else {
                width = width.wrapping_add(length);
            }
        }
        if width != i64::from(size.x) {
            errors.push("context.tiles: row does not cover the map".to_owned());
        }
    }
}

#[cfg(test)]
mod tests;
