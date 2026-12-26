//! What the run tells whoever listens, and the plain records its parts hold.
//!
//! Replaces the signals of `src/autoload/event_bus.gd` the run sends, and the dictionaries of `attempt_spend_state.gd` and
//! `poster_state.gd`.

use crate::below::*;

/// One thing that happened to the run. A call that changes the run is handed a list and puts these in it in order; the
/// root hands them on to the screens, the run log and the counts.
#[derive(Clone, Debug, PartialEq)]
pub enum RunNews {
    /// She has this many nerves now.
    NervesChanged(i64),
    /// The resistance has come this far.
    ResistanceProgressChanged(i64),
    /// A loss went back to the checkpoint: the day she wakes on, and the day she lost on.
    WentBackToACheckpoint {
        to_day: i64,
        lost_on: i64,
    },
    ResistanceStepCompleted(i64),
    ResistanceStepFailed(i64),
    RunEnded(Ending),
}

/// Something the run left in the city: a burnt-out shell, a barricade.
#[derive(Clone, Debug, PartialEq)]
pub struct Scar {
    /// The row it stands as.
    pub id: String,
    pub position: Vec2,
    pub since_day: i64,
}

/// The poster on one front tile. A torn sheet shows the one under it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct PosterCell {
    /// Which poster.
    pub kind: i64,
    /// How it is torn; `PosterState::INTACT` where it is not.
    pub tear: i64,
    /// The poster under it, and how that one is torn; `PosterState::NONE` where there is none.
    pub under: i64,
    pub under_tear: i64,
    /// Which side of the front it hangs on.
    pub side: i64,
}

/// The posters as they hung at dawn, for a day that is begun again.
#[derive(Clone, Debug, PartialEq)]
pub struct PosterDawn {
    pub cells: OrderedMap<Cell, PosterCell>,
    pub pasted_through: i64,
    pub tears: i64,
}

/// What ended a day, for the camera to show. The old game keeps the node itself.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum CauseBody {
    /// The event of a plan.
    Event(PlanId),
    /// A car of the crowd, by its number there.
    Car(u32),
}
