//! What can be reached: the ground as nodes joined where one tile leads into the next, and the flood over them.
//!
//! Replaces `src/routes/reachability_grid.gd`, `src/routes/reachability_flood.gd`.

use crate::below::*;

/// The tile graph, contracted into the cells of the streets' lattice (`RouteCells`): a park's frontage, a
/// courtyard's one archway and an alley's width as a connection count all fall out of the tiles, with no rule of
/// their own. A cell is wholly sidewalk, wholly road or wholly block, since it is one band of the lattice each way,
/// so a cell answers for every one of its tiles which street it is on and which part of it.
#[derive(Clone, Debug)]
pub struct ReachabilityGrid {
    /// The cells the tiles are contracted into, the map's own (`CityMap.route_cells()`).
    cells: RouteCells,
    /// tile flat index -> node id, or -1 where the tile is not walkable.
    node_of_tile: Vec<i32>,
    /// node id -> cell coordinate it belongs to.
    cell_of_node: Vec<Cell>,
    /// node id -> Array of `[neighbor node id, tile in this node, tile in the neighbor]`.
    edges: Vec<Vec<BoundaryPair>>,
}

impl ReachabilityGrid {
    pub const NONE: i64 = -1;

    /// Builds the grid from a day's tiles. Cheap enough to do once a day: every cell is a handful of `passable`
    /// lookups and the edges are found once, not searched per query. A tile is ground in it where `mover` may stand
    /// (`CityMap.passable()`), `Mover.lattice()` when none is named: the city as built, a precinct's posts
    /// included, so every flood over it sees the row shut the way her body does.
    /// The old default of `mover`: `null`.
    pub fn build(map: &CityMap, mover: Option<Mover>) -> Self {
        todo!()
    }

    pub fn node_count(&self) -> i64 {
        todo!()
    }

    /// The node a tile belongs to, or `NONE` when the tile is not walkable or out of bounds.
    pub fn node_at(&self, tile: Cell) -> i64 {
        todo!()
    }

    /// The cell a node belongs to.
    pub fn cell_of(&self, node: i64) -> Cell {
        todo!()
    }

    /// A tile of a node's cell, for translating a route back to the streets it touches. Any tile does, since
    /// `StreetNetwork.segment_containing` answers the same way for every tile of one cell.
    pub fn any_tile_of(&self, node: i64) -> Cell {
        todo!()
    }

    /// The base neighbors of a node: `[neighbor node id, tile in this node, tile in the neighbor]` for every
    /// boundary tile pair. Used by `RouteTree`'s own walk, which grows on the grid as it is — today's closures are
    /// never in it, because the tree is grown before they are chosen.
    /// Old name: `neighbours`.
    pub fn neighbors(&self, node: i64) -> &[BoundaryPair] {
        todo!()
    }

    /// Every tile reached from `sources`, as the set of query keys a caller hands to `reaches()`. `blocked` is on
    /// top of the day's own walkable tiles, never instead of them — a closure's barrier, an event's obstruction
    /// circle, whatever the caller is asking "what if this were gone" about.
    pub fn flood(&self, sources: &[Cell], blocked: &CellSet) -> Reached {
        todo!()
    }

    /// The flood `flood()` makes, not yet taken a step of (`ReachabilityFlood`): the same keys reached over the
    /// same `blocked` tiles whichever way it is run, whole or a few keys at a time. `blocked` is read as it stands
    /// at each step, so the caller leaves it as it is until the flood is done or dropped.
    pub fn begin_flood(&self, sources: &[Cell], blocked: &CellSet) -> ReachabilityFlood {
        todo!()
    }

    /// Whether `tile` is in a `reached` set `flood()` returned for the same `blocked` ordered map.
    pub fn reaches(&self, tile: Cell, reached: &Reached) -> bool {
        todo!()
    }
}

/// One flood of a `ReachabilityGrid` taken a few keys at a time, so a caller that has the time before the answer is
/// asked for spends it a step at a frame and not in the call that wants the answer.
#[derive(Clone, Debug, PartialEq)]
pub struct ReachabilityFlood {
    blocked: CellSet,
    dirty: Vec<i64>,
    reached: Reached,
    queue: Vec<i64>,
    head: i64,
}

impl ReachabilityFlood {
    /// Takes up at most `KEYS_A_STEP` keys and reaches what lies beside them. Nothing on a flood that is done.
    pub fn advance(&mut self, grid: &ReachabilityGrid) {
        todo!()
    }

    /// Whether every key reached has been taken up.
    pub fn is_done(&self) -> bool {
        todo!()
    }

    /// Takes every step that is left.
    pub fn finish(&mut self, grid: &ReachabilityGrid) {
        todo!()
    }

    /// The set of query keys reached, as `ReachabilityGrid.flood()` answers it, to hand to
    /// `ReachabilityGrid.reaches()` with the same `blocked`. Only of a flood that is done.
    pub fn reached(&self) -> &Reached {
        todo!()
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
    nodes: OrderedSet<i64>,
    tiles: CellSet,
    /// The nodes a blocked tile lies in.
    touched: OrderedSet<i64>,
}
