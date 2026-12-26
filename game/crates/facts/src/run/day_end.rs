//! How a day ended, and what the loss is called.
//!
//! Replaces `src/run/day_end.gd`, `src/day/loss_cause.gd`.

use crate::below::*;

/// What `DayDirector.finish_day()` settled about a day that just ended — the facts the screens and the save need,
/// so `main` shows and writes them without re-deriving any of it. A value handed on, asked through its methods. The
/// director builds it once: what the day ended with is handed to `new()`, and what the calendar does next is marked
/// on it before it is handed on.
#[derive(Clone, Debug, PartialEq)]
pub struct DayEnd {
    result: DayResult,
    /// What the day's loss says (`DayController.loss_reason()`, from `Texts`), `""` for a win.
    reason: String,
    /// The day's clock at the instant it ended, clamped to the day's length.
    elapsed_seconds: f64,
    /// Which way out of the city she took (`CityExit.Kind`, as an `int`), or -1 when she took none.
    exit_reached: i64,
    is_section: bool,
    hands_over_to_the_escape: bool,
    goes_back: bool,
    run_over: bool,
    /// Whether the loss is shown before its summary (a hard fail or a crying day), and where what caused it stands
    /// in the world when one thing did (`mark_caused_at()`).
    shows_its_cause: bool,
    cause_in_view: bool,
    cause_at: Vec2,
    cause_body: Option<CauseBody>,
}

impl DayEnd {
    /// What the day ended with: its result, the loss's own sentence (`""` for a win), the clock it ended on in
    /// seconds, and the way out of the city she took (-1 for none).
    /// The old default of `result`: `GameEnums.DayResult.WON`.
    /// The old default of `reason`: `""`.
    /// The old default of `elapsed_seconds`: `0.0`.
    /// The old default of `exit_reached`: `-1`.
    pub fn new(result: DayResult, reason: &str, elapsed_seconds: f64, exit_reached: i64) -> Self {
        Self {
            result,
            reason: reason.to_owned(),
            elapsed_seconds,
            exit_reached,
            is_section: false,
            hands_over_to_the_escape: false,
            goes_back: false,
            run_over: false,
            shows_its_cause: false,
            cause_in_view: false,
            cause_at: Vec2::ZERO,
            cause_body: None,
        }
    }

    /// The loss is one the game shows before its summary: every lost day, a hard fail, a crying day or a timeout. A
    /// hard fail and a crying day may have one thing that caused it (`mark_caused_at()`); a timeout has none, and
    /// its beat is on her. A win is not shown.
    pub fn mark_to_show_its_cause(&mut self) {
        self.shows_its_cause = true;
    }

    /// One thing caused the loss, and it stands at `point` in the world, in the frame the day ended.
    /// The old default of `body`: `null`.
    pub fn mark_caused_at(&mut self, point: Vec2, body: Option<&CauseBody>) {
        self.cause_in_view = true;
        self.cause_at = point;
        self.cause_body = body.copied();
    }

    /// An escape section: the director has ended the day (`day_ended` sent) and nothing more; the section's own
    /// cost and screen are `main`'s.
    pub fn mark_a_section(&mut self) {
        self.is_section = true;
    }

    /// A won last day with every task done: the run goes on into the escape, so the calendar was not closed
    /// (`RunCalendar.finish_day()` not called) and the won day's nerve was given back.
    pub fn mark_continuing_into_the_escape(&mut self) {
        self.hands_over_to_the_escape = true;
    }

    /// This loss spent a normal run's last nerve, so the run goes back to its checkpoint.
    pub fn mark_sending_the_run_back(&mut self) {
        self.goes_back = true;
    }

    /// The run ended with this day (`RunCalendar.finish_day()` returned false).
    pub fn mark_ending_the_run(&mut self) {
        self.run_over = true;
    }

    /// Whether the day was won, lost to the clock or lost to the baby (`GameEnums.DayResult`).
    pub fn outcome(&self) -> DayResult {
        self.result
    }

    /// What the day's loss says, `""` for a win.
    pub fn loss_reason(&self) -> &str {
        &self.reason
    }

    /// The day's clock at the instant it ended, in seconds.
    pub fn lasted_seconds(&self) -> f64 {
        self.elapsed_seconds
    }

    /// Which way out of the city she took (`CityExit.Kind`, as an `int`), or -1 when she took none.
    pub fn exit_taken(&self) -> i64 {
        self.exit_reached
    }

    /// Whether the game shows this loss before its summary (`mark_to_show_its_cause()`): every lost day.
    pub fn shows_its_cause(&self) -> bool {
        self.shows_its_cause
    }

    /// Whether one thing caused the loss, which stands where `cause_stands_at()` says.
    pub fn has_a_cause_in_view(&self) -> bool {
        self.cause_in_view
    }

    /// Where the one thing that caused the loss stood in the frame the day ended; read only when
    /// `has_a_cause_in_view()`.
    pub fn cause_stands_at(&self) -> Vec2 {
        self.cause_at
    }

    /// The body of the one thing that caused the loss (the car, the event), or none when none did or none was
    /// handed on; read only when `has_a_cause_in_view()`.
    pub fn cause_body(&self) -> Option<CauseBody> {
        self.cause_body
    }

    /// Whether this was the end of an escape section, whose cost and screen are `main`'s.
    pub fn ends_a_section(&self) -> bool {
        self.is_section
    }

    /// Whether the run goes on into the escape instead of closing the calendar.
    pub fn continues_into_the_escape(&self) -> bool {
        self.hands_over_to_the_escape
    }

    /// Whether this loss sends the run back to its checkpoint.
    pub fn sends_the_run_back(&self) -> bool {
        self.goes_back
    }

    /// Whether the run ended with this day.
    pub fn ends_the_run(&self) -> bool {
        self.run_over
    }
}

/// What ended a day, as `EventBus.day_ended` carries it: a pure function of the day's result and what the day's
/// world says about it. No nodes and no globals — the caller reads the world and hands the readings in
/// (`DayDirector` does), so every rule here is checked on plain values (`tests/test_loss_cause.gd`). The cause is
/// `""` for a win or a timeout, whose results already say everything.
#[derive(Clone, Debug, PartialEq)]
pub struct LossCause {}

impl LossCause {
    /// The cause of a day that ended with `result`. `hard_fail_reason` and `struck_by` are read only for a hard-
    /// fail day, `landed_by_group` only for a crying one; a result they do not belong to ignores them.
    /// The old default of `hard_fail_reason`: `""`.
    /// The old default of `struck_by`: `""`.
    /// The old default of `landed_by_group`: `{}`.
    pub fn of(
        result: DayResult,
        hard_fail_reason: &str,
        struck_by: &str,
        landed_by_group: &OrderedMap<String, f64>,
    ) -> String {
        match result {
            DayResult::LostHardFail => hard_fail_suffix(hard_fail_reason, struck_by),
            DayResult::LostCrying => crying_suffix(landed_by_group),
            DayResult::Won | DayResult::LostTimeout => String::new(),
        }
    }

    /// Whether `cause`, as `of()` names it, is one thing in the world that can be shown: a car or a catalogue row's
    /// instance. `crowd`, `traffic` (no one car), `self` and no cause at all are not.
    pub fn names_one_thing(cause: &str) -> bool {
        !cause.is_empty() && !["crowd", "traffic", "self"].contains(&cause)
    }
}

/// What ended a hard-fail day: `car` for the one hard fail that is no catalogue row, else what struck her where there
/// is such a name, else the row's id, hyphenated like every other cause.
fn hard_fail_suffix(reason: &str, struck_by: &str) -> String {
    if reason == "car_strike" {
        return "car".to_owned();
    }
    if struck_by.is_empty() {
        reason.replace('_', "-")
    } else {
        struck_by.replace('_', "-")
    }
}

/// What ended a crying day: the group that landed the most on her. Ties, and a window with nothing in it, take the
/// alphabetically first name that is there, and `self` where none is.
fn crying_suffix(landed_by_group: &OrderedMap<String, f64>) -> String {
    let mut names: Vec<&String> = landed_by_group.keys().collect();
    names.sort_unstable();
    let mut best = "";
    let mut best_points = -1.0;
    for name in names {
        let points = landed_by_group[name];
        if points > best_points {
            best = name;
            best_points = points;
        }
    }
    let best = if best.is_empty() { "self" } else { best };
    best.replace('_', "-")
}

#[cfg(test)]
mod tests;
