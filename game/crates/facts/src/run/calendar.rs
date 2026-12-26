//! The days of a run: a day begun and finished, a nerve lost and won back, the checkpoint a loss goes back to.
//!
//! **The lines of the run log** (`calm`, `nerve`, `ending`) are told to the `RunTrace` a call is handed, word for word as the
//! old file has them, at the place it has them.
//!
//! Replaces `src/run/run_calendar.gd`.

use crate::below::*;

/// The run's calendar: which day and act it is, what a day's attempt begins with and ends in, the nerves a loss
/// spends, the checkpoint a normal run goes back to, and the day's random streams.
#[derive(Clone, Debug, PartialEq)]
pub struct RunCalendar {
    /// Whether this run is in hard mode, chosen once on the title's Hard Mode checkbox as a new game begins and
    /// fixed for the rest of the run.
    hard_mode: bool,
    /// The run as it stood at the dawn of the latest checkpoint day it has reached — days 4, 8 and 12, the first
    /// days of acts II, III and IV, read off `Tuning.ACT_START_DAYS` — in exactly the shape the save carries the
    /// run (`RunStateRegistry.run_data()`), or `{}` before day 4.
    checkpoint: Option<Json>,
}

impl RunState {
    /// Whether this run is in hard mode (`_hard_mode` says what that is).
    pub fn in_hard_mode(&self) -> bool {
        todo!()
    }

    /// The run as it stood at the dawn of its latest checkpoint day, or `{}` (`_checkpoint`): the record itself,
    /// which a reader does not change.
    pub fn checkpoint(&self) -> Option<&Json> {
        todo!()
    }

    /// Puts back the mode a save holds, with no line in the run log: `GameSave` reading a run, and
    /// `RunState.start_run()` beginning one in normal mode. A new game's choice is `choose_mode()`.
    pub fn restore_mode(&mut self, hard: bool) {
        todo!()
    }

    /// Puts back the checkpoint a save holds (`GameSave`), or none for a run just begun (`RunState`).
    pub fn restore_checkpoint(&mut self, kept: Option<&Json>) {
        todo!()
    }

    /// The calendar day, the header's (`RunHeader.day()`), for whoever walks the days with the calendar alone
    /// (`DayDirector`).
    pub fn day(&self) -> i64 {
        todo!()
    }

    /// Every calm area she has used so far this act, most recent first, today excluded. The act, not last night.
    /// Remembering one night spoils one park, which makes day 2 a fresh decision and day 3 the same decision as day
    /// 1.
    pub fn settled_this_act(&self) -> Vec<Cell> {
        todo!()
    }

    /// Called when the baby falls asleep, with the calm block she is standing in. The one place the city learns
    /// anything about how the player actually played.
    pub fn remember_where_she_settled(&mut self, block: Cell, trace: &mut RunTrace) {
        todo!()
    }

    /// Begin an attempt at today — the first try of a day, or a retry bought with a nerve.
    pub fn begin_day(&mut self, news: &mut Vec<RunNews>, trace: &mut RunTrace) {
        todo!()
    }

    /// Fixes a new game's mode, from the title's checkbox as it is dismissed (`main._on_title_start()`) or from
    /// `--hard`. A hard run keeps no checkpoint, so one a `--day` boot already took behind the title is dropped
    /// with the choice.
    pub fn choose_mode(&mut self, hard: bool, trace: &mut RunTrace) {
        todo!()
    }

    /// Whether losing the attempt now under way spends the run's last nerve and sends a normal run back to its
    /// checkpoint — asked by `main` before `finish_day()`, which is what actually goes back, so the screen that
    /// follows can say where she is going. Hard mode never goes back: its last nerve is the bad ending.
    pub fn a_loss_goes_back_to_the_checkpoint(&self) -> bool {
        todo!()
    }

    /// Record the outcome of the day. Returns true if the run continues. `spec` says what this day costs and
    /// settles, and an ordinary day is what no `spec` means.
    /// The old default of `spec`: `null`.
    pub fn finish_day(
        &mut self,
        result: DayResult,
        spec: Option<&DaySpec>,
        news: &mut Vec<RunNews>,
        trace: &mut RunTrace,
    ) -> bool {
        todo!()
    }

    /// A won day gives a hard run nothing back. Nerves are restart pacing, so this is where Hard Mode's difference
    /// lives; nothing during a day reads the mode.
    pub fn regain_a_nerve_for_a_won_day(&mut self, news: &mut Vec<RunNews>) {
        todo!()
    }

    pub fn current_act(&self) -> i64 {
        todo!()
    }

    pub fn is_final_day(&self) -> bool {
        todo!()
    }

    /// Reaching the goal is the qualification; the sabotage is the act. Both are required, so a player who does the
    /// legwork and then skips the last night gets the neutral ending.
    pub fn earned_good_ending(&self) -> bool {
        todo!()
    }

    /// Deterministic RNG for one day. `stream` separates independent consumers: without it, two systems asking for
    /// "the day's RNG" would both start from the same seed and their first rolls would move together, which is a
    /// correlation nobody asked for.
    /// The old default of `day_index`: `-1`.
    /// The old default of `stream`: `"events"`.
    pub fn day_rng(&self, day_index: i64, stream: &str) -> Random {
        todo!()
    }
}
