//! A run: everything that is kept from one day to the next.
//!
//! Replaces `src/run/run_state.gd`.

use crate::below::*;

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
        todo!()
    }

    /// Everything the save holds of the run: each part under its own key, in the order the old registry has them
    /// (header, resistance, attempt and settled together under `"state"`; the keys of the facts beside it; posters,
    /// pelican and hints beside it, each under a key of its own). The save
    /// of the old game and of this one are the same text. Old name: `RunStateRegistry.run_data()`.
    pub fn run_data(&self) -> Json {
        todo!()
    }

    /// Reads what `run_data()` gives, an old save's as well. A key that is missing leaves its part as a new run has it.
    pub fn restore_run_data(&mut self, data: &Json) {
        todo!()
    }

    /// Keeps the run as it stands at this dawn, for an attempt that is begun again (`give_back()`). Each part keeps what
    /// an attempt spends and nothing else. Old name: `RunStateRegistry.photograph()`.
    pub fn photograph(&mut self) {
        todo!()
    }

    /// Puts back what `photograph()` kept.
    pub fn give_back(&mut self) {
        todo!()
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
        todo!()
    }

    /// The run's calendar over its parts (`_calendar` says what it holds).
    pub fn calendar(&self) -> &RunCalendar {
        todo!()
    }

    /// What the resistance has done this run.
    pub fn resistance(&self) -> &ResistanceRunState {
        todo!()
    }

    /// What an attempt spends and a lost day gives back: the one-shots, the scars, the block arcs.
    pub fn attempt_spend(&self) -> &AttemptSpendState {
        todo!()
    }

    /// How many times each thought-bubble hint has shown this run.
    pub fn hints(&self) -> &HintLedger {
        todo!()
    }

    /// The facts that ride beside the save's snapshot: the escape's section, the alley tiles, the park.
    pub fn facts(&self) -> &RunFacts {
        todo!()
    }

    /// What is on the city's walls (`_posters`).
    pub fn posters(&self) -> &PosterState {
        todo!()
    }

    /// The run's pelican bag (`_pelican`).
    pub fn pelican(&self) -> &PelicanState {
        todo!()
    }

    /// `%d:%02d.%03d` — minutes, seconds, milliseconds — the one format a run's own length is ever shown in: the
    /// ending screens (`SummaryModel.ending()`, the escape's epilogue, `SummaryModel.epilogue()`) and the run log.
    /// A still number, so the millisecond is kept. The escape's live clock is not this: it ticks on screen, and a
    /// screen cannot show a thousandth, so it reads `format_clock_hundredths()`.
    pub fn format_clock(seconds: f64) -> String {
        todo!()
    }

    /// `%d:%02d.%02d` — minutes, seconds, hundredths — the escape's live clock in the HUD. Truncates like
    /// `format_clock_seconds()`, so a remaining time of 59.999 shows 59.99 — a countdown never reads higher than
    /// what is left. A tried precision: the hundredth changes on almost every frame at 60 fps and on every frame at
    /// 30 fps.
    pub fn format_clock_hundredths(seconds: f64) -> String {
        todo!()
    }

    /// `%d:%02d` — minutes and seconds, no millisecond term — the day clock's own shape wherever it is shown: the
    /// HUD corner while a day runs (`hud.gd`'s `_on_day_time_changed()`) and the day summary once it ends
    /// (`SummaryModel.day_over()`). Truncates rather than rounds, matching the HUD's own `int(remaining)` so a
    /// value read from the same clock a frame apart never disagrees by a second.
    pub fn format_clock_seconds(seconds: f64) -> String {
        todo!()
    }

    /// Begin a fresh run. Pass a seed to reproduce a previous city, or it is always handed in: whoever begins a run draws it.
    /// The old default of `seed_value`: `0`.
    pub fn start_run(&mut self, seed_value: i64, news: &mut Vec<RunNews>) {
        todo!()
    }

    /// Records a permanent mark, ignoring duplicates from the same spot.
    pub fn add_scar(&mut self, id: &str, position: Vec2) {
        todo!()
    }

    pub fn has_joined_resistance(&self) -> bool {
        todo!()
    }

    /// Whether the neighbor was taken in day 10's raid: the raid's day is behind her and its warning is not among
    /// the steps she completed on a day she won — skipped, failed or never offered, "the same sealed door, for the
    /// worse reason". Read by the wanted notice, which crosses out the neighbor's face (`PosterArt.part_for()`).
    /// Derived rather than saved, so a lost day gives it back with the step.
    pub fn neighbor_was_taken(&self) -> bool {
        todo!()
    }

    /// Whether the final sabotage is on offer at all.
    pub fn sabotage_available(&self) -> bool {
        todo!()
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
        todo!()
    }

    /// A timed step that expired. The contact is gone for the rest of the run.
    pub fn fail_resistance_step(&mut self, step: i64, news: &mut Vec<RunNews>) {
        todo!()
    }

    /// Independent reproducible choices whose lifetime is the whole run, rather than one day. Keeping presentation
    /// off the city/day streams preserves every seeded gameplay layout.
    pub fn run_rng(&self, stream: &str) -> Random {
        todo!()
    }

    /// Whether `data` carries every key this build's `run_data()` writes under `"state"` — the keys come from the
    /// parts, so a field a part gains is required of a save the moment it is written.
    pub fn snapshot_is_complete(&self, data: &Json) -> bool {
        todo!()
    }
}

impl Default for RunState {
    fn default() -> Self {
        Self::new()
    }
}
