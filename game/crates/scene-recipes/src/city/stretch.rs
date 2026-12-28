//! A stretch of street laid by hand. Nothing is generated: the saved city says what lies round it, and the file's own
//! lists of tiles, buildings and trees say what she sees.

use super::{BuiltWith, SceneCity, anchor_at, closures, fixtures_on, place, tile_of};
use crate::context::pair;
use crate::saved_city;
use crate::schema::rect;
use crate::value::{list, object, whole_at};
use crate::words;
use base::words::{cell, cell_rect};
use base::{Cell, CellRect, Json, OrderedMap, TileType, Vec2};
use facts::{AuthoredScene, CityDraft, CityMap, Stretch};

pub(super) fn build(recipe: &Json, with: BuiltWith<'_>) -> Result<SceneCity, Vec<String>> {
    let mut errors = Vec::new();
    let lattice = with.rows.lattice();
    let (mut city, saved_trees) = saved_city::restore(object(recipe, "context"), lattice);
    let listed = object(recipe, "stretch");
    let mut stretch = Stretch::default();
    lay_the_ground(&mut city, &mut stretch, listed, &mut errors);
    stand_the_buildings(&mut city, &mut stretch, listed, &mut errors);
    let trees = trees(city.laid(), &stretch, &saved_trees, listed, &mut errors);
    lay_what_lies_about(city.laid(), &mut stretch, listed, &mut errors);
    let mut scene = AuthoredScene {
        dawn_tiles: city.tiles_snapshot(),
        trees,
        ..AuthoredScene::default()
    };
    // Without its void first: which street may be shut is asked of the whole city, with the scene's ground and trees.
    city.lay_a_scene(scene.clone());
    city.lay_fixtures(fixtures_on(&city, with));
    let emptied;
    (scene.closures, emptied) = closures(recipe, &city, with, &mut errors);
    let anchors = anchors(recipe, city.laid(), &stretch, &mut errors);
    if !errors.is_empty() {
        return Err(errors);
    }
    scene.stretch = Some(stretch);
    city.lay_a_scene(scene);
    Ok(SceneCity {
        map: city.finish(),
        anchors,
        emptied,
        broken: Vec::new(),
    })
}

fn whole_map(map: &CityMap) -> CellRect {
    let size = map.size_in_tiles();
    CellRect::new(0, 0, size.x, size.y)
}

/// How many refusals are told before a run of tiles off the map is left off: more than the map has tiles.
const MOST_TOLD: usize = 100_000;

fn lay_the_ground(
    city: &mut CityDraft,
    stretch: &mut Stretch,
    listed: &Json,
    errors: &mut Vec<String>,
) {
    let map = whole_map(city.laid());
    let kinds = object(listed, "tiles").as_record();
    for (word, runs) in kinds.into_iter().flat_map(|kinds| kinds.iter()) {
        let kind = words::tile_type(word).unwrap_or(TileType::Building);
        for run in runs.as_list().unwrap_or_default() {
            let [y, first, last] = [0, 1, 2].map(|part| whole_at(Some(run), part) as i32);
            for x in first..=last {
                let tile = Cell::new(x, y);
                if !map.has_cell(tile) {
                    errors.push(format!("stretch.tiles: {} outside the map", cell(tile)));
                    // The file is refused already, and a run of billions would fill the memory with why.
                    if errors.len() >= MOST_TOLD {
                        break;
                    }
                    continue;
                }
                if stretch.tiles.has(&tile) {
                    errors.push(format!("stretch.tiles: {} listed twice", cell(tile)));
                }
                stretch.tiles.insert(tile, kind);
                city.set_tile(tile, kind);
            }
        }
    }
}

/// Whether a lot touches the stretch, a tile beside one of its own or across a corner from it.
fn fronts(stretch: &Stretch, lot: CellRect) -> bool {
    lot.grow(1).cells().any(|tile| stretch.tiles.has(&tile))
}

/// The saved city's lots along the stretch give way to exactly those the file lists, one it moved or added among them.
fn stand_the_buildings(
    city: &mut CityDraft,
    stretch: &mut Stretch,
    listed: &Json,
    errors: &mut Vec<String>,
) {
    let map = city.laid();
    let whole = whole_map(map);
    let least = map.least_building_rows();
    let yards = map.front_yard_lots().to_vec();
    let lots = map.building_lots().iter().copied();
    let kept: Vec<CellRect> = lots.filter(|lot| !fronts(stretch, *lot)).collect();
    city.set_building_lots(&kept);
    for building in list(listed, "buildings") {
        let lot = rect(building.get("lot"));
        if !whole.encloses(lot) || !lot.has_area() {
            errors.push("stretch.buildings: lot outside the map or empty".to_owned());
            continue;
        }
        // A front yard beside her doorstep stands as a low building and is no building lot.
        let is_a_yard = yards.contains(&lot);
        if i64::from(lot.size.y) < least && !is_a_yard {
            errors.push(format!(
                "stretch.buildings: lot {} is {} rows deep, a building needs {least}",
                cell_rect(lot),
                lot.size.y
            ));
            continue;
        }
        if !fronts(stretch, lot) {
            errors.push(format!(
                "stretch.buildings: lot {} does not front the stretch",
                cell_rect(lot)
            ));
        }
        for tile in lot.cells().filter(|tile| stretch.tiles.has(tile)) {
            errors.push(format!(
                "stretch.buildings: lot overlaps authored ground at {}",
                cell(tile)
            ));
        }
        city.fill_rect(lot, TileType::Building);
        if !is_a_yard {
            city.add_building_lot(lot);
        }
        // A lot that is listed twice keeps its first place and its last look.
        let known = stretch
            .buildings
            .iter_mut()
            .find(|(there, _)| *there == lot);
        match known {
            Some((_, look)) => *look = building.clone(),
            None => stretch.buildings.push((lot, building.clone())),
        }
    }
}

/// The trees of the saved city off the stretch, and those the file lists on it.
fn trees(
    map: &CityMap,
    stretch: &Stretch,
    saved: &[Cell],
    listed: &Json,
    errors: &mut Vec<String>,
) -> Vec<Cell> {
    let off_it = |tile: &&Cell| !stretch.tiles.has(tile);
    let mut trees: Vec<Cell> = saved.iter().filter(off_it).copied().collect();
    for tree in list(listed, "trees") {
        let tile = pair(Some(tree));
        if !stretch.tiles.has(&tile)
            || !map.is_walkable(tile)
            || map.street_network().segment_containing(tile).is_none()
            || trees.contains(&tile)
        {
            errors.push(format!(
                "stretch.trees: duplicate tree or no street ground at {}",
                cell(tile)
            ));
        } else {
            trees.push(tile);
        }
    }
    trees
}

/// The things, the litter and the cracks. The parts that stand them read each as the file has it.
fn lay_what_lies_about(
    map: &CityMap,
    stretch: &mut Stretch,
    listed: &Json,
    errors: &mut Vec<String>,
) {
    for (field, said) in [
        ("props", "stretch.props: placement outside the stretch"),
        ("litter", "stretch.litter: placement outside the stretch"),
    ] {
        for piece in list(listed, field) {
            let at = place(piece.get("at").unwrap_or(&Json::Null));
            // A thing is handed on to the parts that stand it, which ask its tile: one at no place is on no stretch.
            if !at.is_finite() || !stretch.tiles.has(&map.grid().tile_at(at)) {
                errors.push(said.to_owned());
            }
        }
    }
    stretch.props = list(listed, "props").to_vec();
    stretch.litter = list(listed, "litter").to_vec();
    for crack in list(listed, "cracks") {
        let part = |index: usize| whole_at(Some(crack), index) as i32;
        let tile = Cell::new(part(0), part(1));
        if !stretch.tiles.has(&tile) {
            errors.push("stretch.cracks: placement outside the stretch".to_owned());
        }
        stretch.cracks.insert(tile, Cell::new(part(2), part(3)));
    }
}

/// Where the named places lie: on the stretch, or in a building it lists, since a door is a part of its building.
fn anchors(
    recipe: &Json,
    map: &CityMap,
    stretch: &Stretch,
    errors: &mut Vec<String>,
) -> OrderedMap<String, Vec2> {
    let mut anchors = OrderedMap::new();
    let named = object(recipe, "anchors").as_record();
    for (name, anchor) in named.into_iter().flat_map(|named| named.iter()) {
        let at = anchor_at(map, anchor);
        let tile = tile_of(map, at);
        let is_in_a_building = || stretch.buildings.iter().any(|(lot, _)| lot.has_cell(tile));
        if !stretch.tiles.has(&tile) && !is_in_a_building() {
            errors.push(format!("anchor.extent: {name} outside the stretch"));
        }
        anchors.insert(name.clone(), at);
    }
    anchors
}
