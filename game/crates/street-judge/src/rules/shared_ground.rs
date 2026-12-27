//! No row is put down on ground that a seal, or a body of the region wall, takes already.
//!
//! Replaces `src/events/model/street_rules/shared_ground_rule.gd`. The row gives way, never what stands. What the day has
//! placed is the room's to ask, which spaces a walker by its whole way; a walker beside a seal is a passer-by, so it is
//! refused only where it would set out inside one.

use super::{Asked, Rule};
use crate::reads::Read;
use base::RectBuckets;
use rows::event_rules::EVENT_SPACING_ANY;
use std::rc::Rc;

/// Slack on the spacing a box is grown by, in px, so that a rounding never leaves out a plan that counts.
const SLACK: f64 = 0.5;

/// What stands beside the day's rows, by where it stands. Kept until one of them is another.
#[derive(Default)]
pub(crate) struct SharedGround {
    /// The list it was read off last.
    list: u64,
    standing: Vec<Rc<Read>>,
    cells: Option<RectBuckets>,
}

impl SharedGround {
    fn read(&mut self, asked: &Asked<'_>) -> &RectBuckets {
        if self.list != asked.among.list {
            self.list = asked.among.list;
            let standing = asked
                .among
                .reads
                .iter()
                .filter(|read| read.stands_beside_the_rows() && read.plan.is_placed());
            let is_as_kept = standing
                .clone()
                .map(|read| read.number)
                .eq(self.standing.iter().map(|read| read.number));
            if !is_as_kept {
                self.standing = standing.cloned().collect();
                self.cells = None;
            }
        }
        self.cells.get_or_insert_with(|| {
            let grown = |read: &Rc<Read>| read.bounds().grow(EVENT_SPACING_ANY + SLACK);
            RectBuckets::new(&self.standing.iter().map(grown).collect::<Vec<_>>())
        })
    }
}

impl Rule for SharedGround {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let plan = &asked.candidate.plan;
        let at = plan.body_at();
        let round = asked.candidate.bounds().expand(at);
        let near = self.read(asked).near(round);
        !near.into_iter().any(|index| {
            let other = &self.standing[index].plan;
            plan.shares_ground_with(other)
                || other.distance_from(at) < EVENT_SPACING_ANY
                    && (plan.stands_still() || other.keeps_her_off(at))
        })
    }
}

#[cfg(test)]
mod tests;
