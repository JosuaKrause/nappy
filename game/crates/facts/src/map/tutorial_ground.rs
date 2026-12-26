//! The streets and blocks the two lesson walks of a city run over, known before the city is laid.
//!
//! Replaces `src/city/tutorial_ground.gd`.

use crate::below::*;

use base::hash::hash_text;

/// The streets the first walk leaves the doorstep's street by across, and the run it takes after its bend.
const FIRST_RUN_STREETS: i32 = 1;
const SECOND_RUN_STREETS: i32 = 3;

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
        let east = main_road < i64::from(home.x) + 1;
        let south = hash_text(&format!("tutorial:{city_seed}")).rem_euclid(2) == 0;
        Self::new(east, south, home, lattice)
    }

    pub fn new(east: bool, south: bool, home: Cell, lattice: &StreetLattice) -> Self {
        let across = Cell::new(if east { 1 } else { -1 }, 0);
        let turn = Cell::new(0, if south { 1 } else { -1 });
        let mut junctions = vec![Cell::new(
            if east { home.x + 1 } else { home.x },
            home.y + 1,
        )];
        for _ in 0..FIRST_RUN_STREETS {
            junctions.push(junctions[junctions.len() - 1] + across);
        }
        for _ in 0..SECOND_RUN_STREETS {
            junctions.push(junctions[junctions.len() - 1] + turn);
        }
        let park_junction = junctions[junctions.len() - 1];
        // The first park is the park street's block on its home side: inside the elbow.
        let first_street = key_between(park_junction, park_junction + turn);
        let first_park = Cell::new(
            if east {
                first_street.junction.x - 1
            } else {
                first_street.junction.x
            },
            first_street.junction.y,
        );
        let first = LessonWalk::new(&junctions, first_park, park_junction + turn, None);
        // The second walk goes one street on across, and its park street one more: the second park is that
        // street's block on the side the long run went, in the first park's row.
        let leg_end = park_junction + across;
        let mut walked = junctions;
        walked.push(leg_end);
        let second_street = key_between(leg_end, leg_end + across);
        let second_park = Cell::new(
            second_street.junction.x,
            if south {
                second_street.junction.y
            } else {
                second_street.junction.y - 1
            },
        );
        let second = LessonWalk::new(&walked, second_park, leg_end + across, Some(&first));
        let mut ground = Self {
            first,
            second,
            marked: StreetSet::new(),
            marked_in_order: Vec::new(),
            plain: Vec::new(),
            claimed: CellSet::new(),
            paving: Vec::new(),
        };
        ground.mark_the_streets(lattice);
        ground.claim_the_blocks();
        ground.work_out_the_paving(lattice);
        ground
    }

    /// Both walks, the first first: day 1's, and day 2's, which is the first walk's streets and the leg to the
    /// second park.
    pub fn walks(&self) -> Vec<LessonWalk> {
        vec![self.first.clone(), self.second.clone()]
    }

    /// The blocks of both parks, the first walk's first.
    pub fn park_blocks(&self) -> Vec<Cell> {
        vec![self.first.park_block, self.second.park_block]
    }

    /// The blocks kept plain residential: both sides of every marked street but the parks, in a fixed order.
    /// Neither park is among them.
    pub fn plain_blocks(&self) -> Vec<Cell> {
        self.plain.clone()
    }

    /// Whether `block` is a park's or one of the plain blocks: ground nothing else is laid on.
    pub fn claims(&self, block: Cell) -> bool {
        self.claimed.has(&block)
    }

    /// Whether the street with this `key` is marked: a lesson street, a park street, or a side street meeting a
    /// walk at a junction past the first or a park street at its far junction. No lasting hard barrier stands on
    /// one.
    pub fn marks(&self, key: StreetId) -> bool {
        self.marked.has(&key)
    }

    /// Every marked street's key, in a fixed order.
    pub fn marked_streets(&self) -> Vec<StreetId> {
        self.marked_in_order.clone()
    }

    /// The tile rects of the marked streets and of every junction box either walk passes, both park streets' far
    /// boxes included: the ground an inland precinct's paving may not touch.
    pub fn paving_kept_off(&self) -> Vec<CellRect> {
        self.paving.clone()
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
        let lesson_keys = junctions
            .windows(2)
            .map(|pair| key_between(pair[0], pair[1]))
            .collect();
        Self {
            junctions: junctions.to_vec(),
            lesson_keys,
            park_block,
            park_street_key: key_between(junctions[junctions.len() - 1], park_street_far),
            park_street_far,
            before: before.cloned().map(Box::new),
        }
    }

    /// The junctions the walk passes, in the order she walks them, from the one it leaves the doorstep's street at
    /// to the far end of the last lesson street, its park's near corner: one more than there are lesson streets.
    pub fn junctions(&self) -> Vec<Cell> {
        self.junctions.clone()
    }

    /// The keys (`StreetNetwork.Segment.key()`) of the lesson streets, in the order she walks them, the first
    /// leaving the doorstep's street at `junctions()[0]`.
    pub fn lesson_street_keys(&self) -> Vec<StreetId> {
        self.lesson_keys.clone()
    }

    /// The block the walk's park is.
    pub fn park_block(&self) -> Cell {
        self.park_block
    }

    /// The key of the street that goes on from the walk's last junction along its park: no lesson street and no
    /// part of the route, but marked and kept plain like the rest of the ground.
    pub fn park_street_key(&self) -> StreetId {
        self.park_street_key
    }

    /// The park street's far junction: the park's far corner on its side, where the three streets that are neither
    /// the park street nor the one the walk came by are marked.
    pub fn park_street_far_junction(&self) -> Cell {
        self.park_street_far
    }

    /// The walk whose streets this one starts with, or none for the first.
    pub fn walked_before(&self) -> Option<&LessonWalk> {
        self.before.as_deref()
    }
}

/// The key of the street between two neighboring crossings: the one of least coordinate, and the way it runs.
fn key_between(one: Cell, other: Cell) -> StreetId {
    if one.y == other.y {
        StreetId {
            junction: Cell::new(one.x.min(other.x), one.y),
            runs_up: false,
        }
    } else {
        StreetId {
            junction: Cell::new(one.x, one.y.min(other.y)),
            runs_up: true,
        }
    }
}

impl TutorialGround {
    fn mark_the_streets(&mut self, lattice: &StreetLattice) {
        // Which streets meet at a junction follows from `tuning::CITY_BLOCKS` alone, so a network built here
        // answers it without a map.
        let network = StreetNetwork::new(lattice);
        for walk in [self.first.clone(), self.second.clone()] {
            for key in walk.lesson_keys {
                self.mark(key);
            }
            self.mark(walk.park_street_key);
        }
        for junction in self.boxes(1) {
            for segment in network.at_junction(junction) {
                self.mark(segment.key());
            }
        }
    }

    fn mark(&mut self, key: StreetId) {
        if self.marked.insert(key) {
            self.marked_in_order.push(key);
        }
    }

    fn claim_the_blocks(&mut self) {
        let blocks = CellRect::at(Cell::ZERO, tuning::CITY_BLOCKS);
        let parks = self.park_blocks();
        for key in &self.marked_in_order {
            let other = if key.runs_up {
                Cell::new(key.junction.x - 1, key.junction.y)
            } else {
                Cell::new(key.junction.x, key.junction.y - 1)
            };
            for block in [key.junction, other] {
                if blocks.has_cell(block) && !parks.contains(&block) && !self.claimed.has(&block) {
                    self.claimed.insert(block);
                    self.plain.push(block);
                }
            }
        }
        for park in parks {
            self.claimed.insert(park);
        }
    }

    fn work_out_the_paving(&mut self, lattice: &StreetLattice) {
        for key in &self.marked_in_order {
            self.paving
                .push(lattice.street_rect(key.junction, !key.runs_up));
        }
        for junction in self.boxes(0) {
            self.paving.push(lattice.box_rect(junction));
        }
    }

    /// The junction boxes of both walks from the `from`th junction on, the park streets' far ones with them, each
    /// once.
    fn boxes(&self, from: usize) -> Vec<Cell> {
        let mut found = Vec::new();
        for walk in [&self.first, &self.second] {
            let boxes = walk.junctions[from..]
                .iter()
                .copied()
                .chain([walk.park_street_far]);
            for junction in boxes {
                if !found.contains(&junction) {
                    found.push(junction);
                }
            }
        }
        found
    }
}

#[cfg(test)]
mod tests;
