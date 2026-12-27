//! What taking a saved run up again costs.
//!
//! Replaces the charge in `src/main.gd` for a save whose day was under way.

use crate::save::Resumed;
use base::RunTrace;
use facts::{RunNews, RunState};

/// What became of a run that was taken up.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct TakenUp {
    /// The charge spent a normal run's last nerve and sent it back to its checkpoint.
    pub went_back_to_the_checkpoint: bool,
    /// The dawn has to be written again, since the file still says a day is under way.
    pub writes_the_dawn: bool,
}

/// Charges a run whose day was under way: the day is lost, one nerve, what it spent given back. A run saved between days
/// costs nothing and writes nothing.
pub fn take_up(
    run: &mut RunState,
    resumed: Resumed,
    news: &mut Vec<RunNews>,
    trace: &mut RunTrace,
) -> TakenUp {
    let _ = (run, resumed, news, trace);
    todo!()
}
