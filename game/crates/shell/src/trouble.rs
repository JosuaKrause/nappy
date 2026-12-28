//! What is said and kept when the game breaks.

use crate::kept::names_begin_with;
use base::{Json, OrderedMap};

/// What the page says when the game stopped by a fault of ours.
pub const FAULT_SENTENCE: &str =
    "Something in the game broke: tap to begin this day again, at no cost of a nerve.";
/// What it says when it never came as far as a game.
pub const NO_START_SENTENCE: &str = "The game did not load: tap to try again.";

/// The name it is kept under in the browser until the next start, written past the game's store, since the game is not
/// asked any more. It begins as every name of the page does: a trial's fault is none of the released game's, which
/// would give its day back for nothing.
pub(crate) fn fault_name(is_a_trial: bool) -> String {
    format!("{}fault", names_begin_with(is_a_trial))
}
/// The longest text of it that is kept: the browser's store is small, and the save needs it more.
const LONGEST: usize = 2000;

/// **A fault that stopped the page.** It is kept before anything else is done, and the next start takes it
/// ([`crate::Lent::fault`]): the game writes it into its log, and the day that was under way begins again without the nerve
/// that leaving one costs.
#[derive(Clone, Debug, PartialEq)]
pub struct Fault {
    pub what: String,
    /// The file and the line, or empty where the browser stopped us and not the game itself.
    pub place: String,
    pub build: String,
}

impl Fault {
    pub fn text(&self) -> String {
        let short = |text: &str| Json::Text(text.chars().take(LONGEST).collect());
        let mut record = OrderedMap::new();
        record.insert("what".to_owned(), short(&self.what));
        record.insert("place".to_owned(), short(&self.place));
        record.insert("build".to_owned(), short(&self.build));
        Json::Record(record).write("", false)
    }

    /// Whatever was kept was a fault, so a text nobody can read is one of which nothing is known.
    pub fn read(text: &str) -> Self {
        let record = Json::parse(text).ok();
        let word = |name: &str| {
            let word = record.as_ref()?.get(name)?.as_str()?;
            Some(word.to_owned())
        };
        Self {
            what: word("what").unwrap_or_else(|| "a fault that cannot be read".to_owned()),
            place: word("place").unwrap_or_default(),
            build: word("build").unwrap_or_default(),
        }
    }

    /// One line for the log.
    pub fn line(&self) -> String {
        let what = self.what.replace('\n', " ");
        format!("fault at {} in {}: {what}", self.place, self.build)
    }
}

#[cfg(test)]
mod tests;
