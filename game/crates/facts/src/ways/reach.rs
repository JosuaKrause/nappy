//! What can be reached: the ground as nodes joined where one tile leads into the next, and the flood over them.
//!
//! Replaces `src/routes/reachability_grid.gd`, `src/routes/reachability_flood.gd`.

use crate::below::*;

/// How many keys a flood takes up in one step: a fraction of a millisecond on the day's ground, so that who asks between
/// two steps whether the time is spent overruns it by little.
const KEYS_A_STEP: usize = 128;

/// The order in which a tile's neighbors are looked at.
const STEPS: [Cell; 4] = [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN];

/// The tile graph, contracted into the cells of the streets' lattice (`RouteCells`): a park's frontage, a
/// courtyard's one archway and an alley's width as a connection count all fall out of the tiles, with no rule of
/// their own. A cell is wholly sidewalk, wholly road or wholly block, since it is one band of the lattice each way,
/// so a cell answers for every one of its tiles which street it is on and which part of it.
#[derive(Clone, Debug)]
pub struct ReachabilityGrid {
    /// The map's, in tiles.
    size: Cell,
    /// The cells the tiles are contracted into, the map's own (`CityMap.route_cells()`).
    cells: RouteCells,
    /// tile flat index -> node id, or -1 where the tile is not walkable.
    node_of_tile: Vec<i32>,
    /// node id -> cell coordinate it belongs to.
    cell_of_node: Vec<Cell>,
    /// node id -> where it is a row of tiles over a road that is crossed and not walked along, whether that street runs
    /// across the screen: no step along the street leads in or out of one.
    row_over: Vec<Option<bool>>,
    /// What every node is left by, node after node.
    edges: Vec<BoundaryPair>,
    /// node id -> where its own begin in `edges`; the end of the last behind them.
    edges_from: Vec<usize>,
}

impl ReachabilityGrid {
    pub const NONE: i64 = -1;

    /// Builds the grid from a day's tiles. Cheap enough to do once a day: every cell is a handful of `passable`
    /// lookups and the edges are found once, not searched per query. A tile is ground in it where `mover` may stand
    /// (`CityMap.passable()`), `Mover.lattice()` when none is named: the city as built, a precinct's posts
    /// included, so every flood over it sees the row shut the way her body does.
    /// The old default of `mover`: `null`.
    pub fn build(map: CityNow<'_>, mover: Option<Mover>) -> Self {
        Self::of(map, mover.unwrap_or_else(Mover::lattice), false)
    }

    /// The same for [`Mover::lattice`] with **every street's road crossed and not walked along**: each row of its tiles
    /// from one sidewalk to the other is a piece of its own, which leads to the sidewalks at its two ends and not to the
    /// row beside it. So a street with a thing on each of its sidewalks leads past them nowhere. A junction's box is
    /// walked as it is.
    pub fn with_roads_crossed_alone(map: CityNow<'_>) -> Self {
        Self::of(map, Mover::lattice(), true)
    }

    fn of(map: CityNow<'_>, ground: Mover, roads_are_crossed_alone: bool) -> Self {
        let size = map.size_in_tiles();
        let cells = map.map.route_cells().clone();
        let mut grid = Self {
            size,
            node_of_tile: vec![Self::NONE as i32; (size.x * size.y).max(0) as usize],
            cell_of_node: Vec::new(),
            row_over: Vec::new(),
            edges: Vec::new(),
            edges_from: Vec::new(),
            cells,
        };
        // Where each column and row of cells starts, with the end of the last one behind it: asked once an axis, since
        // every cell is read twice.
        let count = grid.cells.count();
        let columns: Vec<i32> = (0..=count.x)
            .map(|x| grid.cells.rect_of(Cell::new(x, 0)).position.x)
            .collect();
        let rows: Vec<i32> = (0..=count.y)
            .map(|y| grid.cells.rect_of(Cell::new(0, y)).position.y)
            .collect();
        for (row, y) in rows.windows(2).zip(0..) {
            for (column, x) in columns.windows(2).zip(0..) {
                let tiles =
                    CellRect::new(column[0], row[0], column[1] - column[0], row[1] - row[0]);
                let open: Vec<Cell> = tiles
                    .cells()
                    .filter(|tile| map.passable(*tile, ground))
                    .collect();
                // A cell that is open ground throughout, as nearly every one is, is one piece.
                let crossed = roads_are_crossed_alone
                    .then(|| road_across(map, tiles.position))
                    .flatten();
                let pieces = if open.is_empty() {
                    Vec::new()
                } else if let Some(runs_across) = crossed {
                    rows_over_the_road(&open, runs_across)
                } else if open.len() as i64 == tiles.area() {
                    vec![open]
                } else {
                    pieces_of(&open)
                };
                for piece in pieces {
                    let node = grid.cell_of_node.len() as i32;
                    grid.cell_of_node.push(Cell::new(x, y));
                    grid.row_over.push(crossed);
                    for tile in piece {
                        // The last cells reach past the edge of a map that ends inside a band; no tile there is open.
                        if let Some(at) = grid.flat(tile) {
                            grid.node_of_tile[at] = node;
                        }
                    }
                }
            }
        }
        grid.join_the_cells(&columns, &rows);
        grid
    }

    pub fn node_count(&self) -> i64 {
        self.cell_of_node.len() as i64
    }

    /// The node a tile belongs to, or `NONE` when the tile is not walkable or out of bounds.
    pub fn node_at(&self, tile: Cell) -> i64 {
        self.flat(tile)
            .map_or(Self::NONE, |at| i64::from(self.node_of_tile[at]))
    }

    /// The cell a node belongs to.
    pub fn cell_of(&self, node: i64) -> Cell {
        self.cell_of_node[node as usize]
    }

    /// A tile of a node's cell, for translating a route back to the streets it touches. Any tile does, since
    /// `StreetNetwork.segment_containing` answers the same way for every tile of one cell.
    pub fn any_tile_of(&self, node: i64) -> Cell {
        self.cells.rect_of(self.cell_of(node)).position
    }

    /// The base neighbors of a node: `[neighbor node id, tile in this node, tile in the neighbor]` for every
    /// boundary tile pair. Used by `RouteTree`'s own walk, which grows on the grid as it is — today's closures are
    /// never in it, because the tree is grown before they are chosen.
    /// Old name: `neighbours`.
    pub fn neighbors(&self, node: i64) -> &[BoundaryPair] {
        let node = node as usize;
        &self.edges[self.edges_from[node]..self.edges_from[node + 1]]
    }

    /// Whether a step from `tile` to `next`, the one beside it, is one this ground takes.
    pub fn joins(&self, tile: Cell, next: Cell) -> bool {
        let goes_across = tile.y == next.y;
        [tile, next].into_iter().all(|one| {
            let node = self.node_at(one);
            node != Self::NONE && self.row_over[node as usize] != Some(goes_across)
        })
    }

    /// Every tile reached from `sources`, as the set of query keys a caller hands to `reaches()`. `blocked` is on
    /// top of the day's own walkable tiles, never instead of them — a closure's barrier, an event's obstruction
    /// circle, whatever the caller is asking "what if this were gone" about.
    pub fn flood(&self, sources: &[Cell], blocked: &CellSet) -> Reached {
        let mut taken = self.begin_flood(sources, blocked);
        taken.finish(self);
        taken.reached
    }

    /// The flood `flood()` makes, not yet taken a step of (`ReachabilityFlood`): the same keys reached over the
    /// same `blocked` tiles whichever way it is run, whole or a few keys at a time. `blocked` is read as it stands
    /// at each step, so the caller leaves it as it is until the flood is done or dropped.
    pub fn begin_flood(&self, sources: &[Cell], blocked: &CellSet) -> ReachabilityFlood {
        let mut flood = ReachabilityFlood {
            blocked: blocked.clone(),
            reached: Reached::of(self.node_count() as usize),
            queue: Vec::new(),
            head: 0,
        };
        // The nodes a blocked tile lies in may not be answered for whole. One nobody can stand on is in none.
        for tile in blocked.iter() {
            let node = self.node_at(*tile);
            if node != Self::NONE {
                flood.reached.touched[node as usize] = true;
            }
        }
        for source in sources {
            flood.reach(self, *source);
        }
        flood
    }

    /// Whether `tile` is in a `reached` set `flood()` returned for the same `blocked` ordered map.
    pub fn reaches(&self, tile: Cell, reached: &Reached) -> bool {
        let node = self.node_at(tile);
        let Some(node) = usize::try_from(node).ok() else {
            return false;
        };
        // What was reached of no grid at all, before the first flood, holds nothing.
        match reached.touched.get(node) {
            Some(true) => reached.tiles.has(&tile),
            Some(false) => reached.nodes[node],
            None => false,
        }
    }

    /// The middle of `cell` on the ground, in px (`RouteCells::middle_of()`).
    pub(crate) fn middle_of(&self, cell: Cell) -> Vec2 {
        self.cells.middle_of(cell)
    }

    /// Where `tile` is in a list of the map's tiles by row; none off the map.
    fn flat(&self, tile: Cell) -> Option<usize> {
        let is_on_the_map =
            tile.x >= 0 && tile.y >= 0 && tile.x < self.size.x && tile.y < self.size.y;
        is_on_the_map.then(|| (tile.y * self.size.x + tile.x) as usize)
    }

    /// The edges over the right and the lower side of every cell, both ways over the side between two tiles that can be
    /// walked. Every pair of tiles is kept, not one a pair of nodes: a flood that finds one of them blocked still has the
    /// others. A node's own stand in the order they are met.
    fn join_the_cells(&mut self, columns: &[i32], rows: &[i32]) {
        let mut met: Vec<(usize, BoundaryPair)> = Vec::new();
        let mut join = |here: Cell, there: Cell| {
            if !self.joins(here, there) {
                return;
            }
            let (from, to) = (self.node_at(here), self.node_at(there));
            let over = |neighbor, here, there| BoundaryPair {
                neighbor,
                here,
                there,
            };
            met.push((from as usize, over(to, here, there)));
            met.push((to as usize, over(from, there, here)));
        };
        for row in rows.windows(2) {
            for column in columns.windows(2) {
                for y in row[0]..row[1] {
                    join(Cell::new(column[1] - 1, y), Cell::new(column[1], y));
                }
                for x in column[0]..column[1] {
                    join(Cell::new(x, row[1] - 1), Cell::new(x, row[1]));
                }
            }
        }
        let Some((_, any)) = met.first().copied() else {
            self.edges_from = vec![0; self.cell_of_node.len() + 1];
            return;
        };
        // Counted first, then each laid behind the last of its node.
        let mut next = vec![0; self.cell_of_node.len() + 1];
        for (node, _) in &met {
            next[node + 1] += 1;
        }
        for node in 1..next.len() {
            next[node] += next[node - 1];
        }
        self.edges_from = next.clone();
        self.edges = vec![any; met.len()];
        for (node, pair) in met {
            self.edges[next[node]] = pair;
            next[node] += 1;
        }
    }
}

/// Where the cell that begins at `tile` is the road of a street, whether that street runs across the screen.
fn road_across(map: CityNow<'_>, tile: Cell) -> Option<bool> {
    if map.tile_at(tile) != TileType::Road {
        return None;
    }
    let street = map.map.street_network().segment_containing(tile)?;
    Some(street.is_horizontal())
}

/// The pieces of a road's `open` tiles, each row of them over the road for itself.
fn rows_over_the_road(open: &[Cell], runs_across: bool) -> Vec<Vec<Cell>> {
    let along = |tile: &Cell| if runs_across { tile.x } else { tile.y };
    let mut rows: Vec<i32> = open.iter().map(along).collect();
    rows.sort_unstable();
    rows.dedup();
    let row_at = |at: i32| -> Vec<Cell> {
        let row = open.iter().filter(|tile| along(tile) == at);
        row.copied().collect()
    };
    rows.into_iter()
        .flat_map(|at| pieces_of(&row_at(at)))
        .collect()
}

/// The pieces of `open`, a cell's tiles that can be walked in reading order, that hang together side by side: two tiles
/// that meet only at a corner are two pieces. In the order of their first tiles.
fn pieces_of(open: &[Cell]) -> Vec<Vec<Cell>> {
    let mut left: CellSet = open.iter().copied().collect();
    let mut pieces = Vec::new();
    for first in open {
        if !left.erase(first) {
            continue;
        }
        let mut piece = vec![*first];
        let mut head = 0;
        while let Some(at) = piece.get(head).copied() {
            for step in STEPS {
                if left.erase(&(at + step)) {
                    piece.push(at + step);
                }
            }
            head += 1;
        }
        pieces.push(piece);
    }
    pieces
}

/// One flood of a `ReachabilityGrid` taken a few keys at a time, so a caller that has the time before the answer is
/// asked for spends it a step at a frame and not in the call that wants the answer.
#[derive(Clone, Debug, PartialEq)]
pub struct ReachabilityFlood {
    blocked: CellSet,
    reached: Reached,
    /// What was reached, in that order; what stands before `head` has been taken up.
    queue: Vec<Taken>,
    head: usize,
}

/// One entry of a flood: a node taken whole, or one tile of a node a blocked tile lies in.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Taken {
    Node(i64),
    Tile(Cell),
}

impl ReachabilityFlood {
    /// Reaches `tile`: its node where nothing blocked lies in it, the tile alone where something does, and nothing where
    /// it is blocked or cannot be walked.
    fn reach(&mut self, grid: &ReachabilityGrid, tile: Cell) {
        let node = grid.node_at(tile);
        if node == ReachabilityGrid::NONE {
            return;
        }
        let at = node as usize;
        if !self.reached.touched[at] {
            if !std::mem::replace(&mut self.reached.nodes[at], true) {
                self.reached.count += 1;
                self.queue.push(Taken::Node(node));
            }
        } else if !self.blocked.has(&tile) && self.reached.tiles.insert(tile) {
            self.queue.push(Taken::Tile(tile));
        }
    }

    /// Takes up at most `KEYS_A_STEP` keys and reaches what lies beside them. Nothing on a flood that is done.
    pub fn advance(&mut self, grid: &ReachabilityGrid) {
        for _ in 0..KEYS_A_STEP {
            let Some(next) = self.queue.get(self.head).copied() else {
                return;
            };
            self.head += 1;
            match next {
                Taken::Tile(tile) => {
                    for step in STEPS {
                        if grid.joins(tile, tile + step) {
                            self.reach(grid, tile + step);
                        }
                    }
                }
                Taken::Node(node) => {
                    for pair in grid.neighbors(node) {
                        self.reach(grid, pair.there);
                    }
                }
            }
        }
    }

    /// Whether every key reached has been taken up.
    pub fn is_done(&self) -> bool {
        self.head >= self.queue.len()
    }

    /// Takes every step that is left.
    pub fn finish(&mut self, grid: &ReachabilityGrid) {
        while !self.is_done() {
            self.advance(grid);
        }
    }

    /// The set of query keys reached, as `ReachabilityGrid.flood()` answers it, to hand to
    /// `ReachabilityGrid.reaches()` with the same `blocked`. Only of a flood that is done.
    pub fn reached(&self) -> &Reached {
        debug_assert!(self.is_done(), "asked of a flood that is not done");
        &self.reached
    }
}

/// One pair of tiles where a node leads into the next.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct BoundaryPair {
    pub neighbor: i64,
    /// The tile in the node asked about.
    pub here: Cell,
    /// The tile beside it, in the neighbor.
    pub there: Cell,
}

/// What a flood reached. A node no blocked tile lies in is reached whole; one with blocked tiles in it is reached tile
/// by tile, so the two are kept apart, and whoever asks need not hand the blocked tiles in again.
///
/// The old game's flood gives one dictionary of keys with the touched nodes hidden under a key of their own.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Reached {
    /// node id -> whether it was reached whole.
    nodes: Vec<bool>,
    /// How many of them were.
    count: usize,
    tiles: CellSet,
    /// node id -> whether a blocked tile lies in it.
    touched: Vec<bool>,
}

impl Reached {
    /// Nothing reached yet of so many nodes.
    fn of(nodes: usize) -> Self {
        Self {
            nodes: vec![false; nodes],
            count: 0,
            tiles: CellSet::new(),
            touched: vec![false; nodes],
        }
    }

    /// How many keys were reached, a node or a tile each: about what making the flood again costs.
    pub fn size(&self) -> i64 {
        (self.count + self.tiles.len()) as i64
    }
}

#[cfg(test)]
mod tests;
