//! The log itself: the lines, their form, and the clock that stamps them. Replaces `src/telemetry/telemetry_log.gd` and
//! the log's own half of `src/autoload/telemetry.gd`.
//!
//! A line is flushed by being taken: the root empties [`Book::take_lines`] into the page after every step and every
//! event of the run flow. Nothing is written while no run is open.

use base::{OrderedMap, RunTrace, words};

/// What a day's header says after its figures where the day's clock stands still.
const INVINCIBLE_HEADER_NOTE: &str = "  invincible, clock stands still (every line reads 0.0)";

#[derive(Clone, Debug, Default)]
pub struct Book {
    lines: Vec<String>,
    is_open: bool,
    day_open: bool,
    /// Seconds into the day, a mirror of the day's clock.
    clock: f64,
    /// How many times each day number was begun in this run.
    attempts: OrderedMap<i64, u32>,
    attempt: u32,
}

impl Book {
    /// Opens the log of a run with its first lines. `stamp` is the date and time as the shell reads them, `played`
    /// whether a person is at the controls, and `settings` the run's settings in words where they are not the game's.
    pub fn open(&mut self, played: bool, stamp: &str, version: &str, settings: &[String]) {
        self.end_run();
        self.is_open = true;
        self.clock = 0.0;
        self.attempts.clear();
        self.attempt = 1;
        let kind = if played { "run" } else { "rig" };
        self.lines
            .push(format!("nappy {kind} log  {stamp}  version {version}"));
        if !settings.is_empty() {
            self.lines
                .push(format!("settings  {}", settings.join("  ")));
        }
    }

    /// Whether anything is being recorded.
    pub fn is_open(&self) -> bool {
        self.is_open
    }

    /// A day's header. Everything after it is timed from zero.
    pub fn begin_day(
        &mut self,
        (day, act): (i64, i64),
        (run_seed, city_seed): (i64, i64),
        length: f64,
        is_invincible: bool,
    ) {
        let length = words::fixed(length, 1);
        let line = format!(
            "day {day:<2} act {act}  run seed {run_seed}  city seed {city_seed}  length {length}s"
        );
        self.open_a_day(day, line, is_invincible);
    }

    /// The header of one of the escape's sections, which has its own words where a day has its act and city.
    pub fn begin_section(
        &mut self,
        day: i64,
        title: &str,
        run_seed: i64,
        length: f64,
        is_invincible: bool,
    ) {
        let length = words::fixed(length, 1);
        let line = format!("day {day:<2} {title}  run seed {run_seed}  length {length}s");
        self.open_a_day(day, line, is_invincible);
    }

    fn open_a_day(&mut self, day: i64, mut line: String, is_invincible: bool) {
        if !self.is_open {
            return;
        }
        let count = self.attempts.get_or_insert_with(day, || 0);
        *count += 1;
        self.attempt = *count;
        self.clock = 0.0;
        self.day_open = true;
        if is_invincible {
            line.push_str(INVINCIBLE_HEADER_NOTE);
        }
        self.lines.push(String::new());
        self.lines.push(line);
    }

    /// Closes a day's section: the clock stops where it is.
    pub fn end_day(&mut self) {
        self.day_open = false;
    }

    pub fn end_run(&mut self) {
        self.is_open = false;
        self.day_open = false;
    }

    /// One thing that happened, at the clock's reading.
    pub fn note(&mut self, kind: &str, text: &str) {
        if self.is_open {
            let at = words::fixed(self.clock, 1);
            self.lines.push(format!("{at:>6}  {kind:<8} {text}"));
        }
    }

    /// The lines the rest of the game left on its trace, in their order.
    pub fn take_trace(&mut self, trace: &mut RunTrace) {
        for note in trace.take() {
            self.note(note.kind, &note.text);
        }
    }

    /// The day's clock, in seconds since its start; taken while a day's section is open.
    pub fn set_clock(&mut self, seconds: f64) {
        if self.day_open {
            self.clock = seconds;
        }
    }

    pub fn clock(&self) -> f64 {
        self.clock
    }

    /// The attempt at the day that is open, 1 for the first: every picture's name holds it.
    pub fn attempt(&self) -> u32 {
        self.attempt
    }

    /// The lines written since they were last taken.
    pub fn take_lines(&mut self) -> Vec<String> {
        std::mem::take(&mut self.lines)
    }
}

#[cfg(test)]
mod tests;
