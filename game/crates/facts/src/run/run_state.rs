//! A run: everything that is kept from one day to the next.
//!
//! Replaces `src/run/run_state.gd`.

use crate::below::*;
use crate::record::{Form, NotRead, RUN_FORM, Reading, Recorded, merge, record};

/// Owns the state of a run: the seed, the calendar, nerves and resistance progress. Determinism contract
/// (docs/ARCHITECTURE.md): nothing gameplay-relevant may call the global `randi()`. The city's layout is generated
/// from `header().run_seed()`, a day's events come from `calendar().day_rng()`, and a stream of the run's own from
/// `run_rng()`.
#[derive(Clone, Debug, PartialEq)]
pub struct RunState {
    header: RunHeader,
    resistance: ResistanceRunState,
    attempt_spend: AttemptSpendState,
    /// Where she settled each day; only the calendar asks it (`RunCalendar.settled_this_act()`).
    settled: SettledState,
    facts: RunFacts,
    /// What is pasted on the city's walls and how many sheets she has torn — see `PosterState`.
    posters: PosterState,
    /// How many cyclists the run has drawn from its one pelican bag — see `PelicanState`.
    pelican: PelicanState,
    /// How many times each thought-bubble hint has shown, photographed and given back with a lost attempt, and a
    /// top-level save key of its own so an older save loads with none shown.
    hints: HintLedger,
    /// The run's calendar over those parts: the day and act, a day's attempt begun and ended, the mode and the
    /// checkpoint, the day's random streams (`RunCalendar`).
    calendar: RunCalendar,
}

impl RunState {
    /// A run that has not begun, on day 1.
    pub fn new() -> Self {
        Self {
            header: RunHeader::new(),
            resistance: ResistanceRunState::new(),
            attempt_spend: AttemptSpendState::new(),
            settled: SettledState::new(),
            facts: RunFacts::new(),
            posters: PosterState::new(),
            pelican: PelicanState::new(),
            hints: HintLedger::new(),
            calendar: RunCalendar::new(),
        }
    }

    /// Everything the save holds of the run: each part under its own key, in the order the old registry has them
    /// (header, resistance, attempt and settled together under `"state"`; the keys of the facts beside it; posters,
    /// pelican and hints beside it, each under a key of its own). The save
    /// of the old game and of this one are the same text. Old name: `RunStateRegistry.run_data()`.
    pub fn run_data(&self) -> Json {
        // Every walk over the parts takes the run apart with no `..`, so that a part added later does not compile until
        // each walk has said what it does with it.
        let Self {
            // These four are under "state" (`state_data()`).
            header: _,
            resistance: _,
            attempt_spend: _,
            settled: _,
            facts,
            posters,
            pelican,
            hints,
            // The mode and the checkpoint stand in the save's file beside the run, not in the run's data.
            calendar: _,
        } = self;
        let mut data = OrderedMap::new();
        merge(&mut data, facts.to_data());
        data.insert("posters".to_owned(), posters.to_data());
        data.insert("pelican".to_owned(), pelican.to_data());
        data.insert("hints".to_owned(), hints.to_data());
        data.insert("state".to_owned(), Json::Record(self.state_data()));
        Json::Record(data)
    }

    /// Reads what `run_data()` gives, an old save's as well. A key that is missing leaves its part as a new run has it.
    pub fn restore_run_data(&mut self, data: &Json) {
        let Self {
            header,
            resistance,
            attempt_spend,
            settled,
            facts,
            posters,
            pelican,
            hints,
            // The save's file holds the mode and the checkpoint; its reader puts them back (`restore_mode()`,
            // `restore_checkpoint()`).
            calendar: _,
        } = self;
        let nothing = record([]);
        let state = data.get("state").unwrap_or(&nothing);
        header.restore(state);
        resistance.restore(state);
        attempt_spend.restore(state);
        settled.restore(state);
        // Each rider is reset first, so a save that holds no record under its key leaves it where a new run holds it.
        facts.reset();
        facts.restore(data);
        posters.reset();
        if let Some(found) = nested(data, "posters", &nothing) {
            posters.restore(found);
        }
        pelican.reset();
        if let Some(found) = nested(data, "pelican", &nothing) {
            pelican.restore(found);
        }
        hints.reset();
        if let Some(found) = nested(data, "hints", &nothing) {
            hints.restore(found);
        }
    }

    /// Whether every number is one the game could have written: what a save that was damaged or changed by hand may not hold.
    /// Past these a run cannot be played: a day a million million days on makes its city for ever, and so many nerves have
    /// no room on the screen. Each part says it of its own.
    pub fn is_one_the_game_writes(&self) -> bool {
        let Self {
            header,
            resistance,
            attempt_spend,
            settled,
            facts,
            posters,
            pelican,
            hints,
            // It holds no number of its own, and the checkpoint is a run by itself.
            calendar: _,
        } = self;
        header.is_one_the_game_writes()
            && resistance.is_one_the_game_writes()
            && attempt_spend.is_one_the_game_writes()
            && settled.is_one_the_game_writes()
            && facts.is_one_the_game_writes()
            && posters.is_one_the_game_writes()
            && pelican.is_one_the_game_writes()
            && hints.is_one_the_game_writes()
    }

    /// Keeps the run as it stands at this dawn, for an attempt that is begun again (`give_back()`). Each part keeps what
    /// an attempt spends and nothing else. Old name: `RunStateRegistry.photograph()`.
    pub fn photograph(&mut self) {
        let Self {
            // Who and where the run is, where she settled and the facts beside the snapshot are not an attempt's to
            // spend, and the calendar holds the dawn of the checkpoint itself.
            header: _,
            resistance,
            attempt_spend,
            settled: _,
            facts: _,
            posters,
            pelican,
            hints,
            calendar: _,
        } = self;
        resistance.photograph();
        attempt_spend.photograph();
        posters.photograph();
        pelican.photograph();
        hints.photograph();
    }

    /// Puts back what `photograph()` kept.
    pub fn give_back(&mut self) {
        let Self {
            // The same parts as `photograph()`.
            header: _,
            resistance,
            attempt_spend,
            settled: _,
            facts: _,
            posters,
            pelican,
            hints,
            calendar: _,
        } = self;
        resistance.give_back();
        attempt_spend.give_back();
        posters.give_back();
        pelican.give_back();
        hints.give_back();
    }

    pub fn header_mut(&mut self) -> &mut RunHeader {
        &mut self.header
    }

    pub fn resistance_mut(&mut self) -> &mut ResistanceRunState {
        &mut self.resistance
    }

    pub fn attempt_spend_mut(&mut self) -> &mut AttemptSpendState {
        &mut self.attempt_spend
    }

    pub fn settled_mut(&mut self) -> &mut SettledState {
        &mut self.settled
    }

    pub fn facts_mut(&mut self) -> &mut RunFacts {
        &mut self.facts
    }

    pub fn posters_mut(&mut self) -> &mut PosterState {
        &mut self.posters
    }

    pub fn pelican_mut(&mut self) -> &mut PelicanState {
        &mut self.pelican
    }

    pub fn hints_mut(&mut self) -> &mut HintLedger {
        &mut self.hints
    }

    pub fn calendar_mut(&mut self) -> &mut RunCalendar {
        &mut self.calendar
    }

    /// Who and where the run is: its seed, the parent, the day, the nerves, the ending, its play time.
    pub fn header(&self) -> &RunHeader {
        &self.header
    }

    /// The run's calendar over its parts (`_calendar` says what it holds).
    pub fn calendar(&self) -> &RunCalendar {
        &self.calendar
    }

    /// What the resistance has done this run.
    pub fn resistance(&self) -> &ResistanceRunState {
        &self.resistance
    }

    /// What an attempt spends and a lost day gives back: the one-shots, the scars, the block arcs.
    pub fn attempt_spend(&self) -> &AttemptSpendState {
        &self.attempt_spend
    }

    /// How many times each thought-bubble hint has shown this run.
    pub fn hints(&self) -> &HintLedger {
        &self.hints
    }

    /// The facts that ride beside the save's snapshot: the escape's section, the alley tiles, the park.
    pub fn facts(&self) -> &RunFacts {
        &self.facts
    }

    /// What is on the city's walls (`_posters`).
    pub fn posters(&self) -> &PosterState {
        &self.posters
    }

    /// The run's pelican bag (`_pelican`).
    pub fn pelican(&self) -> &PelicanState {
        &self.pelican
    }

    /// `%d:%02d.%03d` — minutes, seconds, milliseconds — the one format a run's own length is ever shown in: the
    /// ending screens (`SummaryModel.ending()`, the escape's epilogue, `SummaryModel.epilogue()`) and the run log.
    /// A still number, so the millisecond is kept. The escape's live clock is not this: it ticks on screen, and a
    /// screen cannot show a thousandth, so it reads `format_clock_hundredths()`.
    pub fn format_clock(seconds: f64) -> String {
        let total_ms = (seconds * 1000.0).round() as i64;
        let total_seconds = total_ms / 1000;
        format!(
            "{}:{:02}.{:03}",
            total_seconds / 60,
            total_seconds % 60,
            total_ms % 1000
        )
    }

    /// `%d:%02d.%02d` — minutes, seconds, hundredths — the escape's live clock in the HUD. Truncates like
    /// `format_clock_seconds()`, so a remaining time of 59.999 shows 59.99 — a countdown never reads higher than
    /// what is left. A tried precision: the hundredth changes on almost every frame at 60 fps and on every frame at
    /// 30 fps.
    pub fn format_clock_hundredths(seconds: f64) -> String {
        let total_cs = (seconds * 100.0 + 0.0001) as i64;
        let total_seconds = total_cs / 100;
        format!(
            "{}:{:02}.{:02}",
            total_seconds / 60,
            total_seconds % 60,
            total_cs % 100
        )
    }

    /// `%d:%02d` — minutes and seconds, no millisecond term — the day clock's own shape wherever it is shown: the
    /// HUD corner while a day runs (`hud.gd`'s `_on_day_time_changed()`) and the day summary once it ends
    /// (`SummaryModel.day_over()`). Truncates rather than rounds, matching the HUD's own `int(remaining)` so a
    /// value read from the same clock a frame apart never disagrees by a second.
    pub fn format_clock_seconds(seconds: f64) -> String {
        let total_seconds = seconds as i64;
        format!("{}:{:02}", total_seconds / 60, total_seconds % 60)
    }

    /// Begins a fresh run on the seed `seed_value`, which whoever begins it draws or is given.
    pub fn start_run(&mut self, seed_value: i64) {
        self.header.use_seed(seed_value);
        let father = self.run_rng("player-presentation").randi_range(0, 1) == 1;
        self.header.set_parent_is_father(father);
        self.reset_the_parts();
        // A fresh run is a normal run with nothing to go back to but its own day 1 until the title says otherwise.
        self.restore_mode(false);
        self.restore_checkpoint(None);
    }

    /// Records a permanent mark, ignoring duplicates from the same spot.
    pub fn add_scar(&mut self, id: &str, position: Vec2) {
        self.attempt_spend
            .record_scar(id, position, self.header.day());
    }

    pub fn has_joined_resistance(&self) -> bool {
        self.resistance.progress() > 0
    }

    /// Whether the neighbor was taken in day 10's raid: the raid's day is behind her and its warning is not among
    /// the steps she completed on a day she won — skipped, failed or never offered, "the same sealed door, for the
    /// worse reason". Read by the wanted notice, which crosses out the neighbor's face (`PosterArt.part_for()`).
    /// Derived rather than saved, so a lost day gives it back with the step.
    pub fn neighbor_was_taken(&self) -> bool {
        if self.header.day() <= rows::resistance_steps::NEIGHBOR_DAY {
            return false;
        }
        rows::resistance_steps::warning_step()
            .is_some_and(|warning| !self.resistance.has_completed(warning.index))
    }

    /// Whether the final sabotage is on offer at all.
    pub fn sabotage_available(&self) -> bool {
        self.resistance.progress() >= tuning::RESISTANCE_GOAL
    }

    /// `counts_toward_goal` is false for a pickup — the note is not the errand, only the perform half is, so
    /// `Tuning.RESISTANCE_GOAL` must not see the mark as well as the task it unlocked.
    /// The old default of `counts_toward_goal`: `true`.
    pub fn complete_resistance_step(
        &mut self,
        step: i64,
        counts_toward_goal: bool,
        news: &mut Vec<RunNews>,
    ) {
        if !self.resistance.complete(step, counts_toward_goal) {
            return;
        }
        if counts_toward_goal {
            news.push(RunNews::ResistanceProgressChanged(
                self.resistance.progress(),
            ));
        }
        news.push(RunNews::ResistanceStepCompleted(step));
    }

    /// A timed step that expired. The contact is gone for the rest of the run.
    pub fn fail_resistance_step(&mut self, step: i64, news: &mut Vec<RunNews>) {
        if !self.resistance.fail(step) {
            return;
        }
        news.push(RunNews::ResistanceStepFailed(step));
    }

    /// Independent reproducible choices whose lifetime is the whole run, rather than one day. Keeping presentation
    /// off the city/day streams preserves every seeded gameplay layout.
    pub fn run_rng(&self, stream: &str) -> Random {
        Random::new(base::hash::hash_text(&format!(
            "{}:run:{stream}",
            self.header.run_seed()
        )))
    }

    /// Whether `data` carries every key this build's `run_data()` writes under `"state"` — the keys come from the
    /// parts, so a field a part gains is required of a save the moment it is written.
    pub fn snapshot_is_complete(&self, data: &Json) -> bool {
        self.state_data().keys().all(|key| data.get(key).is_some())
    }
}

impl Default for RunState {
    fn default() -> Self {
        Self::new()
    }
}

impl RunState {
    /// Puts every part where a run that has just begun holds it, the seed and the parent apart.
    pub(super) fn reset_the_parts(&mut self) {
        let Self {
            header,
            resistance,
            attempt_spend,
            settled,
            facts,
            posters,
            pelican,
            hints,
            // Its mode and checkpoint are put back by whoever begins a run (`start_run()`), and a run sent back keeps
            // them.
            calendar: _,
        } = self;
        header.reset();
        resistance.reset();
        attempt_spend.reset();
        settled.reset();
        facts.reset();
        posters.reset();
        pelican.reset();
        hints.reset();
    }

    /// Where she settled each day, which the calendar asks.
    pub(super) fn settled(&self) -> &SettledState {
        &self.settled
    }

    /// The flat `"state"` of the save: the header, the resistance, what an attempt spends and where she settled.
    fn state_data(&self) -> OrderedMap<String, Json> {
        let Self {
            header,
            resistance,
            attempt_spend,
            settled,
            // These stand beside "state", under keys of their own (`run_data()`), and the calendar nowhere.
            facts: _,
            posters: _,
            pelican: _,
            hints: _,
            calendar: _,
        } = self;
        let mut state = OrderedMap::new();
        merge(&mut state, header.to_data());
        merge(&mut state, resistance.to_data());
        merge(&mut state, attempt_spend.to_data());
        merge(&mut state, settled.to_data());
        state
    }
}

/// What stands under `key`, `nothing` where the save has none; none where it holds no record, which leaves the part
/// as its reset left it.
fn nested<'a>(data: &'a Json, key: &str, nothing: &'a Json) -> Option<&'a Json> {
    match data.get(key) {
        None => Some(nothing),
        Some(found @ Json::Record(_)) => Some(found),
        Some(_) => None,
    }
}

impl Recorded for RunState {
    const FORM: &'static Form = &RUN_FORM;

    /// The one field: the text of the save's run, which the old game writes with its keys sorted.
    fn to_json(&self) -> Json {
        record([("data", Json::Text(self.run_data().write("", true)))])
    }

    fn from_json(value: &Json, _over: &Reading<'_>) -> Result<Self, NotRead> {
        Self::read_result(value)
    }
}

impl RunState {
    /// The run a file's value holds. It needs nothing that is read before it.
    fn read_result(value: &Json) -> Result<Self, NotRead> {
        let fault = |why: &str| NotRead {
            at: "value.data".to_owned(),
            why: why.to_owned(),
        };
        let text = value
            .get("data")
            .and_then(Json::as_str)
            .ok_or_else(|| fault("no text"))?;
        let data = Json::parse(text).map_err(|found| fault(&found.what))?;
        let mut run = Self::new();
        run.restore_run_data(&data);
        Ok(run)
    }
}

#[cfg(test)]
mod tests;
