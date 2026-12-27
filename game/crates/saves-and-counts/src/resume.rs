//! What taking a saved run up again costs.
//!
//! **A game closed while a day was walked loses that day**, by the same path an ordinary lost day takes: one nerve, what
//! the attempt spent given back, the same day again, and the last nerve doing what it does there (a hard run ends, a
//! normal one goes back to its checkpoint).
//!
//! Replaces the charge in `src/main.gd` for a save whose day was under way.

use crate::save::Resumed;
use base::{DayResult, RunTrace};
use facts::{RunNews, RunState};

/// What became of a run that was taken up.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct TakenUp {
    /// The charge spent a normal run's last nerve and sent it back to its checkpoint.
    pub went_back_to_the_checkpoint: bool,
    /// The dawn has to be written again, since the file still says a day is under way. A run that the charge ended is
    /// refused by the write itself.
    pub writes_the_dawn: bool,
}

/// Charges a run whose day was under way. A run saved between days costs nothing and writes nothing.
pub fn take_up(
    run: &mut RunState,
    resumed: Resumed,
    news: &mut Vec<RunNews>,
    trace: &mut RunTrace,
) -> TakenUp {
    if !resumed.day_under_way {
        return TakenUp {
            went_back_to_the_checkpoint: false,
            writes_the_dawn: false,
        };
    }
    let went_back_to_the_checkpoint = run.a_loss_goes_back_to_the_checkpoint();
    run.finish_day(DayResult::LostHardFail, None, news, trace);
    TakenUp {
        went_back_to_the_checkpoint,
        writes_the_dawn: true,
    }
}

#[cfg(test)]
mod tests;
