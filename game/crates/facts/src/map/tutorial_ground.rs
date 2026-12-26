//! The streets and blocks the two lesson walks of a city run over, known before the city is laid.
//!
//! Replaces `src/city/tutorial_ground.gd`.

use crate::below::*;

/// Where the tutorial's two walks stand in the city, worked out before a tile is laid: the junctions each walk
/// passes, the park each ends at the corner of, the street along each park and its far junction, the blocks kept
/// plain residential round them, and the streets marked so no lasting hard barrier is built on them.
#[derive(Clone, Debug, PartialEq)]
pub struct TutorialGround {
    first: LessonWalk,
    second: LessonWalk,
    /// Every marked street's key: the lesson streets, the park streets and the side streets meeting a walk at a
    /// junction past the first or a park street at its far junction.
    marked: StreetSet,
    marked_in_order: Vec<StreetId>,
    /// The blocks kept plain residential, in a fixed order, and the same blocks plus both parks as a set.
    plain: Vec<Cell>,
    claimed: CellSet,
    paving: Vec<CellRect>,
}

impl TutorialGround {
    /// The tutorial's ground for a city whose main road runs along corridor `main_road`, whose home is the block
    /// `home` and whose seed is `city_seed`. The first run leaves along the doorstep's corridor to the side the
    /// main road is not on, and the seed's own hash picks the bend's turn. `lattice` says where those streets lie.
    pub fn for_city(main_road: i64, city_seed: i64, home: Cell, lattice: &StreetLattice) -> Self {
        todo!()
    }

    pub fn new(east: bool, south: bool, home: Cell, lattice: &StreetLattice) -> Self {
        todo!()
    }

    /// Both walks, the first first: day 1's, and day 2's, which is the first walk's streets and the leg to the
    /// second park.
    pub fn walks(&self) -> Vec<LessonWalk> {
        todo!()
    }

    /// The blocks of both parks, the first walk's first.
    pub fn park_blocks(&self) -> Vec<Cell> {
        todo!()
    }

    /// The blocks kept plain residential: both sides of every marked street but the parks, in a fixed order.
    /// Neither park is among them.
    pub fn plain_blocks(&self) -> Vec<Cell> {
        todo!()
    }

    /// Whether `block` is a park's or one of the plain blocks: ground nothing else is laid on.
    pub fn claims(&self, block: Cell) -> bool {
        todo!()
    }

    /// Whether the street with this `key` is marked: a lesson street, a park street, or a side street meeting a
    /// walk at a junction past the first or a park street at its far junction. No lasting hard barrier stands on
    /// one.
    pub fn marks(&self, key: StreetId) -> bool {
        todo!()
    }

    /// Every marked street's key, in a fixed order.
    pub fn marked_streets(&self) -> Vec<StreetId> {
        todo!()
    }

    /// The tile rects of the marked streets and of every junction box either walk passes, both park streets' far
    /// boxes included: the ground an inland precinct's paving may not touch.
    pub fn paving_kept_off(&self) -> Vec<CellRect> {
        todo!()
    }
}

/// One walk of the tutorial: the junctions it passes, its lesson streets, the park it ends at the corner of, the
/// street along that park and its far junction, and the walk whose streets it starts with. A value the ground
/// builds and nothing else constructs, so the two walks answer the same questions and one reader builds either
/// day's route from them (`TutorialRoute.on()`).
#[derive(Clone, Debug, PartialEq)]
pub struct LessonWalk {
    junctions: Vec<Cell>,
    lesson_keys: Vec<StreetId>,
    park_block: Cell,
    park_street_key: StreetId,
    park_street_far: Cell,
    before: Option<Box<LessonWalk>>,
}

impl LessonWalk {
    pub fn new(
        junctions: &[Cell],
        park_block: Cell,
        park_street_far: Cell,
        before: Option<&LessonWalk>,
    ) -> Self {
        todo!()
    }

    /// The junctions the walk passes, in the order she walks them, from the one it leaves the doorstep's street at
    /// to the far end of the last lesson street, its park's near corner: one more than there are lesson streets.
    pub fn junctions(&self) -> Vec<Cell> {
        todo!()
    }

    /// The keys (`StreetNetwork.Segment.key()`) of the lesson streets, in the order she walks them, the first
    /// leaving the doorstep's street at `junctions()[0]`.
    pub fn lesson_street_keys(&self) -> Vec<StreetId> {
        todo!()
    }

    /// The block the walk's park is.
    pub fn park_block(&self) -> Cell {
        todo!()
    }

    /// The key of the street that goes on from the walk's last junction along its park: no lesson street and no
    /// part of the route, but marked and kept plain like the rest of the ground.
    pub fn park_street_key(&self) -> StreetId {
        todo!()
    }

    /// The park street's far junction: the park's far corner on its side, where the three streets that are neither
    /// the park street nor the one the walk came by are marked.
    pub fn park_street_far_junction(&self) -> Cell {
        todo!()
    }

    /// The walk whose streets this one starts with, or none for the first.
    pub fn walked_before(&self) -> Option<&LessonWalk> {
        todo!()
    }
}
