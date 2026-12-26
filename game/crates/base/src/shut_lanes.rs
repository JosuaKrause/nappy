//! Replaces `src/city/shut_lanes.gd`.

use crate::{Cell, GroundShape, StreetLattice, Vec2};

/// **The lanes of the road something standing in a street shuts to the cars**, each as the tile that names it
/// (`StreetLane::tile()`) in the row along the street it is shut at, so that a car asks only its own lane's
/// tile (`CarStrategy::cannot_go_on()`) however wide the road is.
///
/// **A body shuts a lane where it covers the lane's line, or where its own middle stands in the lane's band**,
/// asked of the middle of each row of tiles along the street. A car drives down its lane's line, so a lane
/// whose line is clear is one it drives past the body on, though the body reaches some way into it; and a body
/// is on the ground underneath it, so a small one that covers no line still shuts the lane it stands in.
///
/// The two directions of street are kept apart: a tile of a junction box is in a lane of each, and a body can
/// cover the one's line there and not the other's.
///
/// **And the lanes of a sidewalk it shuts to the crowd's walkers** (`walkers()`): beside a body on a sidewalk,
/// each lane whose line lies in a strip it leaves free that is narrower than she is, so that the crowd does not
/// walk where she cannot (`BodyStance::lanes_beside_it_she_cannot_pass()`). A lane whose line it covers is
/// under it already (`GroundShape::tiles_under()`).
#[derive(Clone, Debug)]
pub struct ShutLanes {
    lattice: StreetLattice,
    up: Vec<Cell>,
    across: Vec<Cell>,
    walkers: Vec<Cell>,
}

impl ShutLanes {
    /// Nothing shut yet, on `lattice`'s streets, or on none where a map has no lattice.
    pub fn new(lattice: &StreetLattice) -> Self {
        todo!()
    }

    /// The lanes a body given only as the `tiles` it stands on shuts: the ones those tiles name.
    pub fn under(lattice: &StreetLattice, tiles: &[Cell]) -> Self {
        todo!()
    }

    /// Shuts what the body `shape` shuts where it stands at `at`, lying along `axis`.
    pub fn shut_by(&mut self, shape: &GroundShape, at: Vec2, axis: Vec2) {
        todo!()
    }

    /// The shut tiles of the lanes of the streets running up the screen.
    pub fn up(&self) -> &[Cell] {
        todo!()
    }

    /// The shut tiles of the lanes of the streets running across the screen.
    pub fn across(&self) -> &[Cell] {
        todo!()
    }

    /// Shuts the sidewalk lanes `tiles` name to the crowd's walkers, each once.
    pub fn shut_to_walkers(&mut self, tiles: &[Cell]) {
        todo!()
    }

    /// The tiles of the sidewalk lanes shut to the crowd's walkers beside the body, which stop them as its own
    /// ground does.
    pub fn walkers(&self) -> &[Cell] {
        todo!()
    }
}
