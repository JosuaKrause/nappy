//! The text of a save: the run's own data and the facts about the file and the run's mode, as the old game writes and
//! reads them.
//!
//! Replaces the format half of `src/autoload/game_save.gd`.

use base::Json;
use facts::RunState;

/// Bumped only when the shape of the run's data changes, or when the city a seed generates changes. A build keeps reading
/// an older build's save as long as the number is the same.
pub const FORMAT_VERSION: i64 = 7;

/// A run that was read back from a save.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Resumed {
    /// Whether the save was written while a day was being walked, which costs that day (a section of the escape costs
    /// nothing and is not counted here).
    pub day_under_way: bool,
}

/// The save of `run` as it is written: the run's data, the format and the build that wrote it, whether a day or a
/// section of the escape was under way, the mode and the checkpoint. Keys sorted, on one line.
pub fn file_text(run: &RunState, under_way: crate::Walk, build_text: &str) -> String {
    let _ = (run, under_way, build_text);
    todo!()
}

/// Reads `text` back into `run`. `None` where the old game drops the save for a fresh title screen: text that is no
/// JSON, another format, or a `"state"` missing a field this build writes there. Nothing in the text can stop the game.
pub fn read(run: &mut RunState, text: &str) -> Option<Resumed> {
    let _ = (run, text);
    todo!()
}

/// A checkpoint read out of a save, kept only when it could be given back: a record whose `"state"` carries every field
/// this build writes. Anything else is checkpoint zero, `None`.
pub fn usable_checkpoint<'a>(run: &RunState, kept: Option<&'a Json>) -> Option<&'a Json> {
    let _ = (run, kept);
    todo!()
}
