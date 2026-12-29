//! What a watcher is asked against, one step.
//!
//! Replaces `src/player/hints/hint_frame.gd`.

use base::Vec2;

/// **Where she is, which way she faces, how long the step was, whether she walks herself** (steers, which a shove
/// from a passer-by does not), whether the game has her by the hand, and whether the baby sleeps. Made once a step,
/// so every watcher reads the same moment.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct HintFrame {
    /// Which step this is, so that what is looked at once a step is looked at once.
    pub tick: u64,
    pub position: Vec2,
    pub heading: Vec2,
    pub delta: f64,
    pub walking: bool,
    pub led: bool,
    pub asleep: bool,
}
