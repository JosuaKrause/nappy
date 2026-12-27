//! A day's plan: every event that dawn decided, and the ground it was decided on.
//!
//! Replaces `DayPlanner.Plan` of `src/events/simulation/day_planner.gd`. Its places still to be drawn while she walks and
//! the draw itself are the parts' (`dawn-draws`), asked through `ports`.

use crate::below::*;

/// The day's plan. The part `dawn-phases` makes it; the live events own it afterwards and place the rows that wait for
/// her walk.
#[derive(Clone, Debug)]
pub struct DayPlan {
    /// The catalogue's rows in the order dawn placed them, then the seals, the bodies of the regions' walls and those of
    /// their doors; what is sent while she walks comes after. `PlanId` is the place in this list, so the number of a
    /// row is the same in `DayEvents`.
    plans: Vec<EventPlan>,
    /// The booms of the day's checkpoints.
    gates: Gates,
    /// Where the doors stand that she is let through, for what is sited after dawn: on a day the bodies of the region's
    /// doors, in the order of their plans; in the escape's city the doors she may run to.
    doors: Vec<Vec2>,
    /// False for the escape's city, which is no day.
    belongs_to_a_day: bool,
    calm: CalmAreas,
    /// The calm areas some row spoils.
    spoiled: Vec<CellRect>,
}

impl DayPlan {
    /// A day's plan of these rows over the calm areas `calm`, the region's doors standing at `doors`.
    pub fn new(
        plans: Vec<EventPlan>,
        gates: Gates,
        doors: Vec<Vec2>,
        calm: CalmAreas,
        spoiled: Vec<CellRect>,
    ) -> Self {
        Self {
            plans,
            gates,
            doors,
            belongs_to_a_day: true,
            calm,
            spoiled,
        }
    }

    /// The plan of the escape's city, with the doors she may run to.
    pub fn of_the_escape(plans: Vec<EventPlan>, calm: CalmAreas, doors: Vec<Vec2>) -> Self {
        Self {
            plans,
            gates: Gates::default(),
            doors,
            belongs_to_a_day: false,
            calm,
            spoiled: Vec::new(),
        }
    }

    /// Every plan, in the order placed.
    pub fn plans(&self) -> &[EventPlan] {
        &self.plans
    }

    pub fn plan(&self, id: PlanId) -> &EventPlan {
        &self.plans[id.0 as usize]
    }

    /// The plan to be given a place, for a row that waited for her walk.
    pub fn plan_to_place(&mut self, id: PlanId) -> &mut EventPlan {
        &mut self.plans[id.0 as usize]
    }

    /// Takes one more plan in, drawn or sent while she walks.
    pub fn add(&mut self, plan: EventPlan) -> PlanId {
        self.plans.push(plan);
        PlanId(self.plans.len() as u32 - 1)
    }

    pub fn gates(&self) -> &Gates {
        &self.gates
    }

    pub fn gates_to_move(&mut self) -> &mut Gates {
        &mut self.gates
    }

    pub fn doors(&self) -> &[Vec2] {
        &self.doors
    }

    pub fn belongs_to_a_day(&self) -> bool {
        self.belongs_to_a_day
    }

    pub fn calm(&self) -> &CalmAreas {
        &self.calm
    }

    pub fn spoiled(&self) -> &[CellRect] {
        &self.spoiled
    }
}

/// The booms of a day's checkpoints, by number: the event that draws one and whoever waits at it read the same state.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Gates {
    gates: Vec<GateState>,
}

impl Gates {
    pub fn add(&mut self, gate: GateState) -> GateId {
        self.gates.push(gate);
        GateId(self.gates.len() as u32 - 1)
    }

    pub fn gate(&self, id: GateId) -> &GateState {
        &self.gates[id.0 as usize]
    }

    pub fn gate_to_move(&mut self, id: GateId) -> &mut GateState {
        &mut self.gates[id.0 as usize]
    }

    pub fn all(&self) -> &[GateState] {
        &self.gates
    }
}

#[cfg(test)]
mod tests;
