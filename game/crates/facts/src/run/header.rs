//! The head of a run: its seed, its day, her nerves, and how it ended; and what else is kept from day to day.
//!
//! Replaces `src/run/run_header.gd`, `src/run/run_facts.gd`, `src/run/settled_state.gd`.

use crate::below::*;
use crate::record::{cell_of, cell_record, list, number, record, truth, whole};
use rows::day_spec::Section;

/// The most steps a run is played for, more than a thousand years of them: a saved time past it is no run's, and counting on
/// from it would run over.
const MOST_PLAY_TICKS: i64 = 1 << 40;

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
        self.run_seed
    }

    /// Makes `seed_value` the run's seed. `RunState.start_run()` is what begins a run on one.
    pub fn use_seed(&mut self, seed_value: i64) {
        self.run_seed = seed_value;
    }

    /// Whether the parent pushing the pram is the father, drawn from the run's own stream at its start or chosen by
    /// `--parent`.
    pub fn parent_is_father(&self) -> bool {
        self.player_is_male
    }

    pub fn set_parent_is_father(&mut self, father: bool) {
        self.player_is_male = father;
    }

    /// The calendar day, 1 to `Tuning.RUN_LENGTH_DAYS`; it stays on the last one while the escape is walked.
    pub fn day(&self) -> i64 {
        self.day
    }

    /// Puts the run on `for_day`: the calendar's won day (`RunCalendar.finish_day()`) and `--day`.
    pub fn set_day(&mut self, for_day: i64) {
        self.day = for_day;
    }

    pub fn nerves(&self) -> i64 {
        self.nerves
    }

    /// The nerves left: what a loss spends and a won day gives back (`RunCalendar`), and `--nerves`.
    pub fn set_nerves(&mut self, count: i64) {
        self.nerves = count;
    }

    /// How the run ended, `NONE` while it goes on.
    pub fn ending(&self) -> Ending {
        self.ending
    }

    pub fn set_ending(&mut self, which: Ending) {
        self.ending = which;
    }

    /// The physics ticks the world has moved this run (`_play_ticks` says how they are counted).
    pub fn play_ticks(&self) -> i64 {
        self.play_ticks
    }

    /// One more tick of a day walking, from its one owner, `main._physics_process()`.
    pub fn count_a_play_tick(&mut self) {
        self.play_ticks += 1;
    }

    /// Puts back the ticks a run had played, which going back to a checkpoint keeps
    /// (`RunCalendar._go_back_to_the_checkpoint()`).
    pub fn set_play_ticks(&mut self, ticks: i64) {
        self.play_ticks = ticks;
    }

    /// `play_ticks()` in seconds, at the physics tick rate (`Engine.physics_ticks_per_second`): what the ending
    /// screen shows (`RunState.format_clock()`) and what the save holds. A function rather than a field, since a
    /// part declares each field once in its data (`tests/test_run_state.gd`).
    pub fn play_seconds(&self) -> f64 {
        self.play_ticks as f64 / tuning::STEPS_PER_SECOND as f64
    }

    /// Back to day 1 with every nerve and no ending. The seed and the presentation are the run's identity and are
    /// set by `RunState.start_run()`, not here.
    pub fn reset(&mut self) {
        let Self {
            run_seed: _,
            player_is_male: _,
            day,
            nerves,
            ending,
            play_ticks,
        } = self;
        *day = 1;
        *nerves = tuning::STARTING_NERVES;
        *ending = Ending::None;
        *play_ticks = 0;
    }

    pub fn to_data(&self) -> Json {
        // Taken apart with no `..`, so that a field added later does not compile until it is saved and read.
        let Self {
            run_seed,
            player_is_male,
            day,
            nerves,
            ending,
            // Saved as seconds.
            play_ticks: _,
        } = self;
        record([
            ("run_seed", Json::Whole(*run_seed)),
            ("player_is_male", Json::Bool(*player_is_male)),
            ("day", Json::Whole(*day)),
            ("nerves", Json::Whole(*nerves)),
            ("ending", Json::Whole(ending_number(*ending))),
            ("play_seconds", Json::Number(self.play_seconds())),
        ])
    }

    pub fn restore(&mut self, data: &Json) {
        let fresh = Self::new();
        let Self {
            run_seed,
            player_is_male,
            day,
            nerves,
            ending,
            play_ticks,
        } = self;
        *run_seed = whole(data.get("run_seed")).unwrap_or(fresh.run_seed);
        *player_is_male = truth(data.get("player_is_male")).unwrap_or(fresh.player_is_male);
        *day = whole(data.get("day")).unwrap_or(fresh.day);
        *nerves = whole(data.get("nerves")).unwrap_or(fresh.nerves);
        *ending = whole(data.get("ending"))
            .and_then(ending_of)
            .unwrap_or(fresh.ending);
        // Saved as seconds, so any save's seconds load back to the nearest tick.
        *play_ticks = number(data.get("play_seconds")).map_or(fresh.play_ticks, |seconds| {
            (seconds * tuning::STEPS_PER_SECOND as f64).round() as i64
        });
    }

    /// [`RunState::is_one_the_game_writes`]. Every whole number is some city's seed.
    pub(super) fn is_one_the_game_writes(&self) -> bool {
        let Self {
            run_seed: _,
            player_is_male: _,
            day,
            nerves,
            ending: _,
            play_ticks,
        } = self;
        (1..=tuning::RUN_LENGTH_DAYS).contains(day)
            && (0..=tuning::STARTING_NERVES).contains(nerves)
            && (0..=MOST_PLAY_TICKS).contains(play_ticks)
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
        self.escape_section
    }

    /// Puts the run in `section`: `main` as a section begins, `RunCalendar` (`NONE`) as the run ends.
    pub fn set_escape_section(&mut self, section: i64) {
        self.escape_section = section;
    }

    /// The alley tiles completed pickups' marks stood at this run, the live list, which a reader does not change;
    /// `record_completed_alley_tile()` adds to it.
    pub fn completed_resistance_alley_tiles(&self) -> &[Cell] {
        &self.completed_resistance_alley_tiles
    }

    /// The one calm area barriers stand around this run, or `Vector2i(-1, -1)` until she has used one.
    pub fn fenced_park(&self) -> Cell {
        self.fenced_park
    }

    /// The act that chose `fenced_park()`.
    pub fn fenced_park_act(&self) -> i64 {
        self.fenced_park_act
    }

    /// The length of the day that ended last in seconds, negative for none (`_last_day_seconds`).
    pub fn last_day_seconds(&self) -> f64 {
        self.last_day_seconds
    }

    /// Whether the run's total play time is short because a reload cut a day being walked (`_reloaded_mid_day`):
    /// what a screen that shows the total asks.
    pub fn total_time_is_short(&self) -> bool {
        self.reloaded_mid_day
    }

    /// Records that the run was resumed from a save written mid-walk: `GameSave` as it reads such a save, and
    /// `RunCalendar` as it puts the flag back after restoring a checkpoint's dawn.
    pub fn note_a_reload_mid_day(&mut self) {
        self.reloaded_mid_day = true;
    }

    /// Records the day that just ended: `main._on_day_finished()` is the one caller.
    pub fn set_last_day_seconds(&mut self, seconds: f64) {
        self.last_day_seconds = seconds;
    }

    pub fn reset(&mut self) {
        *self = Self::new();
    }

    /// Records a tile a pickup's mark stood at when its step completed, ignoring one already recorded.
    /// `ResistanceDirector._on_contact_completed()` is the one caller.
    pub fn record_completed_alley_tile(&mut self, tile: Cell) {
        if !self.completed_resistance_alley_tiles.contains(&tile) {
            self.completed_resistance_alley_tiles.push(tile);
        }
    }

    pub fn remember_fenced_park(&mut self, block: Cell, act: i64) {
        if self.fenced_park.x < 0 && block.x >= 0 {
            self.fenced_park = block;
            self.fenced_park_act = act;
        }
    }

    pub fn to_data(&self) -> Json {
        let Self {
            escape_section,
            completed_resistance_alley_tiles,
            fenced_park,
            fenced_park_act,
            last_day_seconds,
            reloaded_mid_day,
        } = self;
        let alley_tiles = completed_resistance_alley_tiles
            .iter()
            .map(|&tile| cell_record(tile))
            .collect();
        record([
            ("escape_section", Json::Whole(*escape_section)),
            ("completed_resistance_alley_tiles", Json::List(alley_tiles)),
            ("fenced_park", cell_record(*fenced_park)),
            ("fenced_park_act", Json::Whole(*fenced_park_act)),
            ("last_day_seconds", Json::Number(*last_day_seconds)),
            ("reloaded_mid_day", Json::Bool(*reloaded_mid_day)),
        ])
    }

    pub fn restore(&mut self, data: &Json) {
        let fresh = Self::new();
        let Self {
            escape_section,
            completed_resistance_alley_tiles,
            fenced_park,
            fenced_park_act,
            last_day_seconds,
            reloaded_mid_day,
        } = self;
        *escape_section = whole(data.get("escape_section")).unwrap_or(fresh.escape_section);
        *completed_resistance_alley_tiles = list(data.get("completed_resistance_alley_tiles"))
            .iter()
            .filter_map(cell_of)
            .collect();
        *fenced_park = match data.get("fenced_park") {
            Some(at @ Json::Record(_)) => Cell {
                x: whole(at.get("x")).unwrap_or(-1) as i32,
                y: whole(at.get("y")).unwrap_or(-1) as i32,
            },
            _ => fresh.fenced_park,
        };
        *fenced_park_act = whole(data.get("fenced_park_act")).unwrap_or(fresh.fenced_park_act);
        *last_day_seconds = number(data.get("last_day_seconds")).unwrap_or(fresh.last_day_seconds);
        *reloaded_mid_day = truth(data.get("reloaded_mid_day")).unwrap_or(fresh.reloaded_mid_day);
    }

    /// [`RunState::is_one_the_game_writes`]. A tile that is none of the map's is answered by the map.
    pub(super) fn is_one_the_game_writes(&self) -> bool {
        let Self {
            escape_section,
            completed_resistance_alley_tiles: _,
            fenced_park: _,
            fenced_park_act,
            last_day_seconds,
            reloaded_mid_day: _,
        } = self;
        let most_seconds = MOST_PLAY_TICKS as f64 / tuning::STEPS_PER_SECOND as f64;
        (Section::None as i64..=Section::City as i64).contains(escape_section)
            && (0..=tuning::ACT_START_DAYS.len() as i64).contains(fenced_park_act)
            && (-1.0..=most_seconds).contains(last_day_seconds)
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
        self.settled_in.get(&on_day).copied()
    }

    /// Keeps `block` as where she settled on `on_day`, unless that day already has one: the record is written once
    /// (`RunCalendar.remember_where_she_settled()`).
    pub fn remember(&mut self, on_day: i64, block: Cell) -> bool {
        if self.settled_in.has(&on_day) {
            return false;
        }
        self.settled_in.insert(on_day, block);
        true
    }

    /// Forgets where she settled on `on_day`, which a lost day's retry has to (`RunCalendar.finish_day()`).
    pub fn forget(&mut self, on_day: i64) {
        self.settled_in.erase(&on_day);
    }

    pub fn reset(&mut self) {
        let Self { settled_in } = self;
        settled_in.clear();
    }

    pub fn to_data(&self) -> Json {
        let Self { settled_in } = self;
        let settled = settled_in
            .iter()
            .map(|(&day, &block)| {
                record([
                    ("day", Json::Whole(day)),
                    ("x", Json::Whole(i64::from(block.x))),
                    ("y", Json::Whole(i64::from(block.y))),
                ])
            })
            .collect();
        record([("settled_in", Json::List(settled))])
    }

    pub fn restore(&mut self, data: &Json) {
        let Self { settled_in } = self;
        settled_in.clear();
        for raw in list(data.get("settled_in")) {
            if let (Some(day), Some(block)) = (whole(raw.get("day")), cell_of(raw)) {
                settled_in.insert(day, block);
            }
        }
    }

    /// [`RunState::is_one_the_game_writes`].
    pub(super) fn is_one_the_game_writes(&self) -> bool {
        let Self { settled_in } = self;
        let mut days = settled_in.iter().map(|(day, _)| day);
        days.all(|day| (1..=tuning::RUN_LENGTH_DAYS).contains(day))
    }
}

impl RunHeader {
    /// Day 1 of a run whose seed and presentation are not yet chosen.
    pub(crate) fn new() -> Self {
        Self {
            run_seed: 0,
            player_is_male: false,
            day: 1,
            nerves: tuning::STARTING_NERVES,
            ending: Ending::None,
            play_ticks: 0,
        }
    }
}

impl RunFacts {
    /// Nothing done yet: no section, no tile, no park, no day ended.
    pub(crate) fn new() -> Self {
        Self {
            escape_section: 0,
            completed_resistance_alley_tiles: Vec::new(),
            fenced_park: Cell { x: -1, y: -1 },
            fenced_park_act: 0,
            last_day_seconds: -1.0,
            reloaded_mid_day: false,
        }
    }
}

impl SettledState {
    pub(crate) fn new() -> Self {
        Self {
            settled_in: OrderedMap::new(),
        }
    }
}

/// The number the save holds for an ending, which the old enum gave it.
fn ending_number(ending: Ending) -> i64 {
    match ending {
        Ending::None => 0,
        Ending::Bad => 1,
        Ending::Neutral => 2,
        Ending::Good => 3,
    }
}

/// The ending a saved number stands for; none for a number no ending has.
fn ending_of(number: i64) -> Option<Ending> {
    match number {
        0 => Some(Ending::None),
        1 => Some(Ending::Bad),
        2 => Some(Ending::Neutral),
        3 => Some(Ending::Good),
        _ => None,
    }
}

#[cfg(test)]
mod tests;
