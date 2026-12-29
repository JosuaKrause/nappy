//! The partition of the city's junctions into regions, made once with the city.
//!
//! Every junction is given a region by a round-robin flood from seeds spread as far apart as the streets allow. Atoms
//! (the junctions round a calm area, round a square, of her home street, of a precinct) are claimed as one, so that
//! ground she can walk round never lies in two regions. Replaces the generation half of `src/routes/region_planner.gd`.

use base::tuning::REGION_COUNT;
use base::{Cell, CellRect, OrderedMap, Random, StreetId, TileType};
use facts::map::street_network::{BlockSide, StreetNetwork};
use facts::{CityDraft, CityNow, WorldMap};
use std::collections::{BTreeSet, VecDeque};

/// Gives every junction its region, writes which regions have calm ground and where the walls' ends stand on the city.
/// `draws` is the maker's stream for this alone, from which the first seed junction is drawn: nothing else is rolled.
/// The old game's `RegionPlanner.assign()`.
pub fn assign_regions(city: &mut CityDraft, draws: &mut Random) {
    let total = StreetNetwork::node_total() as usize;
    let (regions, has_calm) = {
        let now = city.so_far();
        let mut atoms = Atoms::new(total);
        union_the_atoms(now, &mut atoms);
        let neighbors = growth_graph(now);
        let real: Vec<usize> = (0..total)
            .filter(|&node| !neighbors[node].is_empty())
            .collect();
        let seeds = pick_seeds(&neighbors, &real, &mut atoms, draws);
        let regions = grow_regions(total, &neighbors, &mut atoms, &seeds);
        let has_calm = calm_of_the_regions(now, &regions);
        (regions, has_calm)
    };
    city.record_junction_regions(&regions);
    city.record_calm_regions(&has_calm);
    let ends = wall_ends(city.so_far());
    city.record_wall_ends(&ends);
}

/// Union-find over junction numbers, to group the atoms before the growth.
struct Atoms {
    parent: Vec<usize>,
}

impl Atoms {
    fn new(count: usize) -> Self {
        Self {
            parent: (0..count).collect(),
        }
    }

    fn find(&mut self, node: usize) -> usize {
        let mut root = node;
        while self.parent[root] != root {
            root = self.parent[root];
        }
        let mut at = node;
        while self.parent[at] != root {
            let next = self.parent[at];
            self.parent[at] = root;
            at = next;
        }
        root
    }

    fn union(&mut self, a: usize, b: usize) {
        let ra = self.find(a);
        let rb = self.find(b);
        if ra != rb {
            self.parent[ra] = rb;
        }
    }
}

fn node_of(junction: Cell) -> usize {
    StreetNetwork::node_of(junction) as usize
}

/// Joins the junctions of every atom. An alley is an atom of nothing: it is a second kind of crossing.
fn union_the_atoms(city: CityNow<'_>, atoms: &mut Atoms) {
    let map = city.map;
    for area in city.calm_areas() {
        let beside = map
            .calm_edge(area.block)
            .map(|edge| edge.frontage().to_vec())
            .unwrap_or_default();
        union_touch_points(city, atoms, area.rect, &beside);
    }
    // A square is open ground that may border more than one street, and is no calm area.
    for &rect in map.square_lots() {
        let beside = ground_beside(city, rect);
        union_touch_points(city, atoms, rect, &beside);
    }
    let doorstep = city.world_to_tile(map.doorstep_world_position());
    if let Some(home) = map.street_network().segment_containing(doorstep) {
        atoms.union(node_of(home.a()), node_of(home.b()));
    }
    for span in map.precinct_stretches() {
        let corridor = span.corridor as i32;
        let junctions: Vec<Cell> = (span.from_block..span.to_block + 2)
            .map(|block| {
                if span.runs_up {
                    Cell::new(corridor, block as i32)
                } else {
                    Cell::new(block as i32, corridor)
                }
            })
            .collect();
        for &junction in junctions.iter().skip(1) {
            atoms.union(node_of(junctions[0]), node_of(junction));
        }
    }
}

fn union_touch_points(city: CityNow<'_>, atoms: &mut Atoms, rect: CellRect, beside: &[Cell]) {
    let mut first = None;
    for (a, b) in touch_points(city, rect, beside) {
        for junction in [a, b] {
            let node = node_of(junction);
            match first {
                None => first = Some(node),
                Some(first) => atoms.union(first, node),
            }
        }
    }
}

/// Puts the walkable tiles round `tile` that are not yet seen at the end of `queue`, in the old order of ways.
fn queue_walkable_neighbors(
    city: CityNow<'_>,
    tile: Cell,
    visited: &mut BTreeSet<(i32, i32)>,
    queue: &mut Vec<Cell>,
) {
    for way in [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN] {
        let neighbor = tile + way;
        if !visited.contains(&(neighbor.x, neighbor.y)) && city.map.is_walkable(neighbor) {
            visited.insert((neighbor.x, neighbor.y));
            queue.push(neighbor);
        }
    }
}

fn marked(rect: CellRect) -> BTreeSet<(i32, i32)> {
    rect.cells().map(|tile| (tile.x, tile.y)).collect()
}

/// The walkable ground next to a tile of `rect` and outside it, in the reading order of the tiles it is next to.
fn ground_beside(city: CityNow<'_>, rect: CellRect) -> Vec<Cell> {
    let mut visited = marked(rect);
    let mut found = Vec::new();
    for tile in rect.cells() {
        queue_walkable_neighbors(city, tile, &mut visited, &mut found);
    }
    found
}

/// The two junctions of every street the walk from `beside` meets, real or not. A street that is there ends the walk
/// that way; one that was taken out is walked through, so that the stub of a dead end is still covered.
fn touch_points(city: CityNow<'_>, rect: CellRect, beside: &[Cell]) -> Vec<(Cell, Cell)> {
    let map = city.map;
    let mut found = Vec::new();
    let mut seen: BTreeSet<StreetId> = BTreeSet::new();
    let mut visited = marked(rect);
    let mut queue = beside.to_vec();
    visited.extend(queue.iter().map(|tile| (tile.x, tile.y)));
    let mut head = 0;
    while head < queue.len() {
        let tile = queue[head];
        head += 1;
        if let Some(segment) = map.street_network().segment_containing(tile) {
            if seen.insert(segment.key()) {
                found.push((segment.a(), segment.b()));
            }
            if map.has_street(segment.key()) {
                continue;
            }
        }
        queue_walkable_neighbors(city, tile, &mut visited, &mut queue);
    }
    found
}

/// The junctions each junction is joined to by a street that is there, in the order of the network's streets.
fn growth_graph(city: CityNow<'_>) -> Vec<Vec<usize>> {
    let mut neighbors = vec![Vec::new(); StreetNetwork::node_total() as usize];
    for segment in city.map.street_network().segments() {
        if !city.map.has_street(segment.key()) {
            continue;
        }
        let u = node_of(segment.a());
        let v = node_of(segment.b());
        neighbors[u].push(v);
        neighbors[v].push(u);
    }
    neighbors
}

/// How many streets each junction is from `source`; `None` where none lead.
fn distances(neighbors: &[Vec<usize>], source: usize) -> Vec<Option<u32>> {
    let mut found = vec![None; neighbors.len()];
    found[source] = Some(0);
    let mut queue = VecDeque::from([(source, 0_u32)]);
    while let Some((node, far)) = queue.pop_front() {
        for &neighbor in &neighbors[node] {
            if found[neighbor].is_none() {
                found[neighbor] = Some(far + 1);
                queue.push_back((neighbor, far + 1));
            }
        }
    }
    found
}

/// The first seed is drawn, each further one is the junction farthest from all seeds so far whose atom holds none.
fn pick_seeds(
    neighbors: &[Vec<usize>],
    real: &[usize],
    atoms: &mut Atoms,
    draws: &mut Random,
) -> Vec<usize> {
    let mut seeds = Vec::new();
    if real.is_empty() {
        return seeds;
    }
    let first = real[draws.randi_range(0, real.len() as i64 - 1) as usize];
    seeds.push(first);
    let mut used = BTreeSet::from([atoms.find(first)]);
    let mut nearest = distances(neighbors, first);
    while (seeds.len() as i64) < REGION_COUNT && seeds.len() < real.len() {
        let mut best = None;
        let mut best_far = None;
        for &node in real {
            if used.contains(&atoms.find(node)) {
                continue;
            }
            // `None` is less than every distance, as the old -1 was, and never beats the -1 it starts from.
            if nearest[node] > best_far {
                best_far = nearest[node];
                best = Some(node);
            }
        }
        let Some(best) = best else {
            break;
        };
        seeds.push(best);
        used.insert(atoms.find(best));
        for (node, far) in distances(neighbors, best).into_iter().enumerate() {
            if let Some(far) = far
                && nearest[node].is_none_or(|so_far| far < so_far)
            {
                nearest[node] = Some(far);
            }
        }
    }
    seeds
}

/// Each region in turn claims the neighbors of one junction of its frontier, a whole atom with every claim. A junction
/// no street touches is in no region (-1).
fn grow_regions(
    total: usize,
    neighbors: &[Vec<usize>],
    atoms: &mut Atoms,
    seeds: &[usize],
) -> Vec<i32> {
    let mut region_of = vec![-1_i32; total];
    let mut members: OrderedMap<usize, Vec<usize>> = OrderedMap::new();
    for node in 0..total {
        let root = atoms.find(node);
        if !members.has(&root) {
            members.insert(root, Vec::new());
        }
        members.get_mut(&root).expect("inserted above").push(node);
    }
    let mut frontiers: Vec<VecDeque<usize>> = vec![VecDeque::new(); seeds.len()];
    // Every seed's atom is claimed before the turns begin, so that two seeds of one atom are settled by their order.
    for (region, &seed) in seeds.iter().enumerate() {
        if region_of[seed] < 0 {
            let root = atoms.find(seed);
            claim(
                &members,
                root,
                seed,
                region as i32,
                &mut region_of,
                &mut frontiers[region],
            );
        }
    }
    let mut active = true;
    while active {
        active = false;
        for (region, frontier) in frontiers.iter_mut().enumerate() {
            let Some(node) = frontier.pop_front() else {
                continue;
            };
            active = true;
            for &neighbor in &neighbors[node] {
                if region_of[neighbor] >= 0 {
                    continue;
                }
                let root = atoms.find(neighbor);
                claim(
                    &members,
                    root,
                    neighbor,
                    region as i32,
                    &mut region_of,
                    frontier,
                );
            }
        }
    }
    region_of
}

fn claim(
    members: &OrderedMap<usize, Vec<usize>>,
    root: usize,
    otherwise: usize,
    region: i32,
    region_of: &mut [i32],
    frontier: &mut VecDeque<usize>,
) {
    let alone = [otherwise];
    for &member in members.get(&root).map_or(&alone[..], Vec::as_slice) {
        if region_of[member] < 0 {
            region_of[member] = region;
            frontier.push_back(member);
        }
    }
}

/// Which regions hold a calm area: that of the first street that leads to it.
fn calm_of_the_regions(city: CityNow<'_>, region_of: &[i32]) -> Vec<bool> {
    let mut flags = vec![false; REGION_COUNT as usize];
    for area in city.calm_areas() {
        let Some(street) = area.access.first() else {
            continue;
        };
        let region = region_of.get(node_of(street.a())).copied().unwrap_or(-1);
        if let Some(flag) = usize::try_from(region)
            .ok()
            .and_then(|at| flags.get_mut(at))
        {
            *flag = true;
        }
    }
    flags
}

pub(crate) fn region_at(city: CityNow<'_>, junction: Cell) -> i64 {
    if StreetNetwork::in_bounds(junction) {
        city.map.region_of_node(StreetNetwork::node_of(junction))
    } else {
        -1
    }
}

/// The region of a street both of whose ends agree, -1 where it is not there or lies between two.
fn region_of_street(city: CityNow<'_>, key: StreetId) -> i64 {
    let network = city.map.street_network();
    let Some(segment) = network.by_key(key).filter(|_| city.map.has_street(key)) else {
        return -1;
    };
    let at_a = region_at(city, segment.a());
    let at_b = region_at(city, segment.b());
    if at_a == at_b { at_a } else { -1 }
}

/// The two streets a through-alley lies between, or none where either is off the lattice or the lot is no alley.
pub(crate) fn alley_borders(city: CityNow<'_>, lot: CellRect) -> Option<(StreetId, StreetId)> {
    if city.tile_at(lot.position) != TileType::Alley {
        return None;
    }
    let map = city.map;
    let runs_up = lot.size.x < lot.size.y;
    let block = map.block_at(city.tile_rect_to_world(lot).center());
    let (side_a, side_b) = if runs_up {
        (BlockSide::North, BlockSide::South)
    } else {
        (BlockSide::West, BlockSide::East)
    };
    let network = map.street_network();
    Some((
        network.beside_block(block, side_a)?.key(),
        network.beside_block(block, side_b)?.key(),
    ))
}

/// Which end of every street between two regions has the wall: `true` for its `a` end. By default the lower region's
/// end; then the alleys move it, so that as few alleys as can be are crossings. The pass is greedy: a street two alleys
/// ask for differently keeps its default.
fn wall_ends(city: CityNow<'_>) -> OrderedMap<StreetId, bool> {
    let map = city.map;
    let mut at_a: OrderedMap<StreetId, bool> = OrderedMap::new();
    for segment in map.boundary_segments() {
        at_a.insert(
            segment.key(),
            region_at(city, segment.a()) < region_at(city, segment.b()),
        );
    }
    // The ground each street is asked to have; -1 where two alleys asked for different ones.
    let mut demanded: OrderedMap<StreetId, i64> = OrderedMap::new();
    let mut demand = |key: StreetId, region: i64| match demanded.get(&key) {
        None => {
            demanded.insert(key, region);
        }
        Some(&wanted) if wanted != region => {
            demanded.insert(key, -1);
        }
        Some(_) => {}
    };
    for &lot in map.alley_lots() {
        let Some((key_a, key_b)) = alley_borders(city, lot) else {
            continue;
        };
        if !map.has_street(key_a) || !map.has_street(key_b) {
            continue; // no real street on both sides to compare
        }
        let a_region = region_of_street(city, key_a);
        let b_region = region_of_street(city, key_b);
        if a_region >= 0 && b_region >= 0 {
            continue; // both interior: nothing to move and no crossing
        }
        if a_region >= 0 {
            demand(key_b, a_region);
        } else if b_region >= 0 {
            demand(key_a, b_region);
        } else {
            let network = map.street_network();
            let ends = |key: StreetId| {
                let segment = network.by_key(key).expect("found by its key above");
                [region_at(city, segment.a()), region_at(city, segment.b())]
            };
            let of_b = ends(key_b);
            let Some(shared) = ends(key_a).into_iter().find(|region| of_b.contains(region)) else {
                continue;
            };
            if shared >= 0 {
                demand(key_a, shared);
                demand(key_b, shared);
            }
        }
    }
    for (&key, &wanted) in demanded.iter() {
        if wanted < 0 {
            continue;
        }
        let Some(segment) = map.street_network().by_key(key) else {
            continue;
        };
        if region_at(city, segment.a()) == wanted {
            at_a.insert(key, false); // the wall at b, its ground at a
        } else if region_at(city, segment.b()) == wanted {
            at_a.insert(key, true);
        }
    }
    at_a
}

#[cfg(test)]
mod tests;
