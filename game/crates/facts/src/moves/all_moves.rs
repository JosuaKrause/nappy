//! The lists the crowd and the driving events meet in, as one value the day holds beside the map.
//!
//! Replaces the fields of `src/world/world_map.gd` that hold them (`listed_moves()`, `course_keepers()`, `road_share()`).

use crate::below::*;

/// Who stands where and means to step where, who keeps their course, and the road shared between the crowd's cars and
/// the event that drives. The crowd and the live events are both handed it, one after the other.
#[derive(Clone, Debug, Default)]
pub struct Moves {
    /// The list itself.
    pub proposed: ProposedMoves,
    /// Who keeps their course, gathered once a step from the list.
    pub keepers: SeparationPass,
    /// The road the driving event asks for.
    pub road: RoadShare,
}
