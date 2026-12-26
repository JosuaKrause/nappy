//! What of the ground is taken: the day's plans, the city's fixtures and the ground kept free before houses.
//! Replaces `src/city/taken_ground.gd`.

use base::{GroundShape, Rect, RectBuckets, Vec2};
use facts::{CityNow, EventPlan, ShutGround, StandingPiece};

/// How much clear ground is kept round a thing, in px.
pub(crate) const CLEAR: f64 = 4.0;

pub(crate) struct TakenGround {
    plans: Vec<EventPlan>,
    near: RectBuckets,
    kept_free: Vec<Rect>,
    kept_free_near: RectBuckets,
    kept_open: Vec<Rect>,
    kept_open_near: RectBuckets,
    walkers: Vec<EventPlan>,
    later: Vec<(EventPlan, Rect)>,
}

/// Whether what `plan` stands on meets `body`. The old game leaves a spent plan out; which plans are spent is not told
/// here (`facts::PlanToday`), and at dawn none is.
fn takes(plan: &EventPlan, body: &ShutGround) -> bool {
    plan.standing_ground().overlaps(body)
}

/// Whether `plan` keeps a solid thing of the pieces `body`, with `way_past` beside them, off its ground.
pub(crate) fn keeps_a_body_off(plan: &EventPlan, body: &[Rect], way_past: Rect) -> bool {
    takes(plan, &ShutGround::rect(way_past)) || body.iter().any(|&rect| plan.goes_over(rect))
}

fn as_a_piece(ground: Rect) -> StandingPiece {
    StandingPiece::new(
        ground.center(),
        &GroundShape::rect(ground.size * 0.5),
        Vec2::RIGHT,
    )
}

impl TakenGround {
    pub(crate) fn new(plans: &[EventPlan], kept_free: &[Rect], kept_open: &[Rect]) -> Self {
        let mut standing = Vec::new();
        let mut boxes = Vec::new();
        let mut walkers = Vec::new();
        for plan in plans {
            let ground = plan.standing_ground();
            if !ground.is_empty() {
                standing.push(plan.clone());
                boxes.push(ground.bounds(0.0));
            } else if plan.is_placed() {
                walkers.push(plan.clone());
            }
        }
        Self {
            plans: standing,
            near: RectBuckets::new(&boxes),
            kept_free: kept_free.to_vec(),
            kept_free_near: RectBuckets::new(kept_free),
            kept_open: kept_open.to_vec(),
            kept_open_near: RectBuckets::new(kept_open),
            walkers,
            later: Vec::new(),
        }
    }

    pub(crate) fn add(&mut self, plan: &EventPlan) {
        let ground = plan.standing_ground();
        if !ground.is_empty() {
            let around = ground.bounds(0.0);
            self.later.push((plan.clone(), around));
        }
    }

    pub(crate) fn is_free(&self, city: CityNow<'_>, ground: Rect) -> bool {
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
            .any(|at| takes(&self.plans[at], &body))
        {
            return false;
        }
        !self
            .later
            .iter()
            .any(|(plan, around)| around.intersects(asked) && takes(plan, &body))
    }

    pub(crate) fn lets_a_body_stand(
        &self,
        city: CityNow<'_>,
        body: &[Rect],
        way_past: Rect,
    ) -> bool {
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
            .any(|at| keeps_a_body_off(&self.plans[at], body, way_past))
        {
            return false;
        }
        !self
            .walkers
            .iter()
            .chain(self.later.iter().map(|(plan, _)| plan))
            .any(|plan| keeps_a_body_off(plan, body, way_past))
    }

    pub(crate) fn hides_a_mark(&self, city: CityNow<'_>, picture: Rect) -> bool {
        city.map.chalk_marks().is_hidden_by(picture)
    }
}
