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
        todo!()
    }

    /// The loss is one the game shows before its summary: every lost day, a hard fail, a crying day or a timeout. A
    /// hard fail and a crying day may have one thing that caused it (`mark_caused_at()`); a timeout has none, and
    /// its beat is on her. A win is not shown.
    pub fn mark_to_show_its_cause(&mut self) {
        todo!()
    }

    /// One thing caused the loss, and it stands at `point` in the world, in the frame the day ended.
    /// The old default of `body`: `null`.
    pub fn mark_caused_at(&mut self, point: Vec2, body: Option<&CauseBody>) {
        todo!()
    }

    /// An escape section: the director has ended the day (`day_ended` sent) and nothing more; the section's own
    /// cost and screen are `main`'s.
    pub fn mark_a_section(&mut self) {
        todo!()
    }

    /// A won last day with every task done: the run goes on into the escape, so the calendar was not closed
    /// (`RunCalendar.finish_day()` not called) and the won day's nerve was given back.
    pub fn mark_continuing_into_the_escape(&mut self) {
        todo!()
    }

    /// This loss spent a normal run's last nerve, so the run goes back to its checkpoint.
    pub fn mark_sending_the_run_back(&mut self) {
        todo!()
    }

    /// The run ended with this day (`RunCalendar.finish_day()` returned false).
    pub fn mark_ending_the_run(&mut self) {
        todo!()
    }

    /// Whether the day was won, lost to the clock or lost to the baby (`GameEnums.DayResult`).
    pub fn outcome(&self) -> DayResult {
        todo!()
    }

    /// What the day's loss says, `""` for a win.
    pub fn loss_reason(&self) -> &str {
        todo!()
    }

    /// The day's clock at the instant it ended, in seconds.
    pub fn lasted_seconds(&self) -> f64 {
        todo!()
    }

    /// Which way out of the city she took (`CityExit.Kind`, as an `int`), or -1 when she took none.
    pub fn exit_taken(&self) -> i64 {
        todo!()
    }

    /// Whether the game shows this loss before its summary (`mark_to_show_its_cause()`): every lost day.
    pub fn shows_its_cause(&self) -> bool {
        todo!()
    }

    /// Whether one thing caused the loss, which stands where `cause_stands_at()` says.
    pub fn has_a_cause_in_view(&self) -> bool {
        todo!()
    }

    /// Where the one thing that caused the loss stood in the frame the day ended; read only when
    /// `has_a_cause_in_view()`.
    pub fn cause_stands_at(&self) -> Vec2 {
        todo!()
    }

    /// The body of the one thing that caused the loss (the car, the event), or none when none did or none was
    /// handed on; read only when `has_a_cause_in_view()`.
    pub fn cause_body(&self) -> Option<CauseBody> {
        todo!()
    }

    /// Whether this was the end of an escape section, whose cost and screen are `main`'s.
    pub fn ends_a_section(&self) -> bool {
        todo!()
    }

    /// Whether the run goes on into the escape instead of closing the calendar.
    pub fn continues_into_the_escape(&self) -> bool {
        todo!()
    }

    /// Whether this loss sends the run back to its checkpoint.
    pub fn sends_the_run_back(&self) -> bool {
        todo!()
    }

    /// Whether the run ended with this day.
    pub fn ends_the_run(&self) -> bool {
        todo!()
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
        todo!()
    }

    /// Whether `cause`, as `of()` names it, is one thing in the world that can be shown: a car or a catalogue row's
    /// instance. `crowd`, `traffic` (no one car), `self` and no cause at all are not.
    pub fn names_one_thing(cause: &str) -> bool {
        todo!()
    }
}
