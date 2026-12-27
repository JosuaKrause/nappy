//! The day's plans while she walks: dawn's, and what her walk adds behind them. Replaces what others ask of
//! `src/events/model/walk_events.gd`.

use base::Vec2;
use facts::{EventPlan, PlanId, PlanToday};
use ports::DaysPlans;

/// One list for the day. Nothing is taken off it, so a plan's number is its place in it.
#[derive(Clone, Debug, Default)]
pub struct WalkPlans {
    ids: Vec<PlanId>,
    plans: Vec<EventPlan>,
    today: Vec<PlanToday>,
}

impl WalkPlans {
    /// The plans dawn laid, in its order, none of them in the world yet.
    pub fn of_the_dawn(plans: &[EventPlan]) -> Self {
        let mut list = Self::default();
        for plan in plans {
            list.add(plan.clone());
        }
        list
    }

    /// Every plan of now, dawn's first.
    pub fn plans(&self) -> &[EventPlan] {
        &self.plans
    }
}

fn line(id: PlanId) -> usize {
    id.0 as usize
}

impl DaysPlans for WalkPlans {
    fn ids(&self) -> &[PlanId] {
        &self.ids
    }
    fn plan(&self, id: PlanId) -> &EventPlan {
        &self.plans[line(id)]
    }
    fn today(&self, id: PlanId) -> &PlanToday {
        &self.today[line(id)]
    }
    fn within(&self, at: Vec2, reach: f64) -> Vec<PlanId> {
        let is_near = |plan: &EventPlan| {
            plan.is_placed() && plan.placed_at().distance_squared_to(at) <= reach * reach
        };
        let near = self
            .ids
            .iter()
            .zip(&self.plans)
            .filter(|(_, plan)| is_near(plan));
        near.map(|(id, _)| *id).collect()
    }
    fn add(&mut self, plan: EventPlan) -> PlanId {
        let id = PlanId(u32::try_from(self.plans.len()).expect("a day holds hundreds of plans"));
        self.ids.push(id);
        self.today.push(PlanToday::of(&plan));
        self.plans.push(plan);
        id
    }
    fn stand_where(&mut self, id: PlanId, sited: &EventPlan) {
        self.plans[line(id)].stand_where(sited);
    }
    fn plan_mut(&mut self, id: PlanId) -> &mut EventPlan {
        &mut self.plans[line(id)]
    }
    fn today_mut(&mut self, id: PlanId) -> &mut PlanToday {
        &mut self.today[line(id)]
    }
}

#[cfg(test)]
mod tests;
