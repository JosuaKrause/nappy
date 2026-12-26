//! What one attempt at a day spends and may get back: the once-only events, the scars, the blocks' arcs, the steps of the resistance.
//!
//! Replaces `src/run/attempt_spend_state.gd`, `src/run/resistance_run_state.gd`.

use crate::below::*;

/// What an attempt can spend and a lost day gives back: the one-shot events already used, the scars the city
/// carries and where every block stands along its arc. The walls' tears and the pelican bag's count are spent the
/// same way and are their own parts (`PosterState`, `PelicanState`).
#[derive(Clone, Debug, PartialEq)]
pub struct AttemptSpendState {
    /// The one-shot events already used this run, by id, so they never fire twice.
    consumed_one_shots: Vec<String>,
    /// Permanent marks a one-off event left on the city: `{"id", "position", "since_day"}`.
    scars: Vec<Scar>,
    /// Where each block currently is along its arc: the arcs themselves belong to the `CityMap` and never change,
    /// this is only how far along them the run has got.
    city_state: CityState,
    dawn_consumed_one_shots: Vec<String>,
    dawn_scars: Vec<Scar>,
    dawn_city_state: CityState,
}

impl AttemptSpendState {
    /// The same, to be advanced: by the dawn, by what happens to a block during the day, by the resistance.
    pub fn block_arcs_mut(&mut self) -> &mut CityState {
        todo!()
    }

    /// Notes that the one-shot event `id` has fired, once however often it is said.
    pub fn consume_one_shot(&mut self, id: &str) {
        todo!()
    }

    /// The city's block arcs as far as the run has got: what the dawn, the day's events and the resistance advance,
    /// and what a block's purpose is read from.
    pub fn block_arcs(&self) -> &CityState {
        todo!()
    }

    /// The one-shot events this run has used, in the order they fired; `consume_one_shot()` adds to them.
    pub fn consumed_one_shots(&self) -> &[String] {
        todo!()
    }

    /// The scars the run holds, each `{"id", "position", "since_day"}`: the live list, which a reader does not
    /// change; `record_scar()` adds to it.
    pub fn scars(&self) -> &[Scar] {
        todo!()
    }

    /// Whether the run holds a scar `id` (a mark a one-off event left, kept for the rest of the run).
    pub fn has_scar(&self, id: &str) -> bool {
        todo!()
    }

    /// Where the run recorded its scar `id`, or `Vector2.INF` when it never recorded one.
    pub fn scar_position(&self, id: &str) -> Option<Vec2> {
        todo!()
    }

    /// Every position the run recorded a scar `id` at, in the order they were recorded.
    pub fn scar_positions(&self, id: &str) -> Vec<Vec2> {
        todo!()
    }

    /// Records a scar of `id` at `position` on day `since_day`, ignoring one already there (within a pixel).
    pub fn record_scar(&mut self, id: &str, position: Vec2, since_day: i64) {
        todo!()
    }

    pub fn reset(&mut self) {
        todo!()
    }

    pub fn photograph(&mut self) {
        todo!()
    }

    pub fn give_back(&mut self) {
        todo!()
    }

    pub fn to_data(&self) -> Json {
        todo!()
    }

    pub fn restore(&mut self, data: &Json) {
        todo!()
    }
}

/// What the resistance has done this run: the steps completed and failed, the progress they earned, whether the
/// sabotage is done and whether the pram is carrying the package. A lost day gives all of it back, so the dawn
/// copies are kept beside the live fields; `differs_from_dawn()` says whether a give-back would undo any of it, for
/// the run log's line about the nerve.
#[derive(Clone, Debug, PartialEq)]
pub struct ResistanceRunState {
    completed_steps: Vec<i64>,
    failed_steps: Vec<i64>,
    progress: i64,
    /// Whether the day-14 sabotage actually went through.
    sabotage_done: bool,
    /// Whether the pram is carrying the package right now, for the rest of a day once it has been picked up:
    /// `City.decay_multiplier()` reads it, since the pram is heavier for every street after.
    carrying_package: bool,
    dawn_completed_steps: Vec<i64>,
    dawn_failed_steps: Vec<i64>,
    dawn_progress: i64,
    dawn_sabotage_done: bool,
    dawn_carrying_package: bool,
}

impl ResistanceRunState {
    /// The steps completed this run, in the order they were: the live list, which a reader does not change;
    /// `complete()` adds to it.
    pub fn completed_steps(&self) -> &[i64] {
        todo!()
    }

    pub fn has_completed(&self, step: i64) -> bool {
        todo!()
    }

    /// The timed steps that expired this run, each a contact gone for the rest of it: the live list, which a reader
    /// does not change; `fail()` adds to it.
    pub fn failed_steps(&self) -> &[i64] {
        todo!()
    }

    /// The steps completed that count toward `Tuning.RESISTANCE_GOAL`, which a pickup does not.
    pub fn progress(&self) -> i64 {
        todo!()
    }

    /// Puts the progress at `count`, as a scene recipe's last night does to offer the sabotage.
    pub fn set_progress(&mut self, count: i64) {
        todo!()
    }

    /// Records `step` completed, and a point of progress with it when `counts_toward_goal`; false, and nothing
    /// changes, for a step already completed (`RunState.complete_resistance_step()`).
    pub fn complete(&mut self, step: i64, counts_toward_goal: bool) -> bool {
        todo!()
    }

    /// Records `step` failed; false, and nothing changes, for a step already failed
    /// (`RunState.fail_resistance_step()`).
    pub fn fail(&mut self, step: i64) -> bool {
        todo!()
    }

    pub fn sabotage_went_through(&self) -> bool {
        todo!()
    }

    /// The last night's sabotage done (`ResistanceDirector`).
    pub fn record_the_sabotage(&mut self) {
        todo!()
    }

    pub fn is_carrying_package(&self) -> bool {
        todo!()
    }

    pub fn pick_up_package(&mut self) {
        todo!()
    }

    /// The package put down: at each dawn (`RunCalendar.begin_day()`, `ResistanceDirector.start_day()`).
    pub fn put_down_package(&mut self) {
        todo!()
    }

    /// A fresh run's dawn is its start: nothing done, and nothing to give back but nothing.
    pub fn reset(&mut self) {
        todo!()
    }

    pub fn photograph(&mut self) {
        todo!()
    }

    pub fn give_back(&mut self) {
        todo!()
    }

    /// Whether `give_back()` would change anything.
    pub fn differs_from_dawn(&self) -> bool {
        todo!()
    }

    pub fn to_data(&self) -> Json {
        todo!()
    }

    pub fn restore(&mut self, data: &Json) {
        todo!()
    }
}
