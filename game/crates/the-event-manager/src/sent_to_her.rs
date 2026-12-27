//! Which event is sent to her while she walks, and where.
//!
//! What stands here is asked by the manager through [`ports::SendsToHer`], which [`Director`] answers; each question has a
//! file of its own.

mod clear_ways;
mod director;
mod down_her_line;
mod encounters;
mod in_the_lane;
mod lesson_walk;
mod men_out;
mod on_her_way;
mod poster_pursuer;
mod queue;
mod set_off;
mod sited;
mod siting;
#[cfg(test)]
mod testing;
#[cfg(test)]
mod tests;
mod units_ahead;

pub use director::Director;

use crate::manager::as_warned;
use base::tuning;
use ports::AroundHer;

/// Whether she is going somewhere: nothing is owed to one who stands to let the baby calm down.
fn is_under_way(around: &AroundHer<'_>) -> bool {
    let rule = around.on.ground.ground_rule();
    rule.travel().length(around.her.velocity) >= tuning::AHEAD_MIN_SPEED
}
