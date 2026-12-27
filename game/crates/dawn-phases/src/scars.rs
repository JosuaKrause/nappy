//! The marks earlier days left. Replaces `src/events/model/dawn_phases/dawn_scars.gd`.

use crate::{Given, Made, SILENCED_MAST};
use facts::EventPlan;

/// **Each mark stands again where it happened**, unless its body would lie on the day's routes: then it is not stood
/// today. It holds no place; the draw keeps its distance as from anything down. A silenced mast is the masts' to read.
pub(crate) fn stand_the_scars(given: &Given<'_>, made: &mut Made) {
    let earlier = given
        .scars
        .iter()
        .filter(|scar| scar.since_day < given.day() && scar.id != SILENCED_MAST);
    for scar in earlier {
        let Some(row) = given.heated(&scar.id) else {
            continue;
        };
        let mut plan = EventPlan::new(&row, scar.position, &[]);
        plan.make_permanent();
        if made.keeps_the_routes(given, &plan) {
            made.add(plan);
        }
    }
}

#[cfg(test)]
mod tests;
