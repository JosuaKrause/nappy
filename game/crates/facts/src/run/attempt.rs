//! What one attempt at a day spends and may get back: the once-only events, the scars, the blocks' arcs, the steps of the resistance.
//!
//! Replaces `src/run/attempt_spend_state.gd`, `src/run/resistance_run_state.gd`.

use crate::below::*;
use crate::record::{list, number, record, texts, texts_of, truth, whole, wholes, wholes_of};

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
    /// The blocks' snapshot as the dawn photographed it, an empty record before the first photograph (the old save
    /// writes `{}` there).
    dawn_city_state: Json,
}

impl AttemptSpendState {
    /// The same, to be advanced: by the dawn, by what happens to a block during the day, by the resistance.
    pub fn block_arcs_mut(&mut self) -> &mut CityState {
        &mut self.city_state
    }

    /// Notes that the one-shot event `id` has fired, once however often it is said.
    pub fn consume_one_shot(&mut self, id: &str) {
        if !self.consumed_one_shots.iter().any(|used| used == id) {
            self.consumed_one_shots.push(id.to_owned());
        }
    }

    /// The city's block arcs as far as the run has got: what the dawn, the day's events and the resistance advance,
    /// and what a block's purpose is read from.
    pub fn block_arcs(&self) -> &CityState {
        &self.city_state
    }

    /// The one-shot events this run has used, in the order they fired; `consume_one_shot()` adds to them.
    pub fn consumed_one_shots(&self) -> &[String] {
        &self.consumed_one_shots
    }

    /// The scars the run holds, each `{"id", "position", "since_day"}`: the live list, which a reader does not
    /// change; `record_scar()` adds to it.
    pub fn scars(&self) -> &[Scar] {
        &self.scars
    }

    /// Whether the run holds a scar `id` (a mark a one-off event left, kept for the rest of the run).
    pub fn has_scar(&self, id: &str) -> bool {
        self.scar_position(id).is_some()
    }

    /// Where the run recorded its scar `id`, or `Vector2.INF` when it never recorded one.
    pub fn scar_position(&self, id: &str) -> Option<Vec2> {
        self.scars
            .iter()
            .find(|scar| scar.id == id)
            .map(|scar| scar.position)
            .filter(|&position| position != Vec2::INF)
    }

    /// Every position the run recorded a scar `id` at, in the order they were recorded.
    pub fn scar_positions(&self, id: &str) -> Vec<Vec2> {
        self.scars
            .iter()
            .filter(|scar| scar.id == id)
            .map(|scar| scar.position)
            .collect()
    }

    /// Records a scar of `id` at `position` on day `since_day`, ignoring one already there (within a pixel).
    pub fn record_scar(&mut self, id: &str, position: Vec2, since_day: i64) {
        if self
            .scars
            .iter()
            .any(|scar| scar.id == id && scar.position.distance_to(position) < 1.0)
        {
            return;
        }
        self.scars.push(Scar {
            id: id.to_owned(),
            position,
            since_day,
        });
    }

    pub fn reset(&mut self) {
        // Each walk takes the state apart with no `..`: a field added later does not compile until it is in each.
        let Self {
            consumed_one_shots,
            scars,
            city_state,
            dawn_consumed_one_shots,
            dawn_scars,
            dawn_city_state,
        } = self;
        consumed_one_shots.clear();
        scars.clear();
        city_state.reset();
        dawn_consumed_one_shots.clear();
        dawn_scars.clear();
        *dawn_city_state = record([]);
    }

    pub fn photograph(&mut self) {
        let Self {
            consumed_one_shots,
            scars,
            city_state,
            dawn_consumed_one_shots,
            dawn_scars,
            dawn_city_state,
        } = self;
        dawn_consumed_one_shots.clone_from(consumed_one_shots);
        dawn_scars.clone_from(scars);
        *dawn_city_state = city_state.to_data();
    }

    pub fn give_back(&mut self) {
        let Self {
            consumed_one_shots,
            scars,
            city_state,
            dawn_consumed_one_shots,
            dawn_scars,
            dawn_city_state,
        } = self;
        consumed_one_shots.clone_from(dawn_consumed_one_shots);
        scars.clone_from(dawn_scars);
        city_state.restore(dawn_city_state);
    }

    pub fn to_data(&self) -> Json {
        let Self {
            consumed_one_shots,
            scars,
            city_state,
            dawn_consumed_one_shots,
            dawn_scars,
            dawn_city_state,
        } = self;
        record([
            ("consumed_one_shots", texts(consumed_one_shots)),
            ("scars", scars_as_data(scars)),
            ("city_state", city_state.to_data()),
            ("_dawn_consumed_one_shots", texts(dawn_consumed_one_shots)),
            ("_dawn_scars", scars_as_data(dawn_scars)),
            ("_dawn_city_state", dawn_city_state.clone()),
        ])
    }

    pub fn restore(&mut self, data: &Json) {
        let Self {
            consumed_one_shots,
            scars,
            city_state,
            dawn_consumed_one_shots,
            dawn_scars,
            dawn_city_state,
        } = self;
        *consumed_one_shots = texts_of(data.get("consumed_one_shots"));
        *scars = scars_from_data(data.get("scars"));
        city_state.restore(data.get("city_state").unwrap_or(&record([])));
        *dawn_consumed_one_shots = texts_of(data.get("_dawn_consumed_one_shots"));
        *dawn_scars = scars_from_data(data.get("_dawn_scars"));
        *dawn_city_state = cast_dawn_city_state(data.get("_dawn_city_state"));
    }

    /// [`RunState::is_one_the_game_writes`]. How far a block has come may be any number: [`CityState::restore`] says what
    /// each is taken for.
    pub(super) fn is_one_the_game_writes(&self) -> bool {
        let Self {
            consumed_one_shots: _,
            scars,
            city_state: _,
            dawn_consumed_one_shots: _,
            dawn_scars,
            dawn_city_state: _,
        } = self;
        let mut scars = scars.iter().chain(dawn_scars);
        scars.all(|scar| (1..=tuning::RUN_LENGTH_DAYS).contains(&scar.since_day))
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
        &self.completed_steps
    }

    pub fn has_completed(&self, step: i64) -> bool {
        self.completed_steps.contains(&step)
    }

    /// The timed steps that expired this run, each a contact gone for the rest of it: the live list, which a reader
    /// does not change; `fail()` adds to it.
    pub fn failed_steps(&self) -> &[i64] {
        &self.failed_steps
    }

    /// The steps completed that count toward `Tuning.RESISTANCE_GOAL`, which a pickup does not.
    pub fn progress(&self) -> i64 {
        self.progress
    }

    /// Puts the progress at `count`, as a scene recipe's last night does to offer the sabotage.
    pub fn set_progress(&mut self, count: i64) {
        self.progress = count;
    }

    /// Records `step` completed, and a point of progress with it when `counts_toward_goal`; false, and nothing
    /// changes, for a step already completed (`RunState.complete_resistance_step()`).
    pub fn complete(&mut self, step: i64, counts_toward_goal: bool) -> bool {
        if self.completed_steps.contains(&step) {
            return false;
        }
        self.completed_steps.push(step);
        if counts_toward_goal {
            self.progress += 1;
        }
        true
    }

    /// Records `step` failed; false, and nothing changes, for a step already failed
    /// (`RunState.fail_resistance_step()`).
    pub fn fail(&mut self, step: i64) -> bool {
        if self.failed_steps.contains(&step) {
            return false;
        }
        self.failed_steps.push(step);
        true
    }

    pub fn sabotage_went_through(&self) -> bool {
        self.sabotage_done
    }

    /// The last night's sabotage done (`ResistanceDirector`).
    pub fn record_the_sabotage(&mut self) {
        self.sabotage_done = true;
    }

    pub fn is_carrying_package(&self) -> bool {
        self.carrying_package
    }

    pub fn pick_up_package(&mut self) {
        self.carrying_package = true;
    }

    /// The package put down: at each dawn (`RunCalendar.begin_day()`, `ResistanceDirector.start_day()`).
    pub fn put_down_package(&mut self) {
        self.carrying_package = false;
    }

    /// A fresh run's dawn is its start: nothing done, and nothing to give back but nothing.
    pub fn reset(&mut self) {
        let Self {
            completed_steps,
            failed_steps,
            progress,
            sabotage_done,
            carrying_package,
            // The dawn is the photograph of what is left, taken below.
            dawn_completed_steps: _,
            dawn_failed_steps: _,
            dawn_progress: _,
            dawn_sabotage_done: _,
            dawn_carrying_package: _,
        } = self;
        completed_steps.clear();
        failed_steps.clear();
        *progress = 0;
        *sabotage_done = false;
        *carrying_package = false;
        self.photograph();
    }

    pub fn photograph(&mut self) {
        let Self {
            completed_steps,
            failed_steps,
            progress,
            sabotage_done,
            carrying_package,
            dawn_completed_steps,
            dawn_failed_steps,
            dawn_progress,
            dawn_sabotage_done,
            dawn_carrying_package,
        } = self;
        dawn_completed_steps.clone_from(completed_steps);
        dawn_failed_steps.clone_from(failed_steps);
        *dawn_progress = *progress;
        *dawn_sabotage_done = *sabotage_done;
        *dawn_carrying_package = *carrying_package;
    }

    pub fn give_back(&mut self) {
        let Self {
            completed_steps,
            failed_steps,
            progress,
            sabotage_done,
            carrying_package,
            dawn_completed_steps,
            dawn_failed_steps,
            dawn_progress,
            dawn_sabotage_done,
            dawn_carrying_package,
        } = self;
        completed_steps.clone_from(dawn_completed_steps);
        failed_steps.clone_from(dawn_failed_steps);
        *progress = *dawn_progress;
        *sabotage_done = *dawn_sabotage_done;
        *carrying_package = *dawn_carrying_package;
    }

    /// Whether `give_back()` would change anything.
    pub fn differs_from_dawn(&self) -> bool {
        let Self {
            completed_steps,
            failed_steps,
            progress,
            sabotage_done,
            carrying_package,
            dawn_completed_steps,
            dawn_failed_steps,
            dawn_progress,
            dawn_sabotage_done,
            dawn_carrying_package,
        } = self;
        completed_steps != dawn_completed_steps
            || failed_steps != dawn_failed_steps
            || progress != dawn_progress
            || sabotage_done != dawn_sabotage_done
            || carrying_package != dawn_carrying_package
    }

    pub fn to_data(&self) -> Json {
        let Self {
            completed_steps,
            failed_steps,
            progress,
            sabotage_done,
            carrying_package,
            dawn_completed_steps,
            dawn_failed_steps,
            dawn_progress,
            dawn_sabotage_done,
            dawn_carrying_package,
        } = self;
        record([
            ("resistance_progress", Json::Whole(*progress)),
            ("completed_resistance_steps", wholes(completed_steps)),
            ("failed_resistance_steps", wholes(failed_steps)),
            ("sabotage_done", Json::Bool(*sabotage_done)),
            ("resistance_carrying_package", Json::Bool(*carrying_package)),
            ("_dawn_completed_steps", wholes(dawn_completed_steps)),
            ("_dawn_failed_steps", wholes(dawn_failed_steps)),
            ("_dawn_progress", Json::Whole(*dawn_progress)),
            ("_dawn_sabotage_done", Json::Bool(*dawn_sabotage_done)),
            ("_dawn_carrying_package", Json::Bool(*dawn_carrying_package)),
        ])
    }

    pub fn restore(&mut self, data: &Json) {
        let Self {
            completed_steps,
            failed_steps,
            progress,
            sabotage_done,
            carrying_package,
            dawn_completed_steps,
            dawn_failed_steps,
            dawn_progress,
            dawn_sabotage_done,
            dawn_carrying_package,
        } = self;
        *progress = whole(data.get("resistance_progress")).unwrap_or(0);
        *completed_steps = wholes_of(data.get("completed_resistance_steps"));
        *failed_steps = wholes_of(data.get("failed_resistance_steps"));
        *sabotage_done = truth(data.get("sabotage_done")).unwrap_or(false);
        *carrying_package = truth(data.get("resistance_carrying_package")).unwrap_or(false);
        *dawn_completed_steps = wholes_of(data.get("_dawn_completed_steps"));
        *dawn_failed_steps = wholes_of(data.get("_dawn_failed_steps"));
        *dawn_progress = whole(data.get("_dawn_progress")).unwrap_or(0);
        *dawn_sabotage_done = truth(data.get("_dawn_sabotage_done")).unwrap_or(false);
        *dawn_carrying_package = truth(data.get("_dawn_carrying_package")).unwrap_or(false);
    }

    /// [`RunState::is_one_the_game_writes`]. A day has one task that counts at most. A step no calendar has is asked for by
    /// nobody.
    pub(super) fn is_one_the_game_writes(&self) -> bool {
        let Self {
            completed_steps: _,
            failed_steps: _,
            progress,
            sabotage_done: _,
            carrying_package: _,
            dawn_completed_steps: _,
            dawn_failed_steps: _,
            dawn_progress,
            dawn_sabotage_done: _,
            dawn_carrying_package: _,
        } = self;
        [progress, dawn_progress]
            .into_iter()
            .all(|count| (0..=tuning::RUN_LENGTH_DAYS).contains(count))
    }
}

impl AttemptSpendState {
    /// A run that has spent nothing.
    pub(crate) fn new() -> Self {
        Self {
            consumed_one_shots: Vec::new(),
            scars: Vec::new(),
            city_state: CityState::new(),
            dawn_consumed_one_shots: Vec::new(),
            dawn_scars: Vec::new(),
            dawn_city_state: record([]),
        }
    }
}

impl ResistanceRunState {
    /// Nothing done, at the dawn and now.
    pub(crate) fn new() -> Self {
        Self {
            completed_steps: Vec::new(),
            failed_steps: Vec::new(),
            progress: 0,
            sabotage_done: false,
            carrying_package: false,
            dawn_completed_steps: Vec::new(),
            dawn_failed_steps: Vec::new(),
            dawn_progress: 0,
            dawn_sabotage_done: false,
            dawn_carrying_package: false,
        }
    }
}

fn scars_as_data(scars: &[Scar]) -> Json {
    Json::List(
        scars
            .iter()
            .map(|scar| {
                let Scar {
                    id,
                    position,
                    since_day,
                } = scar;
                record([
                    ("id", Json::Text(id.clone())),
                    ("x", Json::Number(position.x())),
                    ("y", Json::Number(position.y())),
                    ("since_day", Json::Whole(*since_day)),
                ])
            })
            .collect(),
    )
}

/// Reads what `scars_as_data()` writes; a scar with a field that is no value of its kind is left out.
fn scars_from_data(data: Option<&Json>) -> Vec<Scar> {
    list(data)
        .iter()
        .filter_map(|scar| {
            Some(Scar {
                id: scar.get("id")?.as_str()?.to_owned(),
                position: Vec2 {
                    x: number(scar.get("x"))? as f32,
                    y: number(scar.get("y"))? as f32,
                },
                since_day: whole(scar.get("since_day"))?,
            })
        })
        .collect()
}

/// The dawn's copy of the blocks as read back from JSON, its numbers cast to whole ones; the keys stay as they are.
fn cast_dawn_city_state(data: Option<&Json>) -> Json {
    let Some(entries) = data.and_then(Json::as_record) else {
        return record([]);
    };
    Json::Record(
        entries
            .iter()
            .map(|(key, value)| {
                let cast =
                    list(Some(value))
                        .iter()
                        .map(|entry| {
                            record(["x", "y", "v"].map(|name| {
                                (name, Json::Whole(whole(entry.get(name)).unwrap_or(0)))
                            }))
                        })
                        .collect();
                (key.clone(), Json::List(cast))
            })
            .collect(),
    )
}

#[cfg(test)]
mod tests;
