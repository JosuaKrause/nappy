//! What the run has shown and used up besides: hints, the pelican's draws, the posters on the walls.
//!
//! Replaces `src/run/hint_ledger.gd`, `src/city/pelican_state.gd`, `src/city/poster_state.gd`.

use crate::below::*;

/// How many times each thought-bubble hint has shown this run (`HintWatch`): the count that makes a bubble appear
/// only a few times per lesson (`Tuning.HINT_SHOWS_PER_LESSON`) and never again.
#[derive(Clone, Debug, PartialEq)]
pub struct HintLedger {
    /// Shows by hint id (`HintKind.id_of()`).
    shown: OrderedMap<String, i64>,
    dawn_shown: OrderedMap<String, i64>,
}

impl HintLedger {
    /// How many more times `hint` may show, `limit` being the most shows its lesson gets.
    pub fn shows_left(&self, hint: &str, limit: i64) -> i64 {
        todo!()
    }

    /// Whether `hint` may show once more, `limit` being the most shows its lesson gets.
    pub fn has_shows_left(&self, hint: &str, limit: i64) -> bool {
        todo!()
    }

    /// What has been shown under ids that start with `hint/` (a thing's row or a case), by the part after the
    /// slash.
    pub fn shown_under(&self, hint: &str) -> OrderedMap<String, i64> {
        todo!()
    }

    /// Counts one show of `hint` and answers how many it has had now. A show of a lesson that
    /// `stays_through_a_lost_day` is counted in the dawn's photograph too, so that no lost attempt gives it back;
    /// it is a show she has seen, and is never refunded.
    /// The old default of `stays_through_a_lost_day`: `false`.
    pub fn record_show(&mut self, hint: &str, stays_through_a_lost_day: bool) -> i64 {
        todo!()
    }

    /// Gives back one show of `hint`, never below none: a bubble taken down before she could see it.
    pub fn refund_show(&mut self, hint: &str) {
        todo!()
    }

    pub fn reset(&mut self) {
        todo!()
    }

    pub fn photograph(&mut self) {
        todo!()
    }

    pub fn give_back(&mut self) {
        todo!()
    }

    pub fn to_data(&self) -> Json {
        todo!()
    }

    pub fn restore(&mut self, data: &Json) {
        todo!()
    }
}

/// How many cyclists this run has drawn from its pelican bag: how far into the bag the next cyclist draws. Run-
/// scoped, a registered part of the run (`RunSubState`) held as `run.pelican()`, and the whole state of the bag —
/// it is rebuilt from the run's seed and `MarbleBag.skip()`ped to this count, the way the poster tears' bag is
/// (`PosterState.tears_made()`). A lost day sets the bag back to the beginning of that day.
#[derive(Clone, Debug, PartialEq)]
pub struct PelicanState {
    /// Cyclists drawn from the bag so far this run.
    draws: i64,
    dawn: i64,
}

impl PelicanState {
    /// Cyclists drawn from the bag so far this run: how far `EventSpawner` skips a rebuilt bag.
    pub fn draws(&self) -> i64 {
        todo!()
    }

    /// One more cyclist drawn (`EventSpawner`).
    pub fn count_a_draw(&mut self) {
        todo!()
    }

    pub fn reset(&mut self) {
        todo!()
    }

    /// Photographs the count as the attempt about to be played found it.
    pub fn photograph(&mut self) {
        todo!()
    }

    /// Puts the count back where the photograph found it.
    pub fn give_back(&mut self) {
        todo!()
    }

    /// Everything a save carries, the photograph included, as plain JSON-safe values.
    pub fn to_data(&self) -> Json {
        todo!()
    }

    /// The other half of `to_data()`. JSON has no integer type, so every number is cast.
    pub fn restore(&mut self, data: &Json) {
        todo!()
    }
}

/// What is pasted on the city's walls this run, and how many tears she has made. Run-scoped, a registered part of
/// the run (`RunSubState`) held as `run.posters()`, and a fact about the run rather than about the seed: a crew
/// pastes where her walk sites it and a sheet tears where she pushes, so neither can be recomputed.
#[derive(Clone, Debug, PartialEq)]
pub struct PosterState {
    /// `Vector2i` front tile -> `{"kind", "tear", "under", "under_tear", "side"}`.
    cells: OrderedMap<Cell, PosterCell>,
    /// The last day whose dawn pasting is on the walls, so a day started twice — a retry, or a run resumed from a
    /// save — pastes its dawn exactly once, and a run started on a later day under `--day` catches up on every dawn
    /// before it.
    pasted_through: i64,
    /// How many tears she has made this run: how far into the marble bag the next tear draws.
    tears: i64,
    dawn: Option<PosterDawn>,
}

impl PosterState {
    /// A cell's sheet with no tear.
    pub const INTACT: i64 = -1;

    /// No sheet under the top one.
    pub const NONE: i64 = -1;

    pub fn reset(&mut self) {
        todo!()
    }

    /// Every cell with a sheet, `Vector2i` front tile -> its cell (`_cells`): the record itself, which a reader
    /// does not change; `paste()` and `tear()` do.
    pub fn cells(&self) -> &OrderedMap<Cell, PosterCell> {
        todo!()
    }

    /// The last day whose dawn pasting is on the walls (`_pasted_through`).
    pub fn pasted_through(&self) -> i64 {
        todo!()
    }

    /// Records the dawns through `day` as pasted, keeping a later day already recorded: the walls' own pasting
    /// (`PosterWalls`) and a stretch's, which pastes none (`City`).
    pub fn mark_pasted_through(&mut self, day: i64) {
        todo!()
    }

    /// Whether any sheet is on `tile`, torn or not.
    pub fn has_sheet(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The cell on `tile` (`kind`, `tear`, `under`, `under_tear`, `side`), or an empty one where no sheet is. It is
    /// the cell itself, so a front handed it draws what is pasted now.
    pub fn sheet_at(&self, tile: Cell) -> Option<&PosterCell> {
        todo!()
    }

    /// How many tears she has made this run (see `_tears`).
    pub fn tears_made(&self) -> i64 {
        todo!()
    }

    /// Counts one more tear made.
    pub fn count_a_tear(&mut self) {
        todo!()
    }

    /// Whether the top sheet on `tile` is there and not torn.
    pub fn has_intact_sheet(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Whether the top sheet on `tile` is torn.
    pub fn is_torn(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Pastes a new `kind` on `tile`. Over an older sheet, `offset` keeps the old top sheet showing beneath the new
    /// one, shifted `side` (+1 or -1); otherwise the new sheet covers the old exactly and replaces it. Whatever was
    /// under the old sheet is covered for good either way.
    pub fn paste(&mut self, tile: Cell, kind: i64, offset: bool, side: i64) {
        todo!()
    }

    /// Tears the top sheet on `tile` the `tear`th way. Answers whether there was an intact sheet to tear.
    pub fn tear(&mut self, tile: Cell, tear_index: i64) -> bool {
        todo!()
    }

    /// Photographs the walls as the attempt about to be played found them. See the class note.
    pub fn photograph(&mut self) {
        todo!()
    }

    /// Puts the walls back where the photograph found them.
    pub fn give_back(&mut self) {
        todo!()
    }

    /// Everything a save carries, the photograph included, as plain JSON-safe values.
    pub fn to_data(&self) -> Json {
        todo!()
    }

    /// The other half of `to_data()`. JSON has no integer type, so every number is cast.
    pub fn restore(&mut self, data: &Json) {
        todo!()
    }
}
