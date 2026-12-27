//! What a dawn is planned from. Replaces what `src/events/model/dawn_context.gd` is handed.

use base::hash::hash_text;
use base::{Cell, EventKind, Random, Vec2};
use facts::plan::placing::MastSite;
use facts::{
    CalmAreas, CityNow, Corridor, DayWalk, EventPlan, FireStreets, Scar, TutorialRoute, WorldMap,
};
use ports::{BuildsPlans, JudgeAsk, MakesBags, MakesTheDraw, MakesTheRules};
use rows::day_spec::Start;
use rows::{DaySpec, EventCatalogue, EventDef, resistance_steps};
use std::rc::Rc;

/// **What stands in the city before the dawn: the day's seals and the region wall's bodies**, each told here which it is,
/// so that no dawn runs on bodies that do not say. The wall's places are held by what its bodies say, and the day's task
/// reads both marks later: whoever keeps the day's plans takes these bodies from the dawn's
/// (`facts::DayEvents::standing()`), not from the list it handed in. Replaces the two marks `DayPlanner._plan_a_day()` of
/// `src/events/simulation/day_planner.gd` makes before it plans the dawn.
#[derive(Clone, Debug, Default)]
pub struct Standing(Vec<EventPlan>);

impl Standing {
    /// `seals` as the day planned them, and `wall`, the bodies of the day's region plan: seals first, as they are read.
    pub fn of(seals: Vec<EventPlan>, wall: Vec<EventPlan>) -> Self {
        let seals = seals.into_iter().map(|mut body| {
            body.stand_as_a_seal();
            body
        });
        let wall = wall.into_iter().map(|mut body| {
            body.stand_in_the_wall();
            body
        });
        Self(seals.chain(wall).collect())
    }

    pub fn plans(&self) -> &[EventPlan] {
        &self.0
    }
}

/// **Everything a dawn may ask**, lent for one call by whoever plans the day. A day is a function of this alone: a day
/// planned twice from the same comes out the same, whatever the run has done since.
#[derive(Clone, Copy)]
pub struct Given<'a> {
    /// The city, with the day's closures and holds on it already.
    pub city: CityNow<'a>,
    pub spec: &'a DaySpec,
    /// The day's seed, which every stream of the dawn starts from.
    pub seed: i64,
    pub rows: &'a EventCatalogue,
    pub walk: &'a DayWalk,
    /// The first days' route, on a day whose spec walks one and whose park is unused.
    pub tutorial: Option<&'a TutorialRoute>,
    pub calm: &'a CalmAreas,
    /// The one-shots the run has spent, which her walk is owed no second time.
    pub spent_one_shots: &'a [String],
    /// The marks earlier days left.
    pub scars: &'a [Scar],
    pub heat: i64,
    /// Where the day's region doors stand.
    pub doors: &'a [Vec2],
    pub fires: Option<&'a FireStreets>,
    /// The seals and the region wall's bodies, planned before the dawn.
    pub standing: &'a Standing,
    pub mast_sites: &'a [MastSite],
    /// The alley tiles with a pile of sacks ([`JudgeAsk::sack_piles`]).
    pub sack_piles: &'a [Cell],
    /// Whether the dawn's own account is written to the run log; it changes nothing that is planned.
    pub is_traced: bool,
    pub makes_rules: &'a dyn MakesTheRules,
    pub makes_the_draw: &'a dyn MakesTheDraw,
    pub makes_bags: &'a dyn MakesBags,
    pub builds: &'a Rc<dyn BuildsPlans>,
}

impl<'a> Given<'a> {
    pub fn day(&self) -> i64 {
        self.spec.day_number()
    }

    /// The day's routes, `None` for a walk that is no tree.
    pub fn corridor(&self) -> Option<&'a Corridor> {
        self.walk.corridor()
    }

    /// A phase's own stream of draws, by its `salt`. Each has one, so that a one-shot already spent or a scar more moves
    /// no other phase's draws, and a day played again is the same day.
    pub(crate) fn stream(&self, salt: i64) -> Random {
        Random::new(hash_text(&format!("{}:{salt}", self.seed)))
    }

    /// The day's rows of `kind`, as the heat makes them. None on a walk with a bag of its own, whose draw reads that.
    pub(crate) fn catalogue_rows(&self, kind: EventKind) -> Vec<Rc<EventDef>> {
        if self.spec.walk_bag().is_empty() {
            self.rows.of_kind(kind, self.day(), self.heat)
        } else {
            Vec::new()
        }
    }

    /// The row `id` as the heat makes it.
    pub(crate) fn heated(&self, id: &str) -> Option<Rc<EventDef>> {
        let row = self.rows.by_id(id)?;
        Some(self.rows.heated(&row, self.heat))
    }

    /// **The row stood beside the day's routes on the day of the roadblocks**, as the run's heat makes it; none on any
    /// other day. Its task reads it by day, and no caller names it.
    pub(crate) fn roadblock_row(&self) -> Option<Rc<EventDef>> {
        self.heated(resistance_steps::guarded_row_on(self.day()))
    }

    /// Where she is put down: the step out of her front door, or where a walk that starts elsewhere sets off.
    pub(crate) fn she_starts_at(&self) -> Vec2 {
        match self.spec.start_point() {
            Start::Doorstep => self.city.map.stepping_out_position(),
            _ => self.walk.start(),
        }
    }

    /// What a judge of the dawn judges by, where nothing else is said.
    pub(crate) fn judge_ask(&self) -> JudgeAsk<'a> {
        JudgeAsk {
            day: self.day(),
            corridor: self.corridor(),
            sack_piles: self.sack_piles,
            seed: self.seed,
            standing: self.standing.plans(),
            ..JudgeAsk::default()
        }
    }

    /// The tiles the park `block` is to be seen spoiled from: the junction the second day's route passes at the park she
    /// walked to the day before. Empty for every other park and day.
    pub(crate) fn seen_from(&self, block: Cell) -> Vec<Cell> {
        self.tutorial
            .filter(|route| {
                route.is_walked_again() && self.calm.rect_of(block) == route.remembered_park()
            })
            .map(TutorialRoute::remembered_park_junction)
            .unwrap_or_default()
    }

    pub(crate) fn world_of(&self, tile: Cell) -> Vec2 {
        self.city.tile_to_world(tile)
    }

    pub(crate) fn tile_of(&self, at: Vec2) -> Cell {
        self.city.world_to_tile(at)
    }
}

#[cfg(test)]
mod tests;
