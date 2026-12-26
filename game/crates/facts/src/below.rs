//! The names of `base` and `rows` this crate is written with, in one place.

pub use std::rc::Rc;

pub use base::tuning;
pub use base::{
    BlockCause, BlockPurpose, BlockerRole, Cell, CellRect, DayResult, Disc, Ending, GroundRule,
    GroundShape, HerGround, Json, OrderedMap, OrderedSet, Random, Rect, RectBuckets, ShutLanes,
    StreetId, StreetKind, StreetLattice, StreetSection, TileGrid, TileType, Vec2, VehicleFootprint,
    VehicleThere,
};

pub use crate::*;

/// A set of tiles that keeps the order they were put in.
pub type CellSet = OrderedSet<Cell>;
/// A set of streets that keeps the order they were put in.
pub type StreetSet = OrderedSet<StreetId>;
