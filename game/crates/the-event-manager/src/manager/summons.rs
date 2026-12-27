//! What a thing she has seen calls in: the burning house its engine. Of `src/events/simulation/event_spawner.gd`.

use ports::{AroundHer, Comes, Owed, OwnsWarnings, Warned, WarningId};

/// Which plans have called in what they call, and when one that found no road asks again.
#[derive(Clone, Debug, Default)]
pub struct Summons {
    called: Vec<facts::PlanId>,
}

impl Summons {
    pub fn clear(&mut self) {
        self.called.clear();
    }

    /// The first step in which she sees a plan's event that calls something in, that is warned of at the picture's edge.
    pub fn call_in_what_is_seen(&mut self, _delta: f64, around: &mut AroundHer<'_>) {
        for id in around.on.plans.ids().to_vec() {
            let plan = around.on.plans.plan(id);
            let today = around.on.plans.today(id);
            let calls = today.is_in_the_world() && !plan.row().calls_in().is_empty();
            if calls
                && !self.called.contains(&id)
                && around.view.sees(today.where_it_stands_now(plan))
            {
                todo!("the roads to a front and the warning of who comes by one")
            }
        }
    }
}

impl OwnsWarnings for Summons {
    fn comes(&mut self, _: &Warned, _: WarningId, _: &mut AroundHer<'_>) -> Comes {
        todo!("the engine comes by its road")
    }
    fn search_again(&mut self, _: Owed, _: &mut AroundHer<'_>) {}
    fn was_withdrawn(&mut self, _: &Warned, _: WarningId, _: &mut AroundHer<'_>) {
        todo!("the plan it was called in by may call again")
    }
}
