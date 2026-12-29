//! What the run has shown and used up besides: hints, the pelican's draws, the posters on the walls.
//!
//! Replaces `src/run/hint_ledger.gd`, `src/city/pelican_state.gd`, `src/city/poster_state.gd`.

use crate::below::*;
use crate::record::{cell_of, list, record, whole};

/// How often something that is counted over a run may have come: far more often than fourteen days have room for, and no more
/// than is drawn again in a moment, since a bag is brought back to where a run left it draw by draw.
const COUNTED: std::ops::RangeInclusive<i64> = 0..=100_000;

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
        (limit - self.shows_of(hint)).max(0)
    }

    /// Whether `hint` may show once more, `limit` being the most shows its lesson gets.
    pub fn has_shows_left(&self, hint: &str, limit: i64) -> bool {
        self.shows_left(hint, limit) > 0
    }

    /// What has been shown under ids that start with `hint/` (a thing's row or a case), by the part after the
    /// slash.
    pub fn shown_under(&self, hint: &str) -> OrderedMap<String, i64> {
        let prefix = format!("{hint}/");
        self.shown
            .iter()
            .filter(|&(_, &shows)| shows > 0)
            .filter_map(|(id, &shows)| Some((id.strip_prefix(&prefix)?.to_owned(), shows)))
            .collect()
    }

    /// Counts one show of `hint` and answers how many it has had now. A show of a lesson that
    /// `stays_through_a_lost_day` is counted in the dawn's photograph too, so that no lost attempt gives it back;
    /// it is a show she has seen, and is never refunded.
    /// The old default of `stays_through_a_lost_day`: `false`.
    pub fn record_show(&mut self, hint: &str, stays_through_a_lost_day: bool) -> i64 {
        let shows = self.shows_of(hint) + 1;
        self.shown.insert(hint.to_owned(), shows);
        if stays_through_a_lost_day {
            *self.dawn_shown.get_or_insert_with(hint.to_owned(), || 0) += 1;
        }
        shows
    }

    /// Gives back one show of `hint`, never below none: a bubble taken down before she could see it.
    ///
    /// A hint never counted is written into the save with 0, as `refund_show()` of the old `hint_ledger.gd` does:
    /// a fault of the old game, carried over and not mended here, so no early return for a hint with no entry.
    pub fn refund_show(&mut self, hint: &str) {
        let shows = (self.shows_of(hint) - 1).max(0);
        self.shown.insert(hint.to_owned(), shows);
    }

    pub fn reset(&mut self) {
        // Each walk takes the ledger apart with no `..`: a field added later does not compile until it is in each.
        let Self { shown, dawn_shown } = self;
        shown.clear();
        dawn_shown.clear();
    }

    pub fn photograph(&mut self) {
        let Self { shown, dawn_shown } = self;
        dawn_shown.clone_from(shown);
    }

    pub fn give_back(&mut self) {
        let Self { shown, dawn_shown } = self;
        shown.clone_from(dawn_shown);
    }

    pub fn to_data(&self) -> Json {
        let Self { shown, dawn_shown } = self;
        record([
            ("shown", counts_as_data(shown)),
            ("dawn_shown", counts_as_data(dawn_shown)),
        ])
    }

    pub fn restore(&mut self, data: &Json) {
        let Self { shown, dawn_shown } = self;
        *shown = counts_from_data(data.get("shown"));
        *dawn_shown = counts_from_data(data.get("dawn_shown"));
    }

    /// [`RunState::is_one_the_game_writes`].
    pub(super) fn is_one_the_game_writes(&self) -> bool {
        let Self { shown, dawn_shown } = self;
        let mut counts = shown.iter().chain(dawn_shown.iter());
        counts.all(|(_, count)| COUNTED.contains(count))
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
        self.draws
    }

    /// One more cyclist drawn (`EventSpawner`).
    pub fn count_a_draw(&mut self) {
        self.draws += 1;
    }

    pub fn reset(&mut self) {
        let Self { draws, dawn } = self;
        *draws = 0;
        *dawn = 0;
    }

    /// Photographs the count as the attempt about to be played found it.
    pub fn photograph(&mut self) {
        let Self { draws, dawn } = self;
        *dawn = *draws;
    }

    /// Puts the count back where the photograph found it.
    pub fn give_back(&mut self) {
        let Self { draws, dawn } = self;
        *draws = *dawn;
    }

    /// Everything a save carries, the photograph included, as plain JSON-safe values.
    pub fn to_data(&self) -> Json {
        let Self { draws, dawn } = self;
        record([("draws", Json::Whole(*draws)), ("dawn", Json::Whole(*dawn))])
    }

    /// The other half of `to_data()`. JSON has no integer type, so every number is cast.
    pub fn restore(&mut self, data: &Json) {
        let Self { draws, dawn } = self;
        *draws = whole(data.get("draws")).unwrap_or(0);
        *dawn = whole(data.get("dawn")).unwrap_or(0);
    }

    /// [`RunState::is_one_the_game_writes`].
    pub(super) fn is_one_the_game_writes(&self) -> bool {
        let Self { draws, dawn } = self;
        COUNTED.contains(draws) && COUNTED.contains(dawn)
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
        // Each walk takes the walls apart with no `..`: a field added later does not compile until it is in each.
        let Self {
            cells,
            pasted_through,
            tears,
            dawn,
        } = self;
        cells.clear();
        *pasted_through = 0;
        *tears = 0;
        *dawn = None;
    }

    /// Every cell with a sheet, `Vector2i` front tile -> its cell (`_cells`): the record itself, which a reader
    /// does not change; `paste()` and `tear()` do.
    pub fn cells(&self) -> &OrderedMap<Cell, PosterCell> {
        &self.cells
    }

    /// The last day whose dawn pasting is on the walls (`_pasted_through`).
    pub fn pasted_through(&self) -> i64 {
        self.pasted_through
    }

    /// Records the dawns through `day` as pasted, keeping a later day already recorded: the walls' own pasting
    /// (`PosterWalls`) and a stretch's, which pastes none (`City`).
    pub fn mark_pasted_through(&mut self, day: i64) {
        self.pasted_through = self.pasted_through.max(day);
    }

    /// Whether any sheet is on `tile`, torn or not.
    pub fn has_sheet(&self, tile: Cell) -> bool {
        self.cells.has(&tile)
    }

    /// The cell on `tile` (`kind`, `tear`, `under`, `under_tear`, `side`), or an empty one where no sheet is. It is
    /// the cell itself, so a front handed it draws what is pasted now.
    pub fn sheet_at(&self, tile: Cell) -> Option<&PosterCell> {
        self.cells.get(&tile)
    }

    /// How many tears she has made this run (see `_tears`).
    pub fn tears_made(&self) -> i64 {
        self.tears
    }

    /// Counts one more tear made.
    pub fn count_a_tear(&mut self) {
        self.tears += 1;
    }

    /// Whether the top sheet on `tile` is there and not torn.
    pub fn has_intact_sheet(&self, tile: Cell) -> bool {
        self.cells
            .get(&tile)
            .is_some_and(|cell| cell.tear == Self::INTACT)
    }

    /// Whether the top sheet on `tile` is torn.
    pub fn is_torn(&self, tile: Cell) -> bool {
        self.cells
            .get(&tile)
            .is_some_and(|cell| cell.tear != Self::INTACT)
    }

    /// Pastes a new `kind` on `tile`. Over an older sheet, `offset` keeps the old top sheet showing beneath the new
    /// one, shifted `side` (+1 or -1); otherwise the new sheet covers the old exactly and replaces it. Whatever was
    /// under the old sheet is covered for good either way.
    pub fn paste(&mut self, tile: Cell, kind: i64, offset: bool, side: i64) {
        let mut cell = PosterCell {
            kind,
            tear: Self::INTACT,
            under: Self::NONE,
            under_tear: Self::INTACT,
            side,
        };
        if offset && let Some(old) = self.cells.get(&tile) {
            cell.under = old.kind;
            cell.under_tear = old.tear;
        }
        self.cells.insert(tile, cell);
    }

    /// Tears the top sheet on `tile` the `tear`th way. Answers whether there was an intact sheet to tear.
    pub fn tear(&mut self, tile: Cell, tear_index: i64) -> bool {
        if !self.has_intact_sheet(tile) {
            return false;
        }
        if let Some(cell) = self.cells.get_mut(&tile) {
            cell.tear = tear_index;
        }
        true
    }

    /// Photographs the walls as the attempt about to be played found them. See the class note.
    pub fn photograph(&mut self) {
        let Self {
            cells,
            pasted_through,
            tears,
            dawn,
        } = self;
        *dawn = Some(PosterDawn {
            cells: cells.clone(),
            pasted_through: *pasted_through,
            tears: *tears,
        });
    }

    /// Puts the walls back where the photograph found them.
    pub fn give_back(&mut self) {
        let Some(photographed) = self.dawn.clone() else {
            self.reset();
            return;
        };
        let PosterDawn {
            cells: dawn_cells,
            pasted_through: dawn_pasted_through,
            tears: dawn_tears,
        } = photographed;
        let Self {
            cells,
            pasted_through,
            tears,
            // The photograph stays for another attempt.
            dawn: _,
        } = self;
        *cells = dawn_cells;
        *pasted_through = dawn_pasted_through;
        *tears = dawn_tears;
    }

    /// Everything a save carries, the photograph included, as plain JSON-safe values.
    pub fn to_data(&self) -> Json {
        let Self {
            cells,
            pasted_through,
            tears,
            dawn,
        } = self;
        let dawn = match dawn {
            Some(PosterDawn {
                cells,
                pasted_through,
                tears,
            }) => walls_as_data(cells, *pasted_through, *tears),
            None => record([]),
        };
        let mut data = walls_entries(cells, *pasted_through, *tears);
        data.insert("dawn".to_owned(), dawn);
        Json::Record(data)
    }

    /// The other half of `to_data()`. JSON has no integer type, so every number is cast.
    pub fn restore(&mut self, data: &Json) {
        let PosterDawn {
            cells: saved_cells,
            pasted_through: saved_pasted_through,
            tears: saved_tears,
        } = walls_from_data(data);
        let Self {
            cells,
            pasted_through,
            tears,
            dawn,
        } = self;
        *cells = saved_cells;
        *pasted_through = saved_pasted_through;
        *tears = saved_tears;
        *dawn = match data.get("dawn") {
            Some(dawn @ Json::Record(entries)) if !entries.is_empty() => {
                Some(walls_from_data(dawn))
            }
            _ => None,
        };
    }

    /// [`RunState::is_one_the_game_writes`]. A sheet or a tear there is none of is drawn by nobody.
    pub(super) fn is_one_the_game_writes(&self) -> bool {
        let Self {
            cells: _,
            pasted_through,
            tears,
            dawn,
        } = self;
        let is_one = |pasted_through: &i64, tears: &i64| {
            (0..=tuning::RUN_LENGTH_DAYS).contains(pasted_through) && COUNTED.contains(tears)
        };
        is_one(pasted_through, tears)
            && dawn
                .as_ref()
                .is_none_or(|dawn| is_one(&dawn.pasted_through, &dawn.tears))
    }
}

impl HintLedger {
    pub(crate) fn new() -> Self {
        Self {
            shown: OrderedMap::new(),
            dawn_shown: OrderedMap::new(),
        }
    }

    /// How many times `hint` has shown this run.
    fn shows_of(&self, hint: &str) -> i64 {
        self.shown.get(&hint.to_owned()).copied().unwrap_or(0)
    }
}

impl PelicanState {
    pub(crate) fn new() -> Self {
        Self { draws: 0, dawn: 0 }
    }
}

impl PosterState {
    /// Bare walls.
    pub(crate) fn new() -> Self {
        Self {
            cells: OrderedMap::new(),
            pasted_through: 0,
            tears: 0,
            dawn: None,
        }
    }
}

fn counts_as_data(counts: &OrderedMap<String, i64>) -> Json {
    Json::Record(
        counts
            .iter()
            .map(|(hint, &shows)| (hint.clone(), Json::Whole(shows)))
            .collect(),
    )
}

fn counts_from_data(data: Option<&Json>) -> OrderedMap<String, i64> {
    let Some(entries) = data.and_then(Json::as_record) else {
        return OrderedMap::new();
    };
    entries
        .iter()
        .filter_map(|(hint, shows)| Some((hint.clone(), whole(Some(shows))?)))
        .collect()
}

/// The walls' fields as the save keys them: the cells as rows, the last day pasted and the tears.
fn walls_entries(
    cells: &OrderedMap<Cell, PosterCell>,
    pasted_through: i64,
    tears: i64,
) -> OrderedMap<String, Json> {
    let rows = cells
        .iter()
        .map(|(tile, cell)| {
            let PosterCell {
                kind,
                tear,
                under,
                under_tear,
                side,
            } = *cell;
            record([
                ("x", Json::Whole(i64::from(tile.x))),
                ("y", Json::Whole(i64::from(tile.y))),
                ("k", Json::Whole(kind)),
                ("t", Json::Whole(tear)),
                ("u", Json::Whole(under)),
                ("ut", Json::Whole(under_tear)),
                ("s", Json::Whole(side)),
            ])
        })
        .collect();
    let mut entries = OrderedMap::new();
    entries.insert("cells".to_owned(), Json::List(rows));
    entries.insert("pasted_through".to_owned(), Json::Whole(pasted_through));
    entries.insert("tears".to_owned(), Json::Whole(tears));
    entries
}

fn walls_as_data(cells: &OrderedMap<Cell, PosterCell>, pasted_through: i64, tears: i64) -> Json {
    Json::Record(walls_entries(cells, pasted_through, tears))
}

/// Reads what `walls_as_data()` writes; a row that lacks a tile is left out.
fn walls_from_data(data: &Json) -> PosterDawn {
    let cells = list(data.get("cells"))
        .iter()
        .filter_map(|row| {
            let field = |name| whole(row.get(name));
            Some((
                cell_of(row)?,
                PosterCell {
                    kind: field("k")?,
                    tear: field("t")?,
                    under: field("u")?,
                    under_tear: field("ut")?,
                    side: field("s")?,
                },
            ))
        })
        .collect();
    PosterDawn {
        cells,
        pasted_through: whole(data.get("pasted_through")).unwrap_or(0),
        tears: whole(data.get("tears")).unwrap_or(0),
    }
}

#[cfg(test)]
mod tests;
