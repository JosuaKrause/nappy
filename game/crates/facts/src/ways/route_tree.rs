//! The day's routes as a finished value: which streets and cells she may take from her door to the calm areas.
//!
//! Replaces `src/routes/route_tree.gd` for what is read of a tree. How it grows is the part `routes`, which hands what it
//! found to `RouteTree::grown()`.

use crate::below::*;

/// The routes to one calm area.
#[derive(Clone, Debug, PartialEq)]
pub struct RouteBranch {
    /// The block that anchors the area.
    pub area: Cell,
    /// One or two routes, each as its cells from the area to the doorstep: the first is the random walk, the second,
    /// where the map allowed one, the shortest way that shares none of its ground.
    pub routes: Vec<Vec<Cell>>,
}

/// What the part `routes` found for a day, as `RouteTree::grown()` takes it and as a file holds it.
#[derive(Clone, Debug, PartialEq)]
pub struct GrownRoutes {
    /// In the order they were grown.
    pub branches: Vec<RouteBranch>,
    /// Each node on the tree, with the node before it on the way from home; -1 for one with none.
    pub parents: OrderedMap<i64, i64>,
    /// Which branches run through a node, by their place in `branches`.
    pub branches_of_node: OrderedMap<i64, Vec<i64>>,
    /// The nodes of the home street, where every branch ends.
    pub home_nodes: Vec<i64>,
    pub home_street: Option<StreetId>,
    /// The streets the tree touches, in the order of `StreetNetwork::segments()`.
    pub streets: Vec<StreetId>,
    /// The ways taken into the tree beside its own branches, in the order taken,
    /// each as its cells from its far end toward the doorstep.
    pub adopted: Vec<Vec<Cell>>,
    /// The tiles of the cells where a route to a park ends.
    pub end_tiles: CellSet,
}

/// The day's routes.
///
/// Everything asked of them while she walks, `cells_ahead()` and `is_ahead()` above all, is answered from the value
/// alone, so it is a value and no seam.
#[derive(Clone, Debug)]
pub struct RouteTree {
    grown: GrownRoutes,
    /// The nodes after each node, turned round from `parents` once.
    children: OrderedMap<i64, Vec<i64>>,
    grid: Rc<ReachabilityGrid>,
    /// Her doorstep.
    start: Vec2,
    corridor: Corridor,
}

impl RouteTree {
    /// The routes as the part `routes` found them, over the grid they grew on, with the corridor made for them.
    pub fn grown(
        grown: GrownRoutes,
        grid: Rc<ReachabilityGrid>,
        corridor: Corridor,
        map: &CityMap,
    ) -> Self {
        todo!()
    }

    /// What was found, for a file.
    pub fn found(&self) -> &GrownRoutes {
        &self.grown
    }

    /// The ground these routes run through.
    pub fn corridor(&self) -> &Corridor {
        &self.corridor
    }

    /// The branches, in the order they were grown. A branch's index is its colour, which is what the sharing is
    /// recorded in.
    pub fn branches(&self) -> &[RouteBranch] {
        todo!()
    }

    /// Every cell on the tree, in no particular order — what the dusk map draws.
    pub fn cells(&self) -> Vec<Cell> {
        todo!()
    }

    /// Whether the tree touches the street `key` names — the streets `ClosurePlanner` may not close and
    /// `CityGenerator` may not take for a hard blocker. The tree crosses no open park (R2) and no through-alley,
    /// and the end cell of a route to a courtyard straddles its archway, which is ground with no street to protect.
    /// The witness (`for_the_run()`) may take an alley, and touches no street for that stretch.
    pub fn is_on_the_tree(&self, key: StreetId) -> bool {
        todo!()
    }

    /// Every street the tree runs along, in `StreetNetwork.segments()`' order — `RouteSource`'s question, answered
    /// from `is_on_the_tree()`.
    pub fn streets_on_the_walk(&self) -> &[StreetId] {
        todo!()
    }

    /// A tree answers for a whole street: a branch that is on it at all walks it end to end, so where along it the
    /// question is asked does not change the answer.
    pub fn walks_the_street(&self, segment: &Segment) -> bool {
        todo!()
    }

    /// An alley that opens onto the tree at either end is the way round a wall, so the walk reaches it though no
    /// branch goes down it; one that touches the tree at neither end would only join two streets off it. The two
    /// streets are the ones its two mouths open onto, across its block.
    pub fn reaches_the_alley(&self, map: &CityMap, rect: CellRect) -> bool {
        todo!()
    }

    /// The tiles of the cells the tree carries without running through them: where a route to a park ends, beside
    /// the park's own street (`_through`).
    pub fn end_tiles(&self) -> &CellSet {
        todo!()
    }

    /// Whether a branch runs along `tile`'s own cell: the cell's node is one the tree carries, which is
    /// `Corridor.carries_a_route()`'s depth zero read without building a corridor.
    pub fn carries_a_route(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The street grain, where a tile has a street: every tile of a street the tree runs along, and a tile on no
    /// street (a junction's box, a courtyard's archway) by its own cell — `Corridor.depth()` at zero, the two
    /// halves it answers at — but for the stretch past a courtyard's archway that no route walks, which is left
    /// plain (`ArchwayTintEnd`, a trial).
    /// Old name: `marks_the_kerb_at`.
    pub fn marks_the_curb_at(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The home street, which the tree is grown from and nothing seals: the home is a notch with one exit, so
    /// sealing it seals her in.
    pub fn street_it_starts_in(&self) -> Option<StreetId> {
        todo!()
    }

    /// Her doorstep.
    pub fn start(&self) -> Vec2 {
        todo!()
    }

    /// Every junction a route passes through, and the junction at each end of every street the tree runs along:
    /// every box a walk along a route might cross, and no promise that it does. A junction is the only place a line
    /// may change from one sidewalk to the other, so a junction whose box is covered is a route cut in a way no
    /// amount of ground on either side can answer:
    pub fn junctions(&self) -> Vec<Cell> {
        todo!()
    }

    /// The streets just outside the corridor: not on the tree, and meeting one that is at a junction. Kept
    /// junction-based rather than moved to grid depth, on purpose, and this is the one place the milestone's own
    /// "everything moves to cells" does not reach.
    pub fn rim(&self) -> Vec<StreetId> {
        todo!()
    }

    /// How far off the corridor every reachable node is, counted in grid steps. Zero is on the tree; `Corridor` is
    /// what turns this into the byte-a-tile answer placement actually asks.
    pub fn node_depths(&self) -> OrderedMap<i64, i64> {
        todo!()
    }

    /// How far off the corridor every reachable street is, counted in turnings — the junction-graph question
    /// `node_depths()` answered before M69, kept for street ground specifically rather than replaced by the grid
    /// everywhere. A street tile still answers at the grain of its whole street, not its own cell.
    pub fn segment_depths(&self) -> OrderedMap<StreetId, i64> {
        todo!()
    }

    /// The streets that sit between two adjacent strands of the corridor: one street of the tree crossing each end,
    /// and nothing of the tree on the street itself. What it is for: two strands of corridor running parallel with
    /// one free street between them are one wide route rather than two, so something goes in that street. Directly
    /// adjacent means one street, and that is the whole definition.
    pub fn gaps(&self) -> Vec<StreetId> {
        todo!()
    }

    /// Which branches carry `tile`, sorted. Empty for a tile off the tree, which is what makes it meaningful to the
    /// telemetry — *she left one path and entered another* is only sayable because a count could not tell it apart
    /// from *she left the corridor*.
    pub fn branches_on(&self, tile: Cell) -> Vec<i64> {
        todo!()
    }

    /// Every cell of the tree ahead of `at` along the branch through it, as `cell -> how far she walks down the
    /// route to reach it`, out to `limit` pixels: every route through the cell holding `at`, walked the way that
    /// agrees with `heading`. Empty where `at` is off the tree.
    pub fn cells_ahead(&self, at: Vec2, heading: Vec2, limit: f64) -> CellSet {
        todo!()
    }

    /// Whether `position` is ahead of `at` along the branch through `at`, by any distance. True where the answer
    /// cannot be had (`at` is off the tree), so a place is left alone for a corner cut. Ahead by any distance, not
    /// inside a band. She is walking toward it, so the distance shrinks with every step; asking a band again would
    /// move a place she is about to reach. True when the answer cannot be had.
    pub fn is_ahead(&self, at: Vec2, heading: Vec2, position: Vec2) -> bool {
        todo!()
    }

    /// The world centre of a cell `cells_ahead()` names.
    /// Old name: `cell_centre`.
    pub fn cell_center(&self, cell: Cell) -> Vec2 {
        todo!()
    }
}

/// One calm area's way home: the branch that reaches it, as one or two routes. A route is an ordered `Array` of
/// cell coordinates running from the area to the doorstep, which is the direction it was grown in and the direction
/// the shared stretch is at the end of.
#[derive(Clone, Debug, PartialEq)]
pub struct Branch {
    /// The block that anchors the calm area, matching `CityMap.calm_blocks_now()`.
    area: Cell,
    /// One or two routes.
    routes: Vec<Vec<Json>>,
}

/// What a probe to one calm area may not step on (`_is_barred()`), as grid nodes: the area's own ground, the cells
/// of its streets (both sidewalks and the carriageway) and of its edge, and each of its junctions' boxes (node ->
/// the box's index), with the keys of its streets.
#[derive(Clone, Debug, PartialEq)]
pub struct AreaBars {
    ground: CellSet,
    streets: CellSet,
    boxes: CellSet,
    street_keys: CellSet,
    /// Node id -> 1 for the nodes a probe to the area can still get home from without breaking the bars, worked out
    /// the first time a probe is grown (`_reach_home()`): where a probe may start and step.
    reach: Vec<u8>,
    /// Node id -> `_open_ways()` of the node for a step that is not the probe's first, made the first time it is
    /// asked and dropped with `reach`, which it is made of.
    steps_from: CellSet,
    reach_is_known: bool,
    /// True for the witness (`for_the_run()`): nothing is barred.
    is_open: bool,
}
