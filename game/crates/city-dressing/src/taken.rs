//! What of the ground is taken: the day's plans, the city's fixtures and the ground kept free before houses.
//! Replaces `src/city/taken_ground.gd`.

use base::{GroundShape, Rect, RectBuckets, Vec2};
use facts::{ChalkMarks, CityNow, EventPlan, PlanId, ShutGround, StandingPiece};
use ports::{DaysPlans, WhatComesToStand};

/// How much clear ground is kept round a thing, in px.
pub(crate) const CLEAR: f64 = 4.0;

/// The day's plans as they stand at the moment the ground is asked. The ground keeps their numbers and asks here, since
/// a plan is moved and spent while the day runs.
pub(crate) trait PlansNow {
    /// The plan `id` while it still takes ground, none once it is spent.
    fn unspent(&self, id: PlanId) -> Option<&EventPlan>;
}

/// Dawn's plans, numbered by their order; none is spent yet.
pub(crate) struct AtDawn<'a>(pub(crate) &'a [EventPlan]);

impl PlansNow for AtDawn<'_> {
    fn unspent(&self, id: PlanId) -> Option<&EventPlan> {
        self.0.get(id.0 as usize)
    }
}

/// The plans of a day that is being walked.
pub(crate) struct AsWalked<'a>(pub(crate) &'a dyn DaysPlans);

impl PlansNow for AsWalked<'_> {
    fn unspent(&self, id: PlanId) -> Option<&EventPlan> {
        (!self.0.today(id).is_spent()).then(|| self.0.plan(id))
    }
}

/// What the ground is asked on: the city, the plans as they stand and where a chalk mark may stand today. Lent for one
/// call.
#[derive(Clone, Copy)]
pub(crate) struct Asked<'a> {
    pub(crate) city: CityNow<'a>,
    pub(crate) plans: &'a dyn PlansNow,
    /// The marks of the day (`ChalkMarks::of()`) and never the laid city's: a dawn's repaint moves some of them. They
    /// are made once a day, since that goes through every alley.
    pub(crate) marks: &'a ChalkMarks,
}

/// What was told after dawn: a plan by its number, or a thing with none, kept as it stood.
enum Told {
    Plan(PlanId),
    WithNoPlan(Box<EventPlan>),
}

impl Told {
    fn unspent<'a>(&'a self, plans: &'a dyn PlansNow) -> Option<&'a EventPlan> {
        match self {
            Self::Plan(id) => plans.unspent(*id),
            Self::WithNoPlan(plan) => Some(plan),
        }
    }
}

pub(crate) struct TakenGround {
    standing: Vec<PlanId>,
    near: RectBuckets,
    kept_free: Vec<Rect>,
    kept_free_near: RectBuckets,
    kept_open: Vec<Rect>,
    kept_open_near: RectBuckets,
    walkers: Vec<PlanId>,
    /// Those told after dawn, each with the box round its ground when it was told.
    later: Vec<(Told, Rect)>,
}

/// Whether what `plan` stands on meets `body`; a spent one takes no ground.
fn takes(plan: Option<&EventPlan>, body: &ShutGround) -> bool {
    plan.is_some_and(|plan| plan.standing_ground().overlaps(body))
}

/// Whether `plan` keeps a solid thing of the pieces `body`, with `way_past` beside them, off its ground: it stands on
/// the one or walks over the other.
pub(crate) fn keeps_a_body_off(plan: Option<&EventPlan>, body: &[Rect], way_past: Rect) -> bool {
    takes(plan, &ShutGround::rect(way_past))
        || plan.is_some_and(|plan| body.iter().any(|&rect| plan.goes_over(rect)))
}

fn as_a_piece(ground: Rect) -> StandingPiece {
    StandingPiece::new(
        ground.center(),
        &GroundShape::rect(ground.size * 0.5),
        Vec2::RIGHT,
    )
}

impl TakenGround {
    /// The ground of dawn, `plans` numbered by their order.
    pub(crate) fn new(plans: &[EventPlan], kept_free: &[Rect], kept_open: &[Rect]) -> Self {
        let mut standing = Vec::new();
        let mut boxes = Vec::new();
        let mut walkers = Vec::new();
        for (at, plan) in plans.iter().enumerate() {
            let id = PlanId(at as u32);
            let ground = plan.standing_ground();
            if !ground.is_empty() {
                standing.push(id);
                boxes.push(ground.bounds(0.0));
            } else if plan.is_placed() {
                walkers.push(id);
            }
        }
        Self {
            standing,
            near: RectBuckets::new(&boxes),
            kept_free: kept_free.to_vec(),
            kept_free_near: RectBuckets::new(kept_free),
            kept_open: kept_open.to_vec(),
            kept_open_near: RectBuckets::new(kept_open),
            walkers,
            later: Vec::new(),
        }
    }

    /// Has what was put down or moved after dawn take its ground too.
    pub(crate) fn add(&mut self, what: WhatComesToStand<'_>, plan: &EventPlan) {
        let ground = plan.standing_ground();
        if !ground.is_empty() {
            let told = match what {
                WhatComesToStand::Plan(id) => Told::Plan(id),
                WhatComesToStand::WithNoPlan(plan) => Told::WithNoPlan(Box::new(plan.clone())),
            };
            self.later.push((told, ground.bounds(0.0)));
        }
    }

    pub(crate) fn is_free(&self, on: Asked<'_>, ground: Rect) -> bool {
        let Asked { city, plans, .. } = on;
        let asked = ground.grow(CLEAR);
        if self
            .kept_free_near
            .near(asked)
            .into_iter()
            .any(|at| self.kept_free[at].intersects(asked))
        {
            return false;
        }
        let fixtures = city.map.fixtures();
        if fixtures.has_a_pit_under(asked) || fixtures.has_a_foot_under(&[as_a_piece(asked)]) {
            return false;
        }
        let body = ShutGround::rect(asked);
        if self
            .near
            .near(asked)
            .into_iter()
            .any(|at| takes(plans.unspent(self.standing[at]), &body))
        {
            return false;
        }
        !self
            .later
            .iter()
            .any(|(told, around)| around.intersects(asked) && takes(told.unspent(plans), &body))
    }

    pub(crate) fn lets_a_body_stand(&self, on: Asked<'_>, body: &[Rect], way_past: Rect) -> bool {
        let Asked { city, plans, .. } = on;
        let mut pieces = Vec::new();
        for &rect in body {
            pieces.push(as_a_piece(rect));
            let asked = rect.grow(CLEAR);
            if self
                .kept_open_near
                .near(asked)
                .into_iter()
                .any(|at| self.kept_open[at].intersects(asked))
            {
                return false;
            }
        }
        if !city.map.fixtures().may_stand(&pieces, true) {
            return false;
        }
        if self
            .near
            .near(way_past)
            .into_iter()
            .any(|at| keeps_a_body_off(plans.unspent(self.standing[at]), body, way_past))
        {
            return false;
        }
        !self
            .walkers
            .iter()
            .map(|&id| plans.unspent(id))
            .chain(self.later.iter().map(|(told, _)| told.unspent(plans)))
            .any(|plan| keeps_a_body_off(plan, body, way_past))
    }
}

#[cfg(test)]
pub(crate) mod tests;
