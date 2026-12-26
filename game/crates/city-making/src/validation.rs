//! Whether a made city keeps every guarantee, asked of the city as it came out. A rule of placing is a promise about one
//! choice, and this is said of the whole, by something that placed none of it.

use crate::arcs::MIN_CALM_BLOCKS_AT_END;
use crate::calm_ground::{OPEN_CALM, calm_may_lie_here, least_walk_to_calm};
use crate::pieces::least_rows_of;
use crate::power_station::{POWER_STATION_MIN_BLOCKS_FROM_HOME, blocks_from_home};
use crate::purposes::{MIN_CALM_BLOCKS, single};
use crate::zones::{MIN_CALM_ZONES, the_square};
use crate::{CellSet, StreetSet};
use base::words::{cell, cell_rect, street};
use base::{BlockPurpose, Cell, CellRect, OrderedMap, StreetKind, tuning};
use facts::{BlockPlan, CityNow, LessonWalk, Tile};
use ports::CityChecks;
use rows::resistance_steps::swing_day;

/// One guarantee: why the city does not keep it, once for each place where it does not.
type Guarantee = fn(CityNow<'_>, &dyn CityChecks) -> Vec<String>;

/// In the order they are asked. The walks over the whole map come after what a count answers, since a seed that is given up
/// for its calm should not cost them.
const GUARANTEES: [Guarantee; 10] = [
    every_building_is_deep_enough,
    every_front_yard_is_solid_and_empty,
    there_is_calm_enough,
    no_two_calm_areas_touch,
    there_is_a_zone_to_walk_through,
    enough_stays_calm,
    all_ground_is_reached,
    the_calm_is_a_walk_away,
    every_calm_area_is_reached,
    the_station_and_the_tutorial_stand,
];

/// Why the city is given up, none where it keeps every guarantee.
pub(crate) fn first_problem(city: CityNow<'_>, checks: &dyn CityChecks) -> Option<String> {
    problems(city, checks).next()
}

/// Every guarantee the city does not keep, in words, for the authored scenes, which say what they mean to break. The street
/// outside her door is no question: her home is cut into the edge of a block, and there is a street beside every block.
pub fn validation_problems(city: CityNow<'_>, checks: &dyn CityChecks) -> Vec<String> {
    problems(city, checks).collect()
}

fn problems<'a>(
    city: CityNow<'a>,
    checks: &'a dyn CityChecks,
) -> impl Iterator<Item = String> + 'a {
    // Nothing further can be asked of a city with no home.
    let has_a_home = city.map.home_tile_rect().size != Cell::ZERO;
    let homeless = (!has_a_home).then(|| "no home was placed".to_owned());
    let asked = if has_a_home { &GUARANTEES[..] } else { &[] };
    let broken = asked.iter().flat_map(move |kept| kept(city, checks));
    homeless.into_iter().chain(broken)
}

fn every_building_is_deep_enough(city: CityNow<'_>, _: &dyn CityChecks) -> Vec<String> {
    let too_shallow = |lot: &CellRect| {
        let least = least_rows_of(city.map, *lot);
        (i64::from(lot.size.y) < least).then(|| {
            format!(
                "building lot {} is {} row deep, a building here needs {least}: a wall and a roof",
                cell_rect(*lot),
                lot.size.y
            )
        })
    };
    let lots = city.map.building_lots().iter();
    lots.filter_map(too_shallow).collect()
}

/// A tile she could walk in a front yard is a hole in a wall, and a building over one is a house where none fits.
fn every_front_yard_is_solid_and_empty(city: CityNow<'_>, _: &dyn CityChecks) -> Vec<String> {
    let map = city.map;
    let wrong = |yard: &CellRect| {
        let what = if yard.cells().any(|tile| map.is_walkable(tile)) {
            "walkable ground"
        } else if map.building_lots().iter().any(|lot| lot.intersects(*yard)) {
            "built over"
        } else {
            return None;
        };
        Some(format!("front yard {} is {what}", cell_rect(*yard)))
    };
    map.front_yard_lots().iter().filter_map(wrong).collect()
}

fn there_is_calm_enough(city: CityNow<'_>, _: &dyn CityChecks) -> Vec<String> {
    let areas = city.today.calm_blocks_now().len() as i64;
    let problem = (areas < MIN_CALM_BLOCKS)
        .then(|| format!("only {areas} calm blocks, need {MIN_CALM_BLOCKS}"));
    problem.into_iter().collect()
}

/// Asked of every block of every calm lot, courtyards too, and over corners too: the anchors of two zones can be three apart
/// while the zones touch.
fn no_two_calm_areas_touch(city: CityNow<'_>, _: &dyn CityChecks) -> Vec<String> {
    let mut area_of: OrderedMap<Cell, Cell> = OrderedMap::new();
    for anchor in city.today.calm_blocks_now() {
        for block in city.map.lot_blocks(*anchor).cells() {
            area_of.insert(block, *anchor);
        }
    }
    let half_the_ring = [Cell::RIGHT, Cell::DOWN, Cell::new(1, 1), Cell::new(1, -1)];
    let mut found = Vec::new();
    for (block, area) in area_of.iter() {
        for step in half_the_ring {
            if let Some(other) = area_of.get(&(*block + step)).filter(|other| *other != area) {
                let (one, other) = (cell(*area), cell(*other));
                found.push(format!(
                    "calm areas {one} and {other} are in each other's ring"
                ));
            }
        }
    }
    found
}

/// The open zones alone: an apartment complex is a lot of several blocks as well, and nobody walks across it.
fn there_is_a_zone_to_walk_through(city: CityNow<'_>, _: &dyn CityChecks) -> Vec<String> {
    let map = city.map;
    let open: Vec<Cell> = map
        .zone_anchors()
        .into_iter()
        .filter(|anchor| OPEN_CALM.contains(&map.starting_purpose(*anchor)))
        .map(|anchor| map.zone_footprint(anchor).size)
        .collect();
    let mut found = Vec::new();
    if (open.len() as i64) < MIN_CALM_ZONES {
        found.push(format!(
            "only {} open multi-block calm zones, need {MIN_CALM_ZONES}",
            open.len()
        ));
    }
    if !open.contains(&the_square()) {
        found.push(format!(
            "no open calm zone is {} blocks square",
            tuning::CALM_ZONE_BLOCKS
        ));
    }
    found
}

/// Calm that lasts to the end of the run, and the park of day 12's task.
fn enough_stays_calm(city: CityNow<'_>, _: &dyn CityChecks) -> Vec<String> {
    let plans = city.map.plans_by_block();
    let lasting = plans.values().filter(|plan| plan.stays_calm()).count();
    let mut found = Vec::new();
    if lasting < MIN_CALM_BLOCKS_AT_END {
        found.push(format!(
            "only {lasting} blocks stay calm for the whole run, need {MIN_CALM_BLOCKS_AT_END}"
        ));
    }
    if swing_day() > 0 && city.map.swing_park().is_none() {
        found.push("no park with a playground for day 12's swing".to_owned());
    }
    found
}

fn all_ground_is_reached(city: CityNow<'_>, _: &dyn CityChecks) -> Vec<String> {
    let map = city.map;
    let field = city.walk_field(map.home_tile_rect().position, &CellSet::new());
    let reached = field.iter().filter(|steps| **steps >= 0).count();
    let posts = map.post_tiles();
    let is_ground = |tile: Cell| Tile::is_walkable(city.tile_at(tile)) && !posts.has(&tile);
    let whole = CellRect::at(Cell::ZERO, map.size_in_tiles());
    let standable = whole.cells().filter(|tile| is_ground(*tile)).count();
    let problem = (reached != standable).then(|| {
        format!(
            "{} of {standable} walkable tiles are cut off from the home",
            standable as i64 - reached as i64
        )
    });
    problem.into_iter().collect()
}

fn the_calm_is_a_walk_away(city: CityNow<'_>, _: &dyn CityChecks) -> Vec<String> {
    let field = city.walk_field_from(&city.calm_tiles(), &CellSet::new());
    let from_home = city.map.home_tile_rect().cells();
    let steps = from_home
        .map(|tile| city.map.distance_at(&field, tile))
        .filter(|steps| *steps >= 0)
        .min()
        .unwrap_or(-1);
    let least = least_walk_to_calm(city.map.lattice());
    let problem = (steps < least)
        .then(|| format!("home is only {steps} tiles from calm ground, need {least}"));
    problem.into_iter().collect()
}

/// What stands in the streets for good cuts no calm area off. One way is what may never fail; that there are two is each
/// day's to see to.
fn every_calm_area_is_reached(city: CityNow<'_>, _: &dyn CityChecks) -> Vec<String> {
    let home = city.map.home_street();
    let blocked = city.blocked_segments(&StreetSet::new());
    let network = city.map.street_network();
    let is_cut_off = |access: &[facts::Segment]| network.route_count(home, access, &blocked, 1) < 1;
    city.calm_areas()
        .iter()
        .filter(|area| is_cut_off(&area.access))
        .map(|area| {
            let block = cell(area.block);
            format!("calm area {block} cannot be reached from the home street")
        })
        .collect()
}

fn the_station_and_the_tutorial_stand(city: CityNow<'_>, checks: &dyn CityChecks) -> Vec<String> {
    let station = whats_wrong_with_the_station(city);
    let tutorial = whats_wrong_with_the_tutorial(city, checks);
    station.into_iter().chain(tutorial).collect()
}

/// Every city has a power station: a large building two blocks wide, its door on a street far enough from the home and in
/// another region than hers.
fn whats_wrong_with_the_station(city: CityNow<'_>) -> Option<String> {
    let map = city.map;
    if !map.has_power_station() {
        return Some("no power station was placed".to_owned());
    }
    let blocks = map.power_station_blocks();
    if !map.big_building_pairs().contains(&blocks) || blocks.size != Cell::new(2, 1) {
        return Some(format!(
            "the power station {} is not a two-block-wide landmark",
            cell_rect(blocks)
        ));
    }
    let door_street = map.power_station_door_street();
    let Some(door_street) = door_street.filter(|street| map.has_street(street.key())) else {
        return Some("the power station's door does not open onto a street".to_owned());
    };
    // A street is named by the block to its south, and the door is on the one to its north.
    let away = blocks_from_home(door_street.key().junction + Cell::UP);
    if away < POWER_STATION_MIN_BLOCKS_FROM_HOME {
        return Some(format!(
            "the power station's door is {away} blocks from the home, need {POWER_STATION_MIN_BLOCKS_FROM_HOME}"
        ));
    }
    let is_in_hers = map.ground_region_of(door_street).unwrap_or(-1) == map.home_region();
    is_in_hers.then(|| "the power station's door is in the home's region".to_owned())
}

/// The ground of the tutorial, where the city was laid with one: each street of it stands and is ordinary all along, since a
/// precinct's paving may reach in from one end; each block beside its walks is plain; and each walk holds.
fn whats_wrong_with_the_tutorial(city: CityNow<'_>, checks: &dyn CityChecks) -> Option<String> {
    let map = city.map;
    let ground = map.tutorial_ground()?;
    for key in ground.marked_streets() {
        let named = street(key);
        let Some(segment) = map
            .street_network()
            .by_key(key)
            .filter(|_| map.has_street(key))
        else {
            return Some(format!(
                "the tutorial's street {named} is not a street of the city"
            ));
        };
        let is_ordinary = |tile: &Cell| {
            map.street_kind_at(!segment.is_horizontal(), *tile) == StreetKind::Ordinary
        };
        if let Some(tile) = segment.tile_rect().cells().find(|tile| !is_ordinary(tile)) {
            let at = cell(tile);
            return Some(format!(
                "the tutorial's street {named} is not an ordinary street at {at}"
            ));
        }
    }
    for block in ground.plain_blocks() {
        if map.lot_blocks(block) != single(block)
            || map.starting_purpose(block) != BlockPurpose::Residential
        {
            let block = cell(block);
            return Some(format!(
                "the tutorial's block {block} is not plain residential"
            ));
        }
    }
    let walks = ground.walks();
    walks
        .iter()
        .zip(["first", "second"])
        .find_map(|(walk, name)| {
            let problem = whats_wrong_with_a_walk(city, walk, checks)?;
            Some(format!("the tutorial's {name} walk: {problem}"))
        })
}

/// A walk of the tutorial: its junctions and the far one of its park's street are paved on neither street, its park is one
/// block with a playground where calm may lie, its route is found, and there is another calm area for her to reach.
fn whats_wrong_with_a_walk(
    city: CityNow<'_>,
    walk: &LessonWalk,
    checks: &dyn CityChecks,
) -> Option<String> {
    let map = city.map;
    let mut junctions = walk.junctions();
    junctions.push(walk.park_street_far_junction());
    for junction in junctions {
        let mut tiles = map.lattice().box_rect(junction).cells();
        if let Some(tile) = tiles.find(|tile| !map.is_driveable_at(true, *tile)) {
            let (junction, at) = (cell(junction), cell(tile));
            return Some(format!("its junction {junction} is paved at {at}"));
        }
    }
    let block = walk.park_block();
    let park = cell(block);
    if !calm_may_lie_here(single(block), map) {
        return Some(format!("its park {park} stands where calm ground may not"));
    }
    let has_a_playground = map
        .layout_of(block)
        .is_some_and(|layout| layout.has_playground());
    if map.lot_blocks(block) != single(block)
        || map.plan_of(block).map(BlockPlan::starting_purpose) != Some(BlockPurpose::Park)
        || !has_a_playground
    {
        return Some(format!(
            "its park {park} is not a one-block park with a playground"
        ));
    }
    let Some(route) = checks.lesson_route(city, walk) else {
        let why = "its route has a street or a park missing, or no doorstep to start from";
        return Some(why.to_owned());
    };
    let is_stuck = !route.reaches_a_second_area(city);
    is_stuck
        .then(|| "no other calm area is reached from the doorstep with its ground out".to_owned())
}

#[cfg(test)]
mod tests;
