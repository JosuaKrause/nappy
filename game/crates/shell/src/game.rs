//! What the page and the game say to each other.

use crate::{Clock, DaySheets, Fault, Figures, Loading, OldFiles, Settled, SheetFile, Turn};
use paint::card::CardWork;
use ports::{Chance, Page, ScreenFit, ScreenInput, Store};

/// What the page knows before there is a game.
#[derive(Clone, Debug)]
pub struct Start {
    /// What stands behind `?` in the page's address.
    pub query: String,
    /// The browser says that there is a touchscreen.
    pub has_touch: bool,
    /// The files [`crate::run`] was asked for, in their order.
    pub texts: Vec<String>,
    /// The device's clock, for whoever keeps one beyond a picture ([`Lent::clock`] is the same one).
    pub clock: Clock,
}

/// What the root makes of it.
pub struct Setup {
    pub(crate) game: Box<dyn Game>,
    pub(crate) asks: Asks,
}

/// What a game asks of the page for as long as it runs.
#[derive(Clone, Debug, PartialEq)]
pub struct Asks {
    /// Where its sheets are, in the order of [`paint::SheetId`].
    pub files: Vec<SheetFile>,
    /// As a fault and the figures name it.
    pub build: String,
    /// It is laid out for fingers, and turned on a window that is upright.
    pub has_touch: bool,
    /// No more px of the picture for each px of the page than this.
    pub most_px: Option<f64>,
    /// The line under the picture calls the page a first look at the new game.
    pub is_a_first_look: bool,
    /// The line has the links that save the page's figures and its log as files, to be had when the game offers them
    /// ([`Game::offers_the_links`]). They are wired either way, so that the page's own check reaches both.
    pub shows_figures: bool,
    /// The page reads its clock at the moments of its start and shows them ([`ports::Page::start_comes_to`]).
    pub shows_start_times: bool,
}

impl Setup {
    pub fn new(game: Box<dyn Game>, asks: Asks) -> Self {
        Self { game, asks }
    }
}

/// What the root hands to the page.
pub trait Game {
    /// One picture: first what came in, then the steps that are due, then the drawing. **While something is still made or fetched
    /// it says so to the page** ([`Lent::loading`]), which keeps the line under the picture back until all of it is there,
    /// and does a little of it at each call, so that the page never stands still.
    fn picture(&mut self, lent: &mut Lent<'_>);

    /// The browser gave the drawing surface back after it took it away: what the card was told has to be told again. The
    /// sheets come again by themselves.
    fn surface_is_new(&mut self) {}

    /// The log as a file, for the page's link that saves it, where the game keeps one of its own: else it is what was told to
    /// [`ports::Page::log`]. The game says whether the store has more of it.
    fn log_file(&self, _store: &dyn Store) -> Option<String> {
        None
    }

    /// Whether the two links that save the page's figures and its log are to be had now, on a page that has them
    /// ([`Asks::shows_figures`]). Asked after each picture. They lie over the picture, so a game offers them only where
    /// nothing under them is played. A page that stopped on a fault puts them away whatever was said last, since none
    /// hands a file over then (`index.html`).
    fn offers_the_links(&self) -> bool {
        true
    }

    /// The words of a link to a file the game keeps for the player, beside the page's own two, where it keeps one.
    /// Asked once, as the page starts.
    fn file_link(&self) -> Option<&'static str> {
        None
    }

    /// That file's name and text, asked when the link is tapped. `time_of_day` is the date and the time where the player
    /// is, as a file's name can hold them (`2026-01-31T17-05-09`): no part reads a clock, and [`Lent`] tells the root
    /// only how long the page has been open.
    fn file(&mut self, _time_of_day: &str) -> Option<(String, String)> {
        None
    }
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
    pub chance: &'a mut dyn Chance,
    /// What became of the writes since the last picture.
    pub settled: &'a [Settled],
    /// The fault that stopped the page before this start, in its first picture alone.
    pub fault: &'a Option<Fault>,
    pub sheets: &'a mut dyn DaySheets,
    pub old_files: &'a mut OldFiles,
    /// The counts, the log and the pictures kept for it ([`ports::Page`]).
    pub page: &'a mut dyn Page,
    pub loading: &'a mut Loading,
    /// One line the page shows under the picture for as long as the game leaves it here.
    pub says: &'a mut Option<String>,
    /// The device's clock as it is when it is asked, in milliseconds since the page was opened: for how long something
    /// took, and never for the play.
    pub clock: &'a dyn Fn() -> f64,
    /// The date and the time where the player is, as a file's name can hold them (`2026-01-31T17-05-09`), for the head of
    /// a log.
    pub time_of_day: &'a dyn Fn() -> String,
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
