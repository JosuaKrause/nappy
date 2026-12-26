//! The names of `base` and `rows` this crate is written with, in one place.

pub use std::rc::Rc;

pub use base::tuning;
pub use base::{
    BlockCause, BlockPurpose, BlockerRole, Cell, CellRect, DayResult, Disc, Ending, GroundRule,
    GroundShape, HerGround, Json, OrderedMap, OrderedSet, Random, Rect, RectBuckets, ShutLanes,
    StreetId, StreetKind, StreetLattice, StreetSection, TileGrid, TileType, Vec2, VehicleFootprint,
    VehicleThere,
};

pub use rows::{
    BodySpec, DaySpec, EventDef, Fixture, PlacementView as View,
    event_def::SpawnMode,
    fixture::Kind as FixtureKind,
    placement_ground::Kind as PlacementKind,
    resistance_steps::Step,
    sidewalk_filling::{Picture as SidewalkFillingPicture, Place as SidewalkFillingPlace},
    street_filling::Picture as StreetFillingPicture,
    street_loop::Loop as StreetLoopId,
    tutorial_lessons::{Lesson, Slot as LessonSlot},
};

pub use crate::*;

/// A set of tiles that keeps the order they were put in.
pub type CellSet = OrderedSet<Cell>;
/// A set of streets that keeps the order they were put in.
pub type StreetSet = OrderedSet<StreetId>;
