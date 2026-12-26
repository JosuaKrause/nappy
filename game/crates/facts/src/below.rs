//! The names of `base` and `rows` this crate is written with, in one place.

pub use std::rc::Rc;

pub use base::tuning;
pub use base::{
    BlockCause, BlockPurpose, BlockerRole, Cell, CellRect, CitySizes, DayResult, Disc, Ending,
    FrontPlaces, GroundRule, GroundShape, HerGround, Json, OrderedMap, OrderedSet, Random, Rect,
    RectBuckets, RunTrace, ShutLanes, StreetId, StreetKind, StreetLattice, StreetSection, TileGrid,
    TileType, Vec2, VehicleFootprint, VehicleThere,
};

pub use rows::{
    BodySpec, DaySpec, EventCatalogue, EventDef, EventDraft, Fixture, PlacementView as View,
    event_def::SpawnMode,
    fixture::Kind as FixtureKind,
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
