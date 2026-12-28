//! What taking a saved run up again costs.
//!
//! **A game closed while a day was walked loses that day**, by the same path an ordinary lost day takes: one nerve, what
//! the attempt spent given back, the same day again, and the last nerve doing what it does there (a hard run ends, a
//! normal one goes back to its checkpoint).
//!
//! **A charge that ends a hard run leaves the file saying a day is under way**, and refusing to write over it does not
//! remove it. Where the news holds [`RunNews::RunEnded`], the root calls [`crate::GameSave::clear()`], as it does for any
//! other end of a run; without that the ended run comes back at every visit with its last nerve and is lost again.
//! [`crate::keeper`] has the whole order the root asks in.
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
    /// The load spent a nerve, the last one or another.
    pub cost_a_nerve: bool,
    /// The dawn has to be written again, since the file still says a day is under way. A run that the charge ended is
    /// refused by the write itself, and its file is deleted instead ([`crate::GameSave::clear()`]).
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
            cost_a_nerve: false,
            writes_the_dawn: false,
        };
    }
    let went_back_to_the_checkpoint = run.a_loss_goes_back_to_the_checkpoint();
    run.finish_day(DayResult::LostHardFail, None, news, trace);
    TakenUp {
        went_back_to_the_checkpoint,
        cost_a_nerve: true,
        writes_the_dawn: true,
    }
}

/// Takes up a run whose page a fault of ours stopped. A day that was under way begins again with what its attempt spent
/// given back, as a lost one does, **and costs no nerve**: the page has said so. The old game has no such stop.
pub fn take_up_after_a_fault(run: &mut RunState, resumed: Resumed) -> TakenUp {
    if resumed.day_under_way {
        run.give_back();
        let day = run.day();
        run.settled_mut().forget(day);
    }
    TakenUp {
        went_back_to_the_checkpoint: false,
        cost_a_nerve: false,
        writes_the_dawn: resumed.day_under_way,
    }
}

#[cfg(test)]
mod tests;
