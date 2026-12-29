//! **The two ways out of the city**, from the building's side door: one to the tunnel in the north, one to the bridge in the
//! south, each by at most three calm places. Replaces `src/finale/finale_planner.gd`.
//!
//! A day grows many routes, so that it can be won whichever way she goes. The escape has one way out, so each of these is a
//! single walk, and the second keeps off every cell of the first. No way goes through an alley, nor through a calm place it
//! does not stop at. What stands on and off them is placed by the day's own code, which is handed the walk as it is handed
//! a day's routes ([`facts::DayWalk::Escape`]).

use base::{Cell, CityExit, OrderedMap, OrderedSet, Vec2, sort};
use facts::map::tiles::Tile;
use facts::plan::placing::runs_through;
use facts::{CityMap, CityNow, EscapeWalk, ReachabilityGrid, WorldMap};

/// The most calm places each way stops at. A city with fewer than six gives each way half of them, as most cities do on
/// the last night, when many parks are taken.
const PARKS_EACH: usize = 3;
/// The smallest calm ground that is a place, in tiles: a courtyard. Less is a corner of one, too small to walk in.
const SMALLEST_CALM_AREA: usize = 16;

/// Calm ground in one piece: a park, a zone of several blocks, a square or a courtyard, which nobody has to tell apart.
#[derive(Clone, Debug)]
struct CalmPlace {
    middle: Cell,
    nodes: Vec<i64>,
}

/// One way out.
#[derive(Clone, Debug)]
pub struct Chain {
    pub exit: CityExit,
    /// How many calm places it stops at.
    pub stops: usize,
    /// The cells it goes through, in order, each once.
    pub cells: OrderedSet<Cell>,
    /// Every step of it, as the grid's nodes.
    pub nodes: Vec<i64>,
    /// Whether every leg of it could be walked. So in a city as the generator makes it, and **not in every city on the last
    /// night's ground**, the one she walks: in a few the way to the bridge is the door's cell alone, with one calm place
    /// counted that it never reaches (city 61017 is one). The old game answers the same: a fault carried over.
    pub is_whole: bool,
}

/// The escape's way through the city.
#[derive(Clone, Debug)]
pub struct EscapeRoute {
    chains: [Chain; 2],
    walk: EscapeWalk,
}

impl EscapeRoute {
    /// The way through `city`. The same for the same city, a section begun again included.
    pub fn through(city: CityNow<'_>) -> Self {
        let map = city.map;
        let cells = map.route_cells();
        let grid = ReachabilityGrid::build(city, None);
        let start = side_door(map);
        let mut places = calm_places(city, &grid);
        sort::sort_custom(&mut places, |a, b| a.middle.y < b.middle.y);
        let each = PARKS_EACH.min(places.len() / 2);
        // Each way goes in one direction: the northern places from the south, the southern ones as they come.
        let northern: Vec<usize> = (0..each).rev().collect();
        let southern: Vec<usize> = (places.len() - each..places.len()).collect();
        let mut ground_of = OrderedMap::new();
        for (index, place) in places.iter().enumerate() {
            for node in &place.nodes {
                ground_of.insert(*node, index);
            }
        }
        let streets = OnTheGrid {
            grid: &grid,
            places: &places,
            ground_of: &ground_of,
        };
        let alleys = cells_of_through_alleys(map);
        let ends = [CityExit::Tunnel, CityExit::Bridge].map(|exit| exit_tile(map, exit));
        let tunnel = streets.grow(start, &northern, ends[0], CityExit::Tunnel, &alleys);
        // The door's own cell is on both ways.
        let mut taken = tunnel.cells.clone();
        taken.erase(&cells.cell_of(start));
        for cell in alleys.iter() {
            taken.insert(*cell);
        }
        let bridge = streets.grow(start, &southern, ends[1], CityExit::Bridge, &taken);
        let mut open = OrderedSet::new();
        for cell in tunnel.cells.iter().chain(bridge.cells.iter()) {
            open.insert(*cell);
        }
        let walk = walk_over(map, &open, start, ends);
        Self {
            chains: [tunnel, bridge],
            walk,
        }
    }

    /// Where she comes out of the building, in the world: where the city's section puts her down.
    pub fn side_door(map: &CityMap) -> Vec2 {
        map.grid().middle_of(side_door(map))
    }

    /// The two ways out of the city, where her own control ends: each the middle of the road, on the last row she can stand
    /// on. What the city's section is won at. Not where the portal and the deck are drawn, which is past that row.
    pub fn thresholds(map: &CityMap) -> OrderedMap<CityExit, Vec2> {
        let middle = map.lattice().up().middle_px(map.main_road_corridor());
        [CityExit::Tunnel, CityExit::Bridge]
            .into_iter()
            .map(|exit| {
                let row = map.grid().middle_of(exit_tile(map, exit));
                (exit, Vec2::new(middle, row.y()))
            })
            .collect()
    }

    /// What the planner of a day is handed for it.
    pub fn walk(&self) -> &EscapeWalk {
        &self.walk
    }

    /// The way to the tunnel and the one to the bridge.
    pub fn chains(&self) -> &[Chain; 2] {
        &self.chains
    }

    /// The line of the run's log: where each way goes, how much of the city stays open, and how many `placements` the walk
    /// was planned with.
    pub fn summary(&self, placements: usize) -> String {
        let mut parts: Vec<String> = Vec::new();
        for chain in &self.chains {
            let incomplete = if chain.is_whole { "" } else { " (incomplete)" };
            parts.push(format!(
                "{} via {} calm, {} cells{incomplete}",
                chain.exit.name(),
                chain.stops,
                chain.cells.len(),
            ));
        }
        parts.push(format!(
            "{} open streets, {placements} placements",
            self.walk.streets.len()
        ));
        parts.join(" | ")
    }
}

/// The cells of both ways as the walk a day is planned round.
fn walk_over(map: &CityMap, open: &OrderedSet<Cell>, start: Cell, ends: [Cell; 2]) -> EscapeWalk {
    let cells = map.route_cells();
    let mut walk = EscapeWalk {
        streets: Vec::new(),
        tiles: OrderedSet::new(),
        street_tiles: OrderedSet::new(),
        end_tiles: OrderedSet::new(),
        starts_in: map
            .street_network()
            .segment_containing(start)
            .map(|street| street.key()),
        start: map.grid().middle_of(start),
        ends: ends.map(|end| map.grid().middle_of(end)).to_vec(),
        corridor: None,
    };
    for cell in open.iter() {
        for tile in cells.rect_of(*cell).cells() {
            walk.tiles.insert(tile);
        }
    }
    // A street the way only turns at is none it walks: it is sealed, and nothing of the escape's stands on it.
    for street in map.street_network().segments() {
        if map.has_street(street.key()) && runs_through(street, cells, open, None) {
            walk.streets.push(street.key());
            for tile in street.tile_rect().cells() {
                walk.street_tiles.insert(tile);
            }
        }
    }
    // A seal keeps off the mouth of a court the way stops in, with one archway as with two.
    for block in map.blocks_with_layouts() {
        let archways = map.layout_of(block).map(|layout| layout.passage_rects());
        for tile in archways
            .into_iter()
            .flatten()
            .flat_map(|mouth| map.rect_tiles(mouth))
        {
            if open.has(&cells.cell_of(tile)) {
                walk.end_tiles.insert(tile);
            }
        }
    }
    walk
}

fn cells_of_through_alleys(map: &CityMap) -> OrderedSet<Cell> {
    let mut found = OrderedSet::new();
    for tile in map.alley_lots().iter().flat_map(|lot| map.rect_tiles(*lot)) {
        if map.is_in_a_through_alley(tile) {
            found.insert(map.route_cells().cell_of(tile));
        }
    }
    found
}

/// The grid the ways are walked on, with whose calm ground each of its nodes is.
struct OnTheGrid<'a> {
    grid: &'a ReachabilityGrid,
    places: &'a [CalmPlace],
    ground_of: &'a OrderedMap<i64, usize>,
}

impl OnTheGrid<'_> {
    /// One way: the door, each stop in turn, the exit, off every cell of `shut`. A leg goes over no calm ground but that of
    /// the stop it leaves and the one it goes to.
    fn grow(
        &self,
        start: Cell,
        stops: &[usize],
        end: Cell,
        exit: CityExit,
        shut: &OrderedSet<Cell>,
    ) -> Chain {
        let mut chain = Chain {
            exit,
            stops: 0,
            cells: OrderedSet::new(),
            nodes: Vec::new(),
            is_whole: false,
        };
        let mut here = self.grid.node_at(start);
        if here < 0 {
            return chain;
        }
        chain.nodes.push(here);
        chain.cells.insert(self.grid.cell_of(here));
        let mut left = None;
        for stop in stops {
            chain.stops += 1;
            let targets = &self.places[*stop].nodes;
            let Some(there) = self.go(&mut chain, here, targets, shut, [left, Some(*stop)]) else {
                return chain;
            };
            here = there;
            left = Some(*stop);
        }
        let last = self.grid.node_at(end);
        chain.is_whole = last >= 0
            && self
                .go(&mut chain, here, &[last], shut, [left, None])
                .is_some();
        chain
    }

    /// Goes from `from` to the nearest of `targets`, writes the way on `chain` and answers where it ended; `None` where
    /// there is no way.
    fn go(
        &self,
        chain: &mut Chain,
        from: i64,
        targets: &[i64],
        shut: &OrderedSet<Cell>,
        allowed: [Option<usize>; 2],
    ) -> Option<i64> {
        let mut wanted = OrderedSet::new();
        for target in targets {
            wanted.insert(*target);
        }
        if wanted.has(&from) {
            return Some(from);
        }
        let mut before = OrderedMap::new();
        before.insert(from, from);
        let mut open = vec![from];
        let mut next_open = 0;
        let mut found = None;
        while let (Some(node), None) = (open.get(next_open).copied(), found) {
            next_open += 1;
            for edge in self.grid.neighbors(node) {
                let next = edge.neighbor;
                let ground = self.ground_of.get(&next);
                if before.has(&next)
                    || shut.has(&self.grid.cell_of(next))
                    || ground.is_some_and(|place| !allowed.contains(&Some(*place)))
                {
                    continue;
                }
                before.insert(next, node);
                if wanted.has(&next) {
                    found = Some(next);
                    break;
                }
                open.push(next);
            }
        }
        let end = found?;
        let mut way = vec![end];
        let mut at = end;
        while at != from {
            at = *before.get(&at)?;
            way.push(at);
        }
        for node in way.iter().rev() {
            chain.nodes.push(*node);
            chain.cells.insert(self.grid.cell_of(*node));
        }
        Some(end)
    }
}

/// The tile she comes out on: beside her block, on the side away from the main road, or on the west where that is no
/// neighbor. The next ground she can stand on, where that is built over.
fn side_door(map: &CityMap) -> Cell {
    let home = map.home_block_coordinate();
    let blocks = map.lot_blocks(home);
    let tiles = map.lattice().blocks_rect(blocks);
    let row = tiles.position.y + tiles.size.y / 2;
    let west = Cell::new(tiles.position.x - 1, row);
    let east = Cell::new(tiles.end().x, row);
    let sides = if map.is_main_road(true, i64::from(blocks.position.x)) {
        [east, west]
    } else {
        [west, east]
    };
    sides
        .into_iter()
        .chain(map.perimeter_tiles(home))
        .find(|tile| map.is_walkable(*tile))
        .unwrap_or_else(|| map.grid().tile_at(map.doorstep_world_position()))
}

/// The last tile of the main road she can stand on at one end of the city: in the tunnel's mouth, or where the road runs
/// out onto the bridge.
fn exit_tile(map: &CityMap, exit: CityExit) -> Cell {
    let main = map.lattice().up();
    let column = (main.start_of(map.main_road_corridor()) + main.road_start()) as i32;
    let (edge, inward) = match exit {
        CityExit::Tunnel => (0, 1),
        CityExit::Bridge => (map.size_in_tiles().y - 1, -1),
    };
    (0..map.lattice().across().width() as i32)
        .map(|rows| Cell::new(column, edge + rows * inward))
        .find(|tile| map.is_walkable(*tile))
        .unwrap_or(Cell::new(column, edge))
}

/// Every piece of calm ground that is large enough to be a place, in the order its first tile comes row by row.
fn calm_places(city: CityNow<'_>, grid: &ReachabilityGrid) -> Vec<CalmPlace> {
    let size = city.map.size_in_tiles();
    let is_calm = |tile: Cell| city.in_bounds(tile) && Tile::is_calm(city.tile_at(tile));
    let mut seen = OrderedSet::new();
    let mut found = Vec::new();
    for tile in base::CellRect::at(Cell::ZERO, size).cells() {
        if seen.has(&tile) || !is_calm(tile) {
            continue;
        }
        let mut nodes = OrderedSet::new();
        let mut sum = Cell::ZERO;
        let mut count = 0;
        let mut open = vec![tile];
        seen.insert(tile);
        while let Some(here) = open.pop() {
            count += 1;
            sum += here;
            let node = grid.node_at(here);
            if node >= 0 {
                nodes.insert(node);
            }
            for step in [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN] {
                if is_calm(here + step) && seen.insert(here + step) {
                    open.push(here + step);
                }
            }
        }
        if count >= SMALLEST_CALM_AREA && !nodes.is_empty() {
            found.push(CalmPlace {
                middle: sum / count as i32,
                nodes: nodes.iter().copied().collect(),
            });
        }
    }
    found
}

#[cfg(test)]
mod tests;
