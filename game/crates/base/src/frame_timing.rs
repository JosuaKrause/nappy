//! Replaces `src/frame_timing.gd`: where a system charges its time to the frame record.

/// What a system that is timed is handed, so that it need not know whether anybody counts: with [`NoFrameTiming`]
/// nothing is recorded.
///
/// Every frame's time is split into the [`Bucket`]s, **each microsecond in exactly one of them**: a timed entry point
/// calls `enter()` on the way in and hands what it answered to `leave()` on the way out, and the clock that ran before
/// is paused while it runs and goes on after, so a timed system called from inside another is charged to itself and not
/// to both. **The one that reads a clock is the shell's**, since nothing else in the game may.
pub trait FrameTiming {
    /// Whether anything is recorded: asked before a figure is worked out for the record alone.
    fn is_on(&self) -> bool;
    /// Charges what follows to `bucket` and answers the bucket that was charged before.
    fn enter(&mut self, bucket: Bucket) -> Bucket;
    /// Goes back to charging `previous`, what the matching `enter()` answered.
    fn leave(&mut self, previous: Bucket);
    /// Counts one thing of `kind` drawn.
    fn drew(&mut self, kind: DrawKind);
}

/// Records nothing: for a rig, a test and a page nobody measures.
#[derive(Clone, Copy, Debug, Default)]
pub struct NoFrameTiming;

impl FrameTiming for NoFrameTiming {
    fn is_on(&self) -> bool {
        false
    }

    fn enter(&mut self, _bucket: Bucket) -> Bucket {
        Bucket::ProcessRest
    }

    fn leave(&mut self, _previous: Bucket) {}

    fn drew(&mut self, _kind: DrawKind) {}
}

/// What a frame's time is charged to, in the order the record writes them.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Bucket {
    /// What a step did that nothing else here claims: her own walk, the hints, the posters, the day.
    PhysicsRest,
    /// What a picture took outside the step that nothing else here claims: the HUD, the clock, the readout itself.
    ProcessRest,
    /// The scenery: fetching sheets and laying out what of the city is near.
    Scenery,
    /// The crowd's step.
    Crowd,
    /// The baby's sweep over everything that stirs it near her, and the meter's arithmetic.
    Influence,
    /// The events' step.
    Events,
    /// The danger cues: which source charges her, the carets, and the badges at the screen's edge.
    Cues,
    /// Making the list of what is drawn.
    Draw,
    /// Drawing the list.
    Render,
    /// From the end of one picture to the start of the next. Not a cost.
    Wait,
    /// The engine's work after a step in the old game. Nothing charges it here; it keeps its place in the record.
    PhysicsTail,
    /// The route rig's own work. Zero in play.
    Rig,
    /// The resistance's dawn and its step.
    Resistance,
    /// The day's units drawn as she comes near them, and the draws worked out ahead of their turn (`UnitDraw`).
    UnitDraw,
}

impl Bucket {
    /// The name the record and the tools that read it write: `physics_rest`.
    pub fn name(self) -> &'static str {
        match self {
            Self::PhysicsRest => "physics_rest",
            Self::ProcessRest => "process_rest",
            Self::Scenery => "scenery",
            Self::Crowd => "crowd",
            Self::Influence => "influence",
            Self::Events => "events",
            Self::Cues => "cues",
            Self::Draw => "draw",
            Self::Render => "render",
            Self::Wait => "wait",
            Self::PhysicsTail => "physics_tail",
            Self::Rig => "rig",
            Self::Resistance => "resistance",
            Self::UnitDraw => "unit_draw",
        }
    }
}

/// What a thing that is drawn counts as in the record.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum DrawKind {
    Crowd,
    Events,
    Halos,
    Scenery,
    Badges,
    Player,
    Other,
}
