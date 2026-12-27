//! The escape's two rules: one waiting guard at a time, and her walk kept open past everything that stands.
//!
//! Replaces `src/events/model/street_rules/one_notice_rule.gd` and `walk_open_rule.gd`.

use super::{Asked, Rule};
use crate::walk_ground::WalkGround;
use facts::{BodyStance, EventPlan};

/// No ground lies inside the notice of two who wait for her, each round where his barrier stands, so that she deals with one
/// at a time.
pub(crate) struct OneNotice;

impl Rule for OneNotice {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        let plan = &asked.candidate.plan;
        let reach = plan.notice_within();
        if reach <= 0.0 {
            return true;
        }
        let stands = |plan: &EventPlan| BodyStance::of_plan(&asked.city, plan).center();
        let at = stands(plan);
        !asked
            .among
            .reads
            .iter()
            .filter(|read| !read.stands_beside_the_rows())
            .map(|read| &read.plan)
            .filter(|other| other.notice_within() > 0.0 && other.is_placed())
            .any(|other| at.distance_to(stands(other)) < reach + other.notice_within())
    }
}

/// Each street of the walk keeps a sidewalk, and the walk stays joined. Everything placed is put down before the question.
pub(crate) struct WalkOpen(pub(crate) WalkGround);

impl Rule for WalkOpen {
    fn allows(&mut self, asked: &mut Asked<'_>) -> bool {
        for read in &asked.among.reads {
            if !read.stands_beside_the_rows() {
                self.0.put_down_once(asked.city, read);
            }
        }
        self.0.accepts(asked.city, &asked.candidate.plan)
    }
}

#[cfg(test)]
mod tests;
