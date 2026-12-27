//! Her line past every box a route crosses, and a way across the street at each. Both ask the one flood of
//! [`crate::line_ground`]. Replaces `src/events/model/street_rules/route_line_rule.gd` and `way_across_rule.gd`.

use super::{Asked, Rule};

/// The rows near a box leave her a free line from its streets' far ends through it.
pub(crate) struct RouteLine;

/// The candidate takes the last free place across the street of no line through a box, so that she can cross, wait out what
/// comes down her line and come back.
pub(crate) struct WayAcross;

impl Rule for RouteLine {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let Asked {
            city,
            candidate,
            among,
            lines,
            ..
        } = asked;
        lines
            .pieces_touched_by(*city, candidate)
            .into_iter()
            .all(|piece| lines.keeps_her_line(*city, piece, candidate, among))
    }
}

impl Rule for WayAcross {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let Asked {
            city,
            candidate,
            among,
            lines,
            ..
        } = asked;
        lines
            .pieces_touched_by(*city, candidate)
            .into_iter()
            .all(|piece| lines.keeps_the_ways_across(*city, piece, candidate, among))
    }
}

#[cfg(test)]
mod tests;
