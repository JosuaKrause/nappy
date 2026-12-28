//! The streets a day closes off its routes. Replaces the planning half of `src/routes/closure_planner.gd`.
//!
//! **A closure is checked before it is accepted, never repaired afterwards**: a candidate is taken only if, with it shut,
//! enough calm ground and the day's own target can still be walked to from the door.

use super::DayToPlan;
use super::counts;
use base::hash::hash_text;
use base::{Cell, OrderedSet, Random, RunTrace, StreetId, run_trace, words};
use facts::map::street_network::Segment;
use facts::plan::placing::places_to_reach_today;
use facts::{
    CalmArea, CityMap, CityNow, ClosureKind, FireStreets, ParkFence, ReachabilityGrid, RegionPlan,
    RoadClosure, Tile, Today, WorldMap,
};
use rows::fixture::Kind as FixtureKind;

/// How much more often a street between two routes is picked than one that only stands beside a route: what she sees
/// shut while on her way is where a closure says the most.
const CLOSURE_GAP_BIAS: f64 = 4.0;

/// How much more often a street that stands beside the routes is picked than one far from them.
const CLOSURE_WALL_BIAS: f64 = 5.0;

/// The calm areas she must still be able to walk to on any day.
const MIN_CALM_AREAS_REACHABLE: usize = 2;

/// How much likelier a fallen tree is on a street that has trees than its weight alone says, against the others.
const FALLEN_TREE_STREET_BIAS: f64 = 6.0;

pub(super) fn plan(
    day: DayToPlan<'_>,
    map: &CityMap,
    today: &mut Today,
    region: &RegionPlan,
    fires: &FireStreets,
    draws: &mut Random,
    trace: &mut RunTrace,
) -> Vec<RoadClosure> {
    let (mut chosen, emptied) =
        close_streets(day, CityNow { map, today }, region, fires, draws, trace);
    today.set_closure_tree_pits(&emptied);
    if let Some(block) = today.fenced_park_block() {
        chosen.extend(ParkFence::fence(map, block));
    }
    chosen
}

/// The closures, and the tree pits their fallen trees leave empty.
fn close_streets(
    day: DayToPlan<'_>,
    city: CityNow<'_>,
    region: &RegionPlan,
    fires: &FireStreets,
    draws: &mut Random,
    trace: &mut RunTrace,
) -> (Vec<RoadClosure>, Vec<Cell>) {
    let mut chosen = Vec::new();
    let mut emptied = Vec::new();
    let map = city.map;
    let number = day.spec.day_number();
    let wanted = counts::count_on(number, map.city_seed());
    if wanted <= 0 {
        return (chosen, emptied);
    }
    let home = map
        .street_network()
        .segment_containing(city.world_to_tile(map.doorstep_world_position()));
    let areas = city.calm_areas();
    let Some(home) = home else {
        return (chosen, emptied);
    };
    if areas.len() < MIN_CALM_AREAS_REACHABLE {
        return (chosen, emptied);
    }
    let mut hand = counts::kinds_for(number, map.city_seed());
    let reached = RoadClosure::kinds_on(number);
    let grid = city.lattice_grid();
    let tree_streets = city.fixtures().streets_with(FixtureKind::StreetTree);
    let mut today_closed: OrderedSet<StreetId> = OrderedSet::new();
    let places = places_to_reach_today(city, number, Some(region));
    for segment in shuffled_candidates(city, home, &areas, day, region, draws) {
        if chosen.len() as i64 >= wanted {
            break;
        }
        let key = segment.key();
        if fires.keeps_open(key) {
            continue;
        }
        today_closed.insert(key);
        if invariant_holds(city, &grid, &areas, &today_closed, &places) {
            let crane = crane_offered(map, number, &segment, &reached);
            let kind = name_kind(&mut hand, &reached, draws, tree_streets.has(&key), crane);
            chosen.push(RoadClosure::of_a_street(kind, segment));
            if kind == ClosureKind::FallenTree {
                // The street's own tree falls, the one nearest its middle, and its pit is left empty.
                let center = city.tile_rect_to_world(segment.tile_rect()).center();
                if let Some(pit) = city
                    .fixtures()
                    .nearest(FixtureKind::StreetTree, key, center)
                {
                    emptied.push(pit.tile());
                }
            }
        } else {
            today_closed.erase(&key);
            trace.note(
                "plan",
                format!(
                    "day {number}: closing {} off the corridor would have cut the calm",
                    run_trace::tile(segment.a())
                ),
            );
        }
    }
    (chosen, emptied)
}

/// Whether, with `closed` shut, what she must reach today and enough calm areas can still be walked to from the door.
pub(super) fn invariant_holds(
    city: CityNow<'_>,
    grid: &ReachabilityGrid,
    areas: &[CalmArea],
    closed: &OrderedSet<StreetId>,
    places: &[Vec<Cell>],
) -> bool {
    let mut blocked = barrier_tiles(city, closed);
    for &tile in city.today.closed_tile_set().iter() {
        blocked.insert(tile);
    }
    let home = city.world_to_tile(city.map.doorstep_world_position());
    let reached = grid.flood(&[home], &blocked);
    let can = |tile: Cell| grid.reaches(tile, &reached);
    if !places
        .iter()
        .all(|place| place.iter().any(|&tile| can(tile)))
    {
        return false;
    }
    let reachable = areas
        .iter()
        .filter(|area| {
            city.map
                .rect_tiles(area.rect)
                .into_iter()
                .any(|tile| Tile::is_calm(city.tile_at(tile)) && can(tile))
        })
        .count();
    reachable >= MIN_CALM_AREAS_REACHABLE
}

/// The tiles the barriers of the closed streets stand on: both mouths of each.
fn barrier_tiles(city: CityNow<'_>, closed: &OrderedSet<StreetId>) -> OrderedSet<Cell> {
    let mut tiles = OrderedSet::new();
    for &key in closed.iter() {
        // Ground a calm zone painted over is no street with a barrier on it.
        if !city.map.has_street(key) {
            continue;
        }
        let Some(segment) = city.map.street_network().by_key(key) else {
            continue;
        };
        for at_a in [true, false] {
            for tile in city.map.rect_tiles(segment.mouth_rect(at_a)) {
                tiles.insert(tile);
            }
        }
    }
    tiles
}

/// The streets that may be closed, in the order they are tried: off the routes, the home street, the ways into calm
/// ground, the region's boundary and the main road, drawn one after another by weight.
pub(super) fn shuffled_candidates(
    city: CityNow<'_>,
    home: &Segment,
    areas: &[CalmArea],
    day: DayToPlan<'_>,
    region: &RegionPlan,
    draws: &mut Random,
) -> Vec<Segment> {
    let tree = day.tree;
    let rim: OrderedSet<StreetId> = tree.rim().into_iter().collect();
    let gaps: OrderedSet<StreetId> = tree.gaps().into_iter().collect();
    let access: OrderedSet<StreetId> = areas
        .iter()
        .flat_map(|area| area.access.iter().map(Segment::key))
        .collect();
    let boundary: OrderedSet<StreetId> = region
        .wall_segments()
        .iter()
        .chain(region.door_segments())
        .map(Segment::key)
        .collect();
    let mut pool: Vec<Segment> = Vec::new();
    let mut weights: Vec<f64> = Vec::new();
    for segment in city.map.street_network().segments() {
        let key = segment.key();
        if key == home.key()
            || !city.map.has_street(key)
            || tree.is_on_the_tree(key)
            || access.has(&key)
            || boundary.has(&key)
            || city.map.is_main_road_segment(segment)
        {
            continue;
        }
        pool.push(*segment);
        let weight = if rim.has(&key) {
            CLOSURE_WALL_BIAS
        } else {
            1.0
        };
        weights.push(if gaps.has(&key) {
            weight * CLOSURE_GAP_BIAS
        } else {
            weight
        });
    }
    let mut order = Vec::new();
    while !pool.is_empty() {
        let index = pick_weighted(&weights, draws);
        order.push(pool.remove(index));
        weights.remove(index);
    }
    order
}

fn pick_weighted(weights: &[f64], draws: &mut Random) -> usize {
    let mut total = 0.0;
    for weight in weights {
        total += weight;
    }
    let mut roll = draws.randf() * total;
    for (index, weight) in weights.iter().enumerate() {
        roll -= weight;
        if roll <= 0.0 {
            return index;
        }
    }
    weights.len() - 1
}

/// The cause of one closed street: a fallen tree on most streets that have trees, which takes nothing from the hand;
/// else the next one out of the day's hand, and a crane in its place where the street takes one.
fn name_kind(
    hand: &mut Vec<ClosureKind>,
    reached: &[ClosureKind],
    draws: &mut Random,
    street_has_trees: bool,
    crane_offered: bool,
) -> ClosureKind {
    if street_has_trees {
        let fallen = counts::weight_of(ClosureKind::FallenTree) * FALLEN_TREE_STREET_BIAS;
        let mut others = 0.0;
        for &kind in reached {
            if !RoadClosure::offered_by_street(kind) {
                others += counts::weight_of(kind);
            }
        }
        if draws.randf() * (fallen + others) < fallen {
            return ClosureKind::FallenTree;
        }
    }
    let at = draws.randi_range(0, hand.len() as i64 - 1);
    let picked = hand.remove(at as usize);
    if crane_offered && RoadClosure::a_crane_may_take(picked) {
        ClosureKind::Crane
    } else {
        picked
    }
}

/// Whether this street gets a crane today: it has room for one and its own draw, by city, day and street, says so.
fn crane_offered(map: &CityMap, day: i64, street: &Segment, reached: &[ClosureKind]) -> bool {
    if !reached.contains(&ClosureKind::Crane) || !RoadClosure::takes_a_crane(map, street) {
        return false;
    }
    let seed = hash_text(&format!(
        "closure-crane:{}:{day}:{}",
        map.city_seed(),
        words::street(street.key())
    ));
    Random::new(seed).randf() < RoadClosure::CRANE_OFFER
}

#[cfg(test)]
mod tests;
