//! The street trees: a few runs of three to five blocks of ordinary street in a district, planted along both curbs.
//! Replaces `src/city/street_trees.gd`.

use base::hash::hash_text;
use base::tuning::CITY_BLOCKS;
use base::{BlockPurpose, Cell, Random, StreetId, StreetKind, StreetLattice, Vec2};
use facts::map::crowd_lanes::CrowdLanes;
use facts::{CityNow, TutorialGround, WorldMap};
use rows::fixture::{Fixture, Kind};
use rows::{PictureSizes, tree_pictures};
use std::collections::BTreeSet;

const MOUTH_MARGIN_TILES: i64 = 1;
const RUN_TRIES: i64 = 240;
const PLANT_CHANCE: f64 = 0.55;
const RUN_MAX_BLOCKS: i64 = 5;
const RUN_MIN_BLOCKS: i64 = 3;
const RUNS: usize = 6;

/// A straight run of blocks of one street.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Run {
    pub(crate) horizontal: bool,
    pub(crate) index: i64,
    pub(crate) first: i64,
    pub(crate) length: i64,
}

impl Run {
    fn keys(&self) -> impl Iterator<Item = StreetId> + '_ {
        (0..self.length).map(|i| self.key(self.first + i))
    }

    fn key(&self, block: i64) -> StreetId {
        let junction = if self.horizontal {
            Cell::new(block as i32, self.index as i32)
        } else {
            Cell::new(self.index as i32, block as i32)
        };
        StreetId {
            junction,
            runs_up: !self.horizontal,
        }
    }
}

/// Whether an authored scene painted its own ground, and so lists its own trees.
pub(crate) fn has_recipe_dawn_ground(city: CityNow<'_>) -> bool {
    city.map
        .scene()
        .is_some_and(|scene| !scene.dawn_tiles.is_empty())
}

/// The least distance between two pits of a run.
fn pit_spacing(lattice: &StreetLattice, horizontal: bool) -> f64 {
    2.0 * lattice.cross_streets(!horizontal).period_px()
}

/// The runs of this city, from a stream of its own by the city's seed.
fn runs(city: CityNow<'_>) -> Vec<Run> {
    let name = format!("street_tree_runs:{}", city.map.city_seed());
    let mut draws = Random::new(hash_text(&name));
    let mut found: Vec<Run> = Vec::new();
    let mut taken: BTreeSet<StreetId> = BTreeSet::new();
    for _try in 0..RUN_TRIES {
        if found.len() >= RUNS {
            break;
        }
        let horizontal = draws.randi_range(0, 1) == 0;
        let length = draws.randi_range(RUN_MIN_BLOCKS, RUN_MAX_BLOCKS);
        let (along_blocks, lines) = if horizontal {
            (CITY_BLOCKS.x, CITY_BLOCKS.y)
        } else {
            (CITY_BLOCKS.y, CITY_BLOCKS.x)
        };
        let along_blocks = i64::from(along_blocks);
        if length > along_blocks {
            continue;
        }
        let index = draws.randi_range(0, i64::from(lines));
        let first = draws.randi_range(0, along_blocks - length);
        let run = Run {
            horizontal,
            index,
            first,
            length,
        };
        if !is_plantable(city, &run, &taken) || is_too_close(city.map.lattice(), &run, &found) {
            continue;
        }
        taken.extend(run.keys());
        found.push(run);
    }
    found
}

/// Every street tree of the city, run by run and curb by curb.
pub(crate) fn planted(city: CityNow<'_>, sizes: &PictureSizes) -> Vec<Fixture> {
    let map = city.map;
    let mut found = Vec::new();
    if has_recipe_dawn_ground(city) {
        for &tile in map.scene().map_or(&[][..], |scene| &scene.trees) {
            if let Some(segment) = map.street_network().segment_containing(tile) {
                found.push(tree_at(
                    sizes,
                    city.tile_to_world(tile),
                    tile,
                    segment.key(),
                ));
            }
        }
        return found;
    }
    let home = map.home_tile_rect();
    let door_tile = Cell::new(home.position.x, home.end().y);
    let bare = kept_for_what_shuts_a_side_street(city);
    for run in runs(city) {
        for &offset in map.lattice().streets(!run.horizontal).curb_lanes() {
            let name = format!(
                "street_tree:{}:{}:{}:{}:{}",
                map.city_seed(),
                i32::from(!run.horizontal),
                run.index,
                run.first,
                offset
            );
            let mut draws = Random::new(hash_text(&name));
            plant_side(
                city, sizes, &run, offset, &mut draws, door_tile, &bare, &mut found,
            );
        }
    }
    if let Some(scene) = map.scene() {
        for tree in &mut found {
            if let Some(&moved_to) = scene.tree_moves.get(&tree.tile()) {
                let street = tree.street();
                *tree = tree_at(sizes, city.tile_to_world(moved_to), moved_to, street);
            }
        }
    }
    found
}

fn tree_at(sizes: &PictureSizes, at: Vec2, tile: Cell, street: StreetId) -> Fixture {
    let reach = tree_pictures::widest_reach(sizes);
    Fixture::new(
        Kind::StreetTree,
        at,
        tile,
        street,
        Vec2::new(1.0, 1.0) * reach,
    )
}

fn is_plantable(city: CityNow<'_>, run: &Run, taken: &BTreeSet<StreetId>) -> bool {
    let map = city.map;
    run.keys().all(|key| {
        if taken.contains(&key) || !map.has_street(key) {
            return false;
        }
        let Some(segment) = map.street_network().by_key(key) else {
            return false;
        };
        let vertical = !segment.is_horizontal();
        let (index, middle) = if vertical {
            (segment.a().x, segment.a().y)
        } else {
            (segment.a().y, segment.a().x)
        };
        let along = map
            .lattice()
            .cross_streets(vertical)
            .block_middle(i64::from(middle));
        if map.street_kind(vertical, i64::from(index), along) != StreetKind::Ordinary {
            return false;
        }
        let other = if segment.is_horizontal() {
            Cell::UP
        } else {
            Cell::LEFT
        };
        [segment.a(), segment.a() + other].into_iter().any(|block| {
            map.has_plan_for(block)
                && matches!(
                    map.starting_purpose(block),
                    BlockPurpose::Residential | BlockPurpose::Commercial
                )
        })
    })
}

fn min_run_gap_blocks(lattice: &StreetLattice, horizontal: bool) -> i64 {
    let crossing = lattice.cross_streets(!horizontal);
    let first = crossing.end_of(0) + MOUTH_MARGIN_TILES;
    let last = crossing.end_of(0) + crossing.block() - 1 - MOUTH_MARGIN_TILES;
    let over_a_block = crossing.px_of(last) - crossing.px_of(first);
    let blocks = ((pit_spacing(lattice, horizontal) + over_a_block) / crossing.period_px()).ceil();
    (blocks as i64).max(1)
}

fn is_too_close(lattice: &StreetLattice, run: &Run, found: &[Run]) -> bool {
    let needed = min_run_gap_blocks(lattice, run.horizontal);
    found
        .iter()
        .filter(|other| other.horizontal == run.horizontal && other.index == run.index)
        .any(|other| {
            let gap = if run.first > other.first {
                run.first - (other.first + other.length - 1)
            } else {
                other.first - (run.first + run.length - 1)
            };
            gap < needed
        })
}

/// The tiles that stay bare for what a lesson stands across a side street.
fn kept_for_what_shuts_a_side_street(city: CityNow<'_>) -> BTreeSet<(i32, i32)> {
    let map = city.map;
    let mut kept = BTreeSet::new();
    if !map.home_tile_rect().has_area() {
        return kept;
    }
    let made;
    let ground = match map.tutorial_ground() {
        Some(ground) => ground,
        None => {
            made = TutorialGround::for_city(
                map.main_road_corridor(),
                map.city_seed(),
                map.home_block_coordinate(),
                map.lattice(),
            );
            &made
        }
    };
    for key in ground.marked_streets() {
        let Some(street) = map.street_network().by_key(key) else {
            continue;
        };
        if !street.is_horizontal() {
            continue;
        }
        let tiles = street.tile_rect();
        let margin = MOUTH_MARGIN_TILES as i32 + 1;
        for &lane in street.section(map.lattice()).curb_lanes() {
            for x in tiles.position.x + margin..tiles.end().x - margin {
                kept.insert((x, tiles.position.y + lane as i32));
            }
        }
    }
    kept
}

#[allow(clippy::too_many_arguments)] // the old function's own inputs
fn plant_side(
    city: CityNow<'_>,
    sizes: &PictureSizes,
    run: &Run,
    offset: i64,
    draws: &mut Random,
    door_tile: Cell,
    bare: &BTreeSet<(i32, i32)>,
    found: &mut Vec<Fixture>,
) {
    let lattice = city.map.lattice();
    let street = lattice.streets(!run.horizontal);
    let crossing = lattice.cross_streets(!run.horizontal);
    let cross_tile = (street.start_of(run.index) + offset) as i32;
    let cross = CrowdLanes::lane_center(street, run.index, offset);
    let mut last_along = f64::NEG_INFINITY;
    let spacing = pit_spacing(lattice, run.horizontal);
    for i in 0..run.length {
        let block = run.first + i;
        let key = run.key(block);
        let base = crossing.end_of(block);
        for k in MOUTH_MARGIN_TILES..crossing.block() - MOUTH_MARGIN_TILES {
            let along_tile = base + k;
            let tile = if run.horizontal {
                Cell::new(along_tile as i32, cross_tile)
            } else {
                Cell::new(cross_tile, along_tile as i32)
            };
            if (tile.x - door_tile.x)
                .abs()
                .max((tile.y - door_tile.y).abs())
                <= 1
            {
                continue;
            }
            if draws.randf() >= PLANT_CHANCE || bare.contains(&(tile.x, tile.y)) {
                continue;
            }
            let along_world = lattice.grid().axis(!run.horizontal).middle_of(along_tile);
            if last_along > f64::NEG_INFINITY && (along_world - last_along).abs() < spacing {
                continue;
            }
            let at = if run.horizontal {
                Vec2::new(along_world, cross)
            } else {
                Vec2::new(cross, along_world)
            };
            found.push(tree_at(sizes, at, tile, key));
            last_along = along_world;
        }
    }
}

#[cfg(test)]
mod tests;
