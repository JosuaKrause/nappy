//! What a recipe's reading asks of the walk scripts, which the part `rigs` reads and presses.

/// The words of a timed walk (`--walk`, `playback.walk`).
pub trait WalkWords {
    /// Whether `script` is a walk that can be pressed.
    fn reads(&self, script: &str) -> bool;
}
