//! **What somebody who comes after her on foot is doing now**, read off his event: the one place his pose is chosen, for a
//! man who is an event of his own and for the guard who sets off from his roadblock.
//!
//! She has to read from the mouth of an alley which of the three he is, a man who waits, a man who has noticed her or a
//! man who is coming, so his pose changes on the step he notices her and again on the step he goes.
//!
//! Replaces `src/events/simulation/views/pursuer_pose.gd`.

use ports::{EventIs, EventPhase, EventSeen, FigurePose};

/// The pose of a man whose event is `is` and is drawn from `seen`; `leaving` is the gait he goes off at once his chase is
/// over. The first of these that holds:
/// - holding the passer-by he took, as he walks them back;
/// - through his notice, warning her where he stands, or coming at her slowly where he walks through it;
/// - reaching for her, once he is within his lunge of her;
/// - standing while he does not move: waiting for her, and with her through a stop he has made of his catch until he
///   turns to walk back;
/// - `leaving`, once his chase is over;
/// - running all the rest of the time.
pub fn pursuer_pose(is: &EventIs, seen: &EventSeen, leaving: FigurePose) -> FigurePose {
    let moving = seen.covered_last_step > 0.0;
    let on_its_way_out = seen.phase == EventPhase::Leaving;
    if is.holding_somebody {
        FigurePose::Holding
    } else if seen.is_telegraphing {
        if moving && !seen.is_standing_for_its_notice {
            FigurePose::Creeping
        } else {
            FigurePose::Alert
        }
    } else if is.at_her {
        FigurePose::Lunging
    } else if seen.is_waiting || (is.stopping_her && !on_its_way_out) || !moving {
        FigurePose::Standing
    } else if on_its_way_out {
        leaving
    } else {
        FigurePose::Running
    }
}

#[cfg(test)]
mod tests;
