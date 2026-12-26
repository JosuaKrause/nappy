//! The edge of a calm area: where it is entered, and the streets and junctions it opens onto.
//!
//! Replaces `src/routes/calm_edge.gd`.

use crate::below::*;

/// The edge of one calm area: the ground outside it that touches it, its ways in and where a route to it ends.
#[derive(Clone, Debug)]
pub struct CalmEdge {
    rect: CellRect,
    frontage: Vec<Cell>,
    cells: Vec<Cell>,
    cell_set: CellSet,
    street_keys: Vec<StreetId>,
    junction_list: Vec<Cell>,
    /// The junctions round the area that a street of the city reaches: those a route can come to.
    come_to: OrderedMap<Cell, Vec<Cell>>,
    ways_in: Vec<CalmEntrance>,
    /// Side -> the cells in front of a way in on that side, in the edge's order.
    in_front: OrderedMap<Cell, Cell>,
    lattice: StreetLattice,
    route_cells: RouteCells,
}

impl CalmEdge {
    /// The edge of the calm area whose rect is `rect` on `map`.
    pub fn of(map: &CityMap, rect: CellRect) -> Self {
        todo!()
    }

    /// The cells of the edge, as cell coordinates, in reading order.
    pub fn cells(&self) -> &[Cell] {
        todo!()
    }

    /// The tiles of the edge that touch the area, those next to its ground, in the reading order of the area's
    /// tiles they are next to: where a search that walks tiles leaves the area.
    pub fn frontage(&self) -> &[Cell] {
        todo!()
    }

    /// The keys of the streets that hold a cell of the edge: for a one-block park the four streets round it, for a
    /// courtyard none, since its archway touches it from inside the block.
    pub fn streets(&self) -> &[StreetId] {
        todo!()
    }

    /// The park's junctions: the junctions at the ends of its streets, and any junction whose box holds a cell of
    /// the edge. A route to the area ends at the first of them it reaches.
    pub fn junctions(&self) -> &[Cell] {
        todo!()
    }

    /// Whether the cell holding `tile` is a cell of the edge.
    pub fn touches(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The ways in, in the reading order of their first tiles: one for an open park, its whole edge.
    pub fn ways_in(&self) -> &[CalmEntrance] {
        todo!()
    }

    /// Where a route to the area that comes to `junction` ends: the cells she steps in from, as cell coordinates in
    /// the edge's order. On each side of the area the junction is on, they are the cells in front of a way in that
    /// lie in or beside the junction's box, so an open park is entered right at the corner; and where a side has
    /// none there, the nearest one along it.
    pub fn end_cells_at(&self, junction: Cell) -> Vec<Cell> {
        todo!()
    }

    /// The tile of the area beside `cell`, a cell a route to it ends on, or `(-1, -1)` for a cell that is not
    /// beside it. It is in another cell than `cell`: a court's archway shares one with the court.
    pub fn tile_inside_from(&self, cell: Cell) -> Cell {
        todo!()
    }
}

/// One straight stretch of a way in along one side of the area: the area's own tiles she steps onto, as a strip one
/// tile deep. Where the way in goes on round a corner of the area, the stretch says at which of its ends.
#[derive(Clone, Debug, PartialEq)]
pub struct Opening {
    outward: Cell,
    strip: CellRect,
    start_turns: bool,
    end_turns: bool,
}

impl Opening {
    pub fn new(out: Cell, tiles: CellRect) -> Self {
        todo!()
    }

    /// The step out of the area from it.
    pub fn outward(&self) -> Cell {
        todo!()
    }

    /// The area's own tiles along it, a strip one tile deep.
    pub fn strip(&self) -> CellRect {
        todo!()
    }

    /// Whether the way in goes on round the corner at its west or north end.
    pub fn start_turns_a_corner(&self) -> bool {
        todo!()
    }

    /// Whether the way in goes on round the corner at its east or south end.
    pub fn end_turns_a_corner(&self) -> bool {
        todo!()
    }
}

/// One way in: the stretches of the area's sides that are one opening, joined round the corners.
#[derive(Clone, Debug, PartialEq)]
pub struct CalmEntrance {
    openings: Vec<Opening>,
}

impl CalmEntrance {
    pub fn new(openings: &[Opening]) -> Self {
        todo!()
    }

    /// Its stretches on the side `out` faces, from west to east or north to south.
    pub fn openings_on(&self, out: Cell) -> Vec<Opening> {
        todo!()
    }
}

/// Somewhere today can be won: its own ground and the streets it is entered from. The old game's
/// `ClosurePlanner.CalmArea`.
#[derive(Clone, Debug, PartialEq)]
pub struct CalmArea {
    /// The block that anchors it.
    pub block: Cell,
    /// Its tiles: what "reachable" is asked about.
    pub rect: CellRect,
    /// The streets that open onto it.
    pub access: Vec<Segment>,
}
