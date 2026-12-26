//! The head of a run: its seed, its day, her nerves, and how it ended; and what else is kept from day to day.
//!
//! Replaces `src/run/run_header.gd`, `src/run/run_facts.gd`, `src/run/settled_state.gd`.

use crate::below::*;

/// Who and where a run is: its seed, the player's presentation, the calendar, nerves, how it ended and how long it
/// has been played. Nothing here is spent by an attempt, so a lost day gives none of it back (the nerve a loss
/// costs is `RunCalendar.finish_day()`'s, not a give-back).
#[derive(Clone, Debug, PartialEq)]
pub struct RunHeader {
    run_seed: i64,
    /// A run owns its presentation just as it owns its seed.
    player_is_male: bool,
    day: i64,
    nerves: i64,
    ending: Ending,
    /// Physics ticks the world has actually been moving this run — advanced by one a tick by exactly one owner,
    /// `main._physics_process()`, while a day — a section of the escape included — is walking or returning and the
    /// tree is not paused.
    play_ticks: i64,
}

impl RunHeader {
    /// The seed the city and every day's streams are drawn from (`RunCalendar.day_rng()`, `RunState.run_rng()`).
    pub fn run_seed(&self) -> i64 {
        todo!()
    }

    /// Makes `seed_value` the run's seed. `RunState.start_run()` is what begins a run on one.
    pub fn use_seed(&mut self, seed_value: i64) {
        todo!()
    }

    /// Whether the parent pushing the pram is the father, drawn from the run's own stream at its start or chosen by
    /// `--parent`.
    pub fn parent_is_father(&self) -> bool {
        todo!()
    }

    pub fn set_parent_is_father(&mut self, father: bool) {
        todo!()
    }

    /// The calendar day, 1 to `Tuning.RUN_LENGTH_DAYS`; it stays on the last one while the escape is walked.
    pub fn day(&self) -> i64 {
        todo!()
    }

    /// Puts the run on `for_day`: the calendar's won day (`RunCalendar.finish_day()`) and `--day`.
    pub fn set_day(&mut self, for_day: i64) {
        todo!()
    }

    pub fn nerves(&self) -> i64 {
        todo!()
    }

    /// The nerves left: what a loss spends and a won day gives back (`RunCalendar`), and `--nerves`.
    pub fn set_nerves(&mut self, count: i64) {
        todo!()
    }

    /// How the run ended, `NONE` while it goes on.
    pub fn ending(&self) -> Ending {
        todo!()
    }

    pub fn set_ending(&mut self, which: Ending) {
        todo!()
    }

    /// The physics ticks the world has moved this run (`_play_ticks` says how they are counted).
    pub fn play_ticks(&self) -> i64 {
        todo!()
    }

    /// One more tick of a day walking, from its one owner, `main._physics_process()`.
    pub fn count_a_play_tick(&mut self) {
        todo!()
    }

    /// Puts back the ticks a run had played, which going back to a checkpoint keeps
    /// (`RunCalendar._go_back_to_the_checkpoint()`).
    pub fn set_play_ticks(&mut self, ticks: i64) {
        todo!()
    }

    /// `play_ticks()` in seconds, at the physics tick rate (`Engine.physics_ticks_per_second`): what the ending
    /// screen shows (`RunState.format_clock()`) and what the save holds. A function rather than a field, since a
    /// part declares each field once in its data (`tests/test_run_state.gd`).
    pub fn play_seconds(&self) -> f64 {
        todo!()
    }

    /// Back to day 1 with every nerve and no ending. The seed and the presentation are the run's identity and are
    /// set by `RunState.start_run()`, not here.
    pub fn reset(&mut self) {
        todo!()
    }

    pub fn to_data(&self) -> Json {
        todo!()
    }

    pub fn restore(&mut self, data: &Json) {
        todo!()
    }
}

/// The run's facts that ride beside the `"state"` snapshot, each read with a default for its absence so a save from
/// a build that never wrote it still loads: which section of the escape the run is in, the alley tiles the
/// resistance has used and the park barriers may stand around. Nothing here is photographed or given back by a lost
/// day.
#[derive(Clone, Debug, PartialEq)]
pub struct RunFacts {
    /// Which section of the escape this run is in, as a `DaySpec.Section` — `0` (`NONE`) for every one of the
    /// fourteen days, `BUILDING` or `CITY` once a won day 14 with every task complete has handed over to it.
    escape_section: i64,
    /// Alley tiles a completed pickup step's chalk mark stood at, this run — read by
    /// `ResistanceDirector._pick_reachable()` and `_nearest_alley_within()` so a later mark never relocates onto,
    /// or starts on, the same alley while another eligible one is still in reach (M177).
    completed_resistance_alley_tiles: Vec<Cell>,
    /// The one calm area barriers ever stand around this run, once she has used it — `(-1, -1)` until one is.
    fenced_park: Cell,
    /// The act that chose `_fenced_park`.
    fenced_park_act: i64,
    /// How long the day that ended last lasted, in seconds (`DayEnd.lasted_seconds()`): the segment the ending
    /// screen shows beside the run's total, kept with the run so a saved ending opened again shows it too.
    last_day_seconds: f64,
    /// Whether the run was ever resumed from a save written while a day was being walked.
    reloaded_mid_day: bool,
}

impl RunFacts {
    /// Which section of the escape the run is in, a `DaySpec.Section` as an `int` (`_escape_section`).
    pub fn escape_section(&self) -> i64 {
        todo!()
    }

    /// Puts the run in `section`: `main` as a section begins, `RunCalendar` (`NONE`) as the run ends.
    pub fn set_escape_section(&mut self, section: i64) {
        todo!()
    }

    /// The alley tiles completed pickups' marks stood at this run, the live list, which a reader does not change;
    /// `record_completed_alley_tile()` adds to it.
    pub fn completed_resistance_alley_tiles(&self) -> &[Cell] {
        todo!()
    }

    /// The one calm area barriers stand around this run, or `Vector2i(-1, -1)` until she has used one.
    pub fn fenced_park(&self) -> Cell {
        todo!()
    }

    /// The act that chose `fenced_park()`.
    pub fn fenced_park_act(&self) -> i64 {
        todo!()
    }

    /// The length of the day that ended last in seconds, negative for none (`_last_day_seconds`).
    pub fn last_day_seconds(&self) -> f64 {
        todo!()
    }

    /// Whether the run's total play time is short because a reload cut a day being walked (`_reloaded_mid_day`):
    /// what a screen that shows the total asks.
    pub fn total_time_is_short(&self) -> bool {
        todo!()
    }

    /// Records that the run was resumed from a save written mid-walk: `GameSave` as it reads such a save, and
    /// `RunCalendar` as it puts the flag back after restoring a checkpoint's dawn.
    pub fn note_a_reload_mid_day(&mut self) {
        todo!()
    }

    /// Records the day that just ended: `main._on_day_finished()` is the one caller.
    pub fn set_last_day_seconds(&mut self, seconds: f64) {
        todo!()
    }

    pub fn reset(&mut self) {
        todo!()
    }

    /// Records a tile a pickup's mark stood at when its step completed, ignoring one already recorded.
    /// `ResistanceDirector._on_contact_completed()` is the one caller.
    pub fn record_completed_alley_tile(&mut self, tile: Cell) {
        todo!()
    }

    pub fn remember_fenced_park(&mut self, block: Cell, act: i64) {
        todo!()
    }

    pub fn to_data(&self) -> Json {
        todo!()
    }

    pub fn restore(&mut self, data: &Json) {
        todo!()
    }
}

/// The calm block she settled in on each day, so the next day's calm ground is somewhere else. Not photographed:
/// `RunCalendar.finish_day()` erases the lost day's own entry, which is what a retry has to forget.
#[derive(Clone, Debug, PartialEq)]
pub struct SettledState {
    /// The calm block the baby actually went to sleep in, per day: `day -> Vector2i`.
    settled_in: OrderedMap<i64, Cell>,
}

impl SettledState {
    /// Where she settled on `on_day`, or `Vector2i(-1, -1)` for a day she has not.
    pub fn block_on(&self, on_day: i64) -> Option<Cell> {
        todo!()
    }

    /// Keeps `block` as where she settled on `on_day`, unless that day already has one: the record is written once
    /// (`RunCalendar.remember_where_she_settled()`).
    pub fn remember(&mut self, on_day: i64, block: Cell) -> bool {
        todo!()
    }

    /// Forgets where she settled on `on_day`, which a lost day's retry has to (`RunCalendar.finish_day()`).
    pub fn forget(&mut self, on_day: i64) {
        todo!()
    }

    pub fn reset(&mut self) {
        todo!()
    }

    pub fn to_data(&self) -> Json {
        todo!()
    }

    pub fn restore(&mut self, data: &Json) {
        todo!()
    }
}
