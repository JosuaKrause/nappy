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
        self.calendar().hard_mode
    }

    /// The run as it stood at the dawn of its latest checkpoint day, or `{}` (`_checkpoint`): the record itself,
    /// which a reader does not change.
    pub fn checkpoint(&self) -> Option<&Json> {
        self.calendar().checkpoint.as_ref()
    }

    /// Puts back the mode a save holds, with no line in the run log: `GameSave` reading a run, and
    /// `RunState.start_run()` beginning one in normal mode. A new game's choice is `choose_mode()`.
    pub fn restore_mode(&mut self, hard: bool) {
        self.calendar_mut().hard_mode = hard;
    }

    /// Puts back the checkpoint a save holds (`GameSave`), or none for a run just begun (`RunState`).
    pub fn restore_checkpoint(&mut self, kept: Option<&Json>) {
        // An empty record is the old `{}`: checkpoint zero, which nothing stores.
        self.calendar_mut().checkpoint = kept
            .filter(|kept| kept.as_record().is_some_and(|entries| !entries.is_empty()))
            .cloned();
    }

    /// The calendar day, the header's (`RunHeader.day()`), for whoever walks the days with the calendar alone
    /// (`DayDirector`).
    pub fn day(&self) -> i64 {
        self.header().day()
    }

    /// Every calm area she has used so far this act, most recent first, today excluded. The act, not last night.
    /// Remembering one night spoils one park, which makes day 2 a fresh decision and day 3 the same decision as day
    /// 1.
    pub fn settled_this_act(&self) -> Vec<Cell> {
        let day = self.header().day();
        let start = tuning::ACT_START_DAYS[(tuning::act_for_day(day) - 1) as usize];
        let mut used: Vec<Cell> = Vec::new();
        for past in (start..day).rev() {
            if let Some(block) = self.settled().block_on(past)
                && block.x >= 0
                && !used.contains(&block)
            {
                used.push(block);
            }
        }
        used
    }

    /// Called when the baby falls asleep, with the calm block she is standing in. The one place the city learns
    /// anything about how the player actually played.
    pub fn remember_where_she_settled(&mut self, block: Cell, trace: &mut RunTrace) {
        let day = self.header().day();
        if !self.settled_mut().remember(day, block) {
            return;
        }
        trace.note(
            "calm",
            format!(
                "settled in the calm block {}; tomorrow will know",
                base::run_trace::tile(block)
            ),
        );
    }

    /// Begin an attempt at today — the first try of a day, or a retry bought with a nerve.
    pub fn begin_day(&mut self, news: &mut Vec<RunNews>, trace: &mut RunTrace) {
        // The package is put down first, so what a loss gives back is a pram that is not yet heavy rather than whatever
        // the last attempt ended carrying.
        self.resistance_mut().put_down_package();
        self.photograph();
        self.keep_a_checkpoint_if_one_is_due(trace);
    }

    /// Fixes a new game's mode, from the title's checkbox as it is dismissed (`main._on_title_start()`) or from
    /// `--hard`. A hard run keeps no checkpoint, so one a `--day` boot already took behind the title is dropped
    /// with the choice.
    pub fn choose_mode(&mut self, hard: bool, trace: &mut RunTrace) {
        self.calendar_mut().hard_mode = hard;
        if hard {
            self.calendar_mut().checkpoint = None;
        }
        let (mode, last_nerve) = if hard {
            ("hard mode", "the last nerve ends the run")
        } else {
            (
                "normal mode",
                "the last nerve goes back to the latest checkpoint",
            )
        };
        trace.note("nerve", format!("{mode}: {last_nerve}"));
    }

    /// Whether losing the attempt now under way spends the run's last nerve and sends a normal run back to its
    /// checkpoint — asked by `main` before `finish_day()`, which is what actually goes back, so the screen that
    /// follows can say where she is going. Hard mode never goes back: its last nerve is the bad ending.
    pub fn a_loss_goes_back_to_the_checkpoint(&self) -> bool {
        !self.calendar().hard_mode && self.header().nerves() <= 1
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
        // What a day costs and settles where no `spec` says: a loss costs a nerve and gives the attempt back, a win
        // regains one and leads nowhere.
        let hard = self.calendar().hard_mode;
        let costs = spec.is_none_or(|spec| spec.a_loss_costs_a_nerve(hard));
        let undoes = spec.is_none_or(DaySpec::a_loss_undoes_the_attempt);
        if result != DayResult::Won {
            if !costs {
                return true;
            }
            let left = self.header().nerves() - 1;
            self.header_mut().set_nerves(left);
            news.push(RunNews::NervesChanged(self.header().nerves()));
            if undoes {
                // Given back before the line about the nerve, so it also says whether the day took any resistance work
                // down with it, and before the last nerve is looked at: an attempt that failed did not count.
                let also_undone = self.give_the_attempt_back(news);
                let again = if self.header().nerves() <= 0 {
                    String::new()
                } else {
                    format!(" — day {} again", self.header().day())
                };
                trace.note(
                    "nerve",
                    format!(
                        "spent a nerve on day {} (act {}); {} left{again}{also_undone}",
                        self.header().day(),
                        self.current_act(),
                        self.header().nerves()
                    ),
                );
            } else {
                trace.note(
                    "nerve",
                    format!(
                        "spent a nerve in the escape; {} left",
                        self.header().nerves()
                    ),
                );
            }
            if self.header().nerves() <= 0 {
                if hard {
                    self.end_run(Ending::Bad, news, trace);
                    return false;
                }
                self.go_back_to_the_checkpoint(news, trace);
                return true;
            }
            if undoes {
                let day = self.header().day();
                self.settled_mut().forget(day);
            }
            return true;
        }
        // A section won that leads into the next settles nothing: the run goes on, and only the walk's own end does.
        if spec.is_some_and(|spec| spec.a_win_leads_into() != rows::day_spec::Section::None) {
            return true;
        }
        // A won day commits what it did: the attempt that stood is the one the next photograph starts from.
        self.photograph();
        // Not for the escape: walking out of the city gives no nerve in either mode.
        if spec.is_none_or(DaySpec::a_win_regains_a_nerve) {
            self.regain_a_nerve_for_a_won_day(news);
        }
        if self.is_final_day() {
            let ending = if self.earned_good_ending() {
                Ending::Good
            } else {
                Ending::Neutral
            };
            self.end_run(ending, news, trace);
            return false;
        }
        let next = self.header().day() + 1;
        self.header_mut().set_day(next);
        true
    }

    /// A won day gives a hard run nothing back. Nerves are restart pacing, so this is where Hard Mode's difference
    /// lives; nothing during a day reads the mode.
    pub fn regain_a_nerve_for_a_won_day(&mut self, news: &mut Vec<RunNews>) {
        if !self.calendar().hard_mode && self.header().nerves() < tuning::STARTING_NERVES {
            let more = self.header().nerves() + 1;
            self.header_mut().set_nerves(more);
            news.push(RunNews::NervesChanged(self.header().nerves()));
        }
    }

    pub fn current_act(&self) -> i64 {
        tuning::act_for_day(self.header().day())
    }

    pub fn is_final_day(&self) -> bool {
        self.header().day() >= tuning::RUN_LENGTH_DAYS
    }

    /// Reaching the goal is the qualification; the sabotage is the act. Both are required, so a player who does the
    /// legwork and then skips the last night gets the neutral ending.
    pub fn earned_good_ending(&self) -> bool {
        self.resistance().progress() >= tuning::RESISTANCE_GOAL
            && self.resistance().sabotage_went_through()
    }

    /// Deterministic RNG for one day. `stream` separates independent consumers: without it, two systems asking for
    /// "the day's RNG" would both start from the same seed and their first rolls would move together, which is a
    /// correlation nobody asked for.
    /// The old default of `day_index`: `-1`.
    /// The old default of `stream`: `"events"`.
    pub fn day_rng(&self, day_index: i64, stream: &str) -> Random {
        let day = if day_index < 0 {
            self.header().day()
        } else {
            day_index
        };
        Random::new(base::hash::hash_text(&format!(
            "{}:{day}:{stream}",
            self.header().run_seed()
        )))
    }
}

impl RunCalendar {
    /// A normal run with no checkpoint.
    pub(crate) fn new() -> Self {
        Self {
            hard_mode: false,
            checkpoint: None,
        }
    }
}

impl RunState {
    /// The day a run goes back to when a normal run spends its last nerve: the latest checkpoint day it has begun,
    /// or day 1 before day 4.
    fn checkpoint_day(&self) -> i64 {
        self.calendar()
            .checkpoint
            .as_ref()
            .and_then(|kept| kept.get("state")?.get("day")?.as_i64())
            .unwrap_or(1)
    }

    /// Keeps today's dawn as the checkpoint the first time a checkpoint day is begun, after the photograph, so the
    /// dawn's fields it carries are this dawn's. A checkpoint day is the first day of every act after the first;
    /// day 1 is checkpoint zero, which a reset rebuilds. A hard run has none, and a retry or a run sent back keeps
    /// the one it has.
    fn keep_a_checkpoint_if_one_is_due(&mut self, trace: &mut RunTrace) {
        let day = self.header().day();
        let is_checkpoint_day = day > 1 && tuning::ACT_START_DAYS.contains(&day);
        if self.calendar().hard_mode || !is_checkpoint_day || day <= self.checkpoint_day() {
            return;
        }
        self.calendar_mut().checkpoint = Some(self.run_data());
        trace.note(
            "nerve",
            format!("day {day}'s dawn is the checkpoint a run out of nerves goes back to"),
        );
    }

    /// Puts back what the lost day spent, and says so for the `nerve` line: empty when the day touched none of the
    /// resistance's work.
    fn give_the_attempt_back(&mut self, news: &mut Vec<RunNews>) -> String {
        let progress_before = self.resistance().progress();
        let undone = self.resistance().differs_from_dawn();
        self.give_back();
        if self.resistance().progress() != progress_before {
            news.push(RunNews::ResistanceProgressChanged(
                self.resistance().progress(),
            ));
        }
        if undone {
            " — and the day's resistance work with it".to_owned()
        } else {
            String::new()
        }
    }

    /// A normal run's last nerve, spent: the run as it stood at its latest checkpoint's dawn, with every nerve.
    /// Restored through the save's own reading, so a field a part gains is in every checkpoint the moment it is in
    /// the save. **The play time and its flag are kept**: the dawn's clock is not given back, and the dawn cannot
    /// know a reload that came after it.
    fn go_back_to_the_checkpoint(&mut self, news: &mut Vec<RunNews>, trace: &mut RunTrace) {
        let lost_on = self.header().day();
        let played = self.header().play_ticks();
        let short = self.facts().total_time_is_short();
        match self.calendar().checkpoint.clone() {
            // Checkpoint zero: day 1 of the same city. The header keeps the seed and who pushes the pram.
            None => self.reset_the_parts(),
            Some(kept) => self.restore_run_data(&kept),
        }
        self.header_mut().set_play_ticks(played);
        if short {
            self.facts_mut().note_a_reload_mid_day();
        }
        self.header_mut().set_nerves(tuning::STARTING_NERVES);
        news.push(RunNews::NervesChanged(self.header().nerves()));
        news.push(RunNews::ResistanceProgressChanged(
            self.resistance().progress(),
        ));
        trace.note(
            "nerve",
            format!(
                "out of nerves on day {lost_on} — back to day {}'s dawn, with every nerve",
                self.header().day()
            ),
        );
        news.push(RunNews::WentBackToACheckpoint {
            to_day: self.header().day(),
            lost_on,
        });
    }

    fn end_run(&mut self, which: Ending, news: &mut Vec<RunNews>, trace: &mut RunTrace) {
        self.header_mut().set_ending(which);
        // A run that has ended is no longer in the escape; left set, the next start would open it over the title.
        self.facts_mut().set_escape_section(0);
        let name = match which {
            Ending::None => "none",
            Ending::Bad => "bad",
            Ending::Neutral => "neutral",
            Ending::Good => "good",
        };
        let sabotage = if self.resistance().sabotage_went_through() {
            "done"
        } else {
            "not done"
        };
        trace.note(
            "ending",
            format!(
                "{name} on day {} — resistance {}/{}, sabotage {sabotage}, played {}",
                self.header().day(),
                self.resistance().progress(),
                tuning::RESISTANCE_GOAL,
                Self::format_clock(self.header().play_seconds())
            ),
        );
        news.push(RunNews::RunEnded(which));
    }
}

#[cfg(test)]
mod tests;
