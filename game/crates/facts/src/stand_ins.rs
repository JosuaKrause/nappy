//! Names of `rows` that are not written yet, so that this crate compiles; each goes when `rows` has it.
use crate::below::*;
macro_rules! named { ($($name:ident),*) => { $( #[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)] pub enum $name { Unwritten } )* } }
named!(
    FixtureKind,
    SpawnMode,
    StreetFillingPicture,
    SidewalkFillingPlace,
    SidewalkFillingPicture,
    StreetLoopId,
    Lesson,
    PlacementKind,
    View
);
macro_rules! row { ($($name:ident),*) => { $( #[derive(Clone, Debug, PartialEq)] pub struct $name; )* } }
row!(
    EventDef,
    Fixture,
    DaySpec,
    BodySpec,
    SidewalkStance,
    LessonSlot,
    BodyPiece
);
