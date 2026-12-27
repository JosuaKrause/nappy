//! What the page and the game say to each other.

use crate::{Fault, Figures, Loading, OldFiles, Settled, SheetFile, Sheets, Turn};
use paint::card::CardWork;
use ports::{Page, ScreenFit, ScreenInput, Store};

/// What the page knows before there is a game.
#[derive(Clone, Debug, PartialEq)]
pub struct Start {
    /// What stands behind `?` in the page's address.
    pub query: String,
    /// The browser says that there is a touchscreen.
    pub has_touch: bool,
    /// The files [`crate::run`] was asked for, in their order.
    pub texts: Vec<String>,
}

/// What the root makes of it.
pub struct Setup {
    pub(crate) game: Box<dyn Game>,
    pub(crate) files: Vec<SheetFile>,
    pub(crate) build: String,
    pub(crate) has_touch: bool,
    pub(crate) most_px: Option<f64>,
    pub(crate) shows_figures: bool,
    pub(crate) shows_start_times: bool,
}

impl Setup {
    /// `files` in the order of [`paint::SheetId`]; `build` as a fault and the figures name it.
    pub fn new(game: Box<dyn Game>, files: Vec<SheetFile>, build: String, has_touch: bool) -> Self {
        Self {
            game,
            files,
            build,
            has_touch,
            most_px: None,
            shows_figures: false,
            shows_start_times: false,
        }
    }

    /// No more px of the picture for each px of the page than this.
    pub fn with_at_most_px(self, most_px: Option<f64>) -> Self {
        Self { most_px, ..self }
    }

    /// The page has a line on which its figures and the log are saved as files.
    pub fn with_figures(self, shows_figures: bool) -> Self {
        Self {
            shows_figures,
            ..self
        }
    }

    /// The page reads its clock at the moments of its start and shows them ([`ports::Page::start_comes_to`]).
    pub fn with_start_times(self, shows_start_times: bool) -> Self {
        Self {
            shows_start_times,
            ..self
        }
    }
}

/// What the root hands to the page.
pub trait Game {
    /// One picture: first what came in, then the steps that are due, then the drawing. **While something is still made or fetched
    /// it says so** ([`Lent::loading`]) and does a little of it at each call, so that the page never stands still.
    fn picture(&mut self, lent: &mut Lent<'_>);

    /// The browser gave the drawing surface back after it took it away: what the card was told has to be told again. The
    /// sheets come again by themselves.
    fn surface_is_new(&mut self) {}
}

/// What the game is lent for one picture.
pub struct Lent<'a> {
    pub turn: &'a Turn,
    /// The device's clock when the browser asked for this picture, in milliseconds since the page was opened.
    pub now: &'a f64,
    /// Which picture this is.
    pub picture: &'a u64,
    pub input: &'a [ScreenInput],
    /// The picture's own px, which on a phone are finer than the page's.
    pub fit: &'a ScreenFit,
    /// What stands behind `?` in the page's address.
    pub query: &'a str,
    pub store: &'a mut dyn Store,
    /// What became of the writes since the last picture.
    pub settled: &'a [Settled],
    /// The fault that stopped the page before this start, in its first picture alone.
    pub fault: &'a Option<Fault>,
    pub sheets: &'a mut Sheets,
    pub old_files: &'a mut OldFiles,
    /// The counts, the log and the pictures kept for it ([`ports::Page`]).
    pub page: &'a mut dyn Page,
    pub loading: &'a mut Loading,
    pub figures: &'a mut Figures,
    pub surface: &'a mut dyn Surface,
}

/// The canvas, as far as what the painter wrote says what stands on it.
pub trait Surface {
    /// Whether anything can be drawn: the card's programs are made beside the start, and until they are there what is carried
    /// out is lost. The game waits for it as it waits for its sheets.
    fn is_ready(&mut self) -> bool;
    /// One picture: the canvas is cleared to black and the calls are carried out in their order ([`paint::card`]).
    fn carry_out(&mut self, work: &CardWork);
}
