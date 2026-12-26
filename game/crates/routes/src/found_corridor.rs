//! The ground round a tree of routes, measured: how far each cell and each street is from it, which streets lie between two
//! of its strands, which junctions it may cross.
//!
//! Replaces `node_depths()`, `segment_depths()`, `gaps()` and `junctions()` of `src/routes/route_tree.gd` and `Corridor.of()`
//! of `src/routes/corridor.gd`.

use crate::growth_graph::Node;
use crate::tree_so_far::TreeSoFar;
use base::{Cell, OrderedMap, OrderedSet, StreetId};
use facts::{CityMap, CityNow, Corridor, FoundCorridor, ReachabilityGrid};

/// The streets the tree runs along, in the order it came onto them. A street it only ends on, beside a park, is none.
pub(crate) fn streets_run_along(
    map: &CityMap,
    grid: &ReachabilityGrid,
    tree: &TreeSoFar,
) -> OrderedSet<StreetId> {
    tree.nodes()
        .filter(|node| tree.is_run_through(*node))
        .filter_map(|node| {
            let tile = grid.any_tile_of(node as i64);
            map.street_network().segment_containing(tile)
        })
        .map(|street| street.key())
        .collect()
}

/// Measures the ground round `tree`, which runs along the streets `along`. `beside_parks` are the streets beside the calm
/// areas it was grown for, each a park's edge and no way between two strands.
pub(crate) fn measure(
    city: CityNow<'_>,
    grid: &ReachabilityGrid,
    tree: &TreeSoFar,
    along: &OrderedSet<StreetId>,
    beside_parks: &OrderedSet<StreetId>,
    home_street: StreetId,
) -> FoundCorridor {
    let map = city.map;
    let absent = city.blocked_segments(&OrderedSet::new());
    let is_crossed_at = |junction: Cell, by_one_across: StreetId| {
        map.street_network()
            .at_junction(junction)
            .iter()
            .map(|street| street.key())
            .any(|key| key.runs_up != by_one_across.runs_up && along.has(&key))
    };
    let gaps = map
        .street_network()
        .segments()
        .iter()
        .filter(|street| {
            let key = street.key();
            !along.has(&key)
                && !absent.has(&key)
                && !beside_parks.has(&key)
                && is_crossed_at(street.a(), key)
                && is_crossed_at(street.b(), key)
        })
        .map(|street| street.key())
        .collect();
    FoundCorridor {
        node_depth: depths_of_nodes(grid, tree),
        segment_depth: depths_of_streets(map, along),
        gaps,
        junctions: junctions_of(map, grid, tree, along),
        home_street: Some(home_street),
    }
}

/// How many steps of the grid each node is from the tree. Over all the ground there is, since this is about what lies near
/// and not about where a route may run.
fn depths_of_nodes(grid: &ReachabilityGrid, tree: &TreeSoFar) -> Vec<u8> {
    let mut depths = vec![Corridor::DEEP as u8; grid.node_count() as usize];
    let mut ring: Vec<Node> = tree.nodes().collect();
    for &node in &ring {
        depths[node] = 0;
    }
    // What is farther counts as this deep and is not looked for.
    for depth in 1..Corridor::DEEP as u8 {
        let mut next = Vec::new();
        for node in ring {
            for pair in grid.neighbors(node as i64) {
                let to = pair.neighbor as Node;
                if depths[to] > depth {
                    depths[to] = depth;
                    next.push(to);
                }
            }
        }
        ring = next;
    }
    depths
}

/// How many turnings each street is from the tree. **A street answers whole and not cell by cell**: she may be anywhere
/// across it, and by its cells two thirds of a street the tree runs along would be ground beside the tree.
fn depths_of_streets(map: &CityMap, along: &OrderedSet<StreetId>) -> OrderedMap<StreetId, i64> {
    let mut depths: OrderedMap<StreetId, i64> = along.iter().map(|key| (*key, 0)).collect();
    let mut ring: Vec<StreetId> = along.iter().copied().collect();
    let mut depth = 0;
    while !ring.is_empty() {
        depth += 1;
        let mut next = Vec::new();
        for key in ring {
            let Some(street) = map.street_network().by_key(key) else {
                continue;
            };
            for junction in [street.a(), street.b()] {
                for beside in map.street_network().at_junction(junction) {
                    if !depths.has(&beside.key()) {
                        depths.insert(beside.key(), depth);
                        next.push(beside.key());
                    }
                }
            }
        }
        ring = next;
    }
    depths
}

/// Every junction a walk along a route might cross: those at both ends of each street the tree runs along, and those a route
/// passes. Neither is among the other: a route may leave its street by an archway before the far junction, and one that comes
/// from ground on no street crosses a junction no street of the tree names.
fn junctions_of(
    map: &CityMap,
    grid: &ReachabilityGrid,
    tree: &TreeSoFar,
    along: &OrderedSet<StreetId>,
) -> Vec<Cell> {
    let ends = along
        .iter()
        .filter_map(|key| map.street_network().by_key(*key))
        .flat_map(|street| [street.a(), street.b()]);
    let passed = tree
        .nodes()
        .map(|node| map.lattice().junction_at(grid.any_tile_of(node as i64)))
        .filter(|junction| *junction != Cell::new(-1, -1));
    let found: OrderedSet<Cell> = ends.chain(passed).collect();
    found.iter().copied().collect()
}

#[cfg(test)]
mod tests;
