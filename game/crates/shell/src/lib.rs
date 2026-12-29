//! The page: loading, keys and touches, the store, sheets on demand, the fault page.
//!
//! **The only crate that knows the browser.** The root makes a [`Game`] and hands it to [`run`] from its `main`, which the browser starts
//! by itself; from then on the page calls it once a picture with what came in, how many steps are due and what it is lent
//! ([`Lent`]). What decides anything here is plain code with a test; what only a browser can do stands in `browser`,
//! which the tests of this machine never call.

mod away;
mod browser;
mod figures;
mod game;
mod kept;
mod keys;
mod loading;
mod names;
mod old_files;
mod pace;
mod sent_home;
mod sheets;
mod silence;
mod start_times;
#[cfg(test)]
mod tests;
mod trouble;

pub use browser::{Card, run};
pub use figures::Figures;
pub use game::{Asks, Game, Lent, Setup, Start, Surface};
pub use kept::{Kept, KeptStore, Settled};
pub use loading::Loading;
pub use old_files::{OldFile, OldFiles};
pub use pace::{Pace, Turn};
pub use sent_home::SentHome;
pub use sheets::{DaySheets, SheetFile, Sheets, SheetsNow};
pub use start_times::Clock;
pub use trouble::{FAULT_SENTENCE, Fault, NO_START_SENTENCE};

/// How long a step is.
pub const STEPS_A_SECOND: f64 = 30.0;
