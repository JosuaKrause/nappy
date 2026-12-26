//! The streets as a net: which junctions there are, the street between two of them, and how many ways lead from one street to others.
//!
//! Replaces `src/routes/street_network.gd`.

use crate::below::*;

/// Which side of a block a segment runs along.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum BlockSide {
    North,
    South,
    West,
    East,
}

/// The street lattice as a graph: junctions, and the segments of street between them. The tile grid answers "may I
/// stand here". This answers "can I get there, and is there more than one way" — the question a day's closures are
/// validated against. It is a couple of hundred junctions and segments rather than ten thousand tiles, so
/// validating a whole day costs less than a single tile-level flood fill.
#[derive(Clone, Debug)]
pub struct StreetNetwork {
    /// Every street in the lattice, built here once and never written after: the streets, the same streets by key,
    /// and the junction adjacency the traversals below walk.
    segments: Vec<Segment>,
    by_key: OrderedMap<StreetId, usize>,
    /// Junction adjacency, as node -> [[neighbor node, segment key], ...].
    adjacency: Vec<Vec<usize>>,
    lattice: StreetLattice,
}

impl StreetNetwork {
    /// Junctions per axis: one at each end of every block, so one more than there are blocks.
    pub fn junction_count() -> Cell {
        todo!()
    }

    pub fn in_bounds(junction: Cell) -> bool {
        todo!()
    }

    /// The network of `lattice`, whose arithmetic says where each street and junction lies.
    pub fn new(lattice: &StreetLattice) -> Self {
        todo!()
    }

    /// Every street in the city, in a fixed order. The lattice's own list: read it, never write it.
    pub fn segments(&self) -> &[Segment] {
        todo!()
    }

    /// The segment with this key, or null.
    pub fn by_key(&self, key: StreetId) -> Option<&Segment> {
        todo!()
    }

    /// The four streets that meet at a junction — three at an edge, two at a corner.
    pub fn at_junction(&self, junction: Cell) -> Vec<Segment> {
        todo!()
    }

    /// The street running along one side of a block; none at the edge of the city.
    pub fn beside_block(&self, block: Cell, side: BlockSide) -> Option<&Segment> {
        todo!()
    }

    /// Every street running along the outside of a rect of blocks, in a fixed order. One block has four and this is
    /// `beside_block` four times over.
    pub fn around_blocks(&self, blocks: CellRect) -> Vec<Segment> {
        todo!()
    }

    /// The street a tile is on, or none when the tile is inside a junction or inside a block. A junction belongs to
    /// no street on purpose: it is where the choice is made.
    pub fn segment_containing(&self, tile: Cell) -> Option<&Segment> {
        todo!()
    }

    /// The graph node a junction is, for the traversals below.
    pub fn node_of(junction: Cell) -> i64 {
        todo!()
    }

    pub fn node_total() -> i64 {
        todo!()
    }

    /// How many distinct routes lead from the doorstep street to a calm area today, counted up to `cap` — asking
    /// for more than the invariant needs is wasted work. Distinct means sharing no street. Two routes may cross at
    /// a junction; if they run down the same street they are one route with a detour in it.
    pub fn route_count(
        &self,
        from: &Segment,
        access: &[Segment],
        closed: &StreetSet,
        cap: i64,
    ) -> i64 {
        todo!()
    }
}

/// One street, from one junction to the next: the frontage of the blocks either side of it. A segment is the unit a
/// closure works in. Closing half a street would be a closure the player cannot see the shape of, and closing a
/// whole corridor would remove a route rather than narrow the choice.
///
/// It is small and is copied. The old one carried the lattice along; here what it asked of it is worked out as it is made.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Segment {
    /// The lower-numbered of the two junctions it joins.
    a: Cell,
    b: Cell,
    horizontal: bool,
    /// The street with the two junction boxes at its ends.
    run: CellRect,
    /// The tiles between its two junctions (`tile_rect()`), asked for tile by tile and worked out once.
    tiles: CellRect,
}

impl Segment {
    /// The lower-numbered of its two junctions: its left or its upper end.
    pub fn a(&self) -> Cell {
        self.a
    }

    /// The other junction.
    pub fn b(&self) -> Cell {
        self.b
    }

    /// Whether it runs across the screen.
    pub fn is_horizontal(&self) -> bool {
        self.horizontal
    }

    /// The street of `lattice` from junction `from` one block on, east where `runs_horizontal` and south where not.
    pub fn new(lattice: &StreetLattice, from: Cell, runs_horizontal: bool) -> Self {
        todo!()
    }

    /// Hashable identity, for the "closed today" set.
    pub fn key(&self) -> StreetId {
        todo!()
    }

    /// How a street of its direction is laid out across: its width, its sidewalks and its road.
    pub fn section<'a>(&self, lattice: &'a StreetLattice) -> &'a StreetSection {
        todo!()
    }

    /// The tiles between the two junctions: one block long, one corridor wide.
    pub fn tile_rect(&self) -> CellRect {
        todo!()
    }

    /// The street and the two junction boxes at its ends, and nothing past them.
    pub fn run_rect(&self) -> CellRect {
        todo!()
    }

    /// The one-tile strip where the street meets the junction at one of its ends. A closure is sealed here rather
    /// than in the middle of the street, so that it is visible from the junction — which is the last moment the
    /// player can still choose another way.
    pub fn mouth_rect(&self, at_a: bool) -> CellRect {
        todo!()
    }

    pub fn other_end(&self, junction: Cell) -> Cell {
        todo!()
    }
}
