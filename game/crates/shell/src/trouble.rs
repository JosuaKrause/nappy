//! What is said and kept when the game breaks.

use crate::kept::names_begin_with;
use base::{BuildInfo, Json, OrderedMap};

/// What the page says when the game stopped by a fault of ours.
pub const FAULT_SENTENCE: &str = rows::texts::FAULT;
/// What it says when it never came as far as a game.
pub const NO_START_SENTENCE: &str = rows::texts::NO_START;

/// The name it is kept under in the browser until the next start, written past the game's store, since the game is not
/// asked any more. It begins as every name of the page does, and the release candidate's has an end of its own, as its
/// save has: the root and `/rc/` share the browser's store, and a fault of one page taken by another would give that
/// page's day back for nothing.
pub(crate) fn fault_name(is_a_trial: bool, build: &BuildInfo) -> String {
    let of_the_channel = if build.is_the_release_candidate() {
        "-rc"
    } else {
        ""
    };
    format!("{}fault{of_the_channel}", names_begin_with(is_a_trial))
}
/// The longest text of it that is kept: the browser's store is small, and the save needs it more.
const LONGEST: usize = 2000;

/// What stopped the game, as far as its count goes.
#[derive(Clone, Copy, Debug)]
pub(crate) enum Stop<'a> {
    /// A panic of ours, at this file, line and column.
    Panic(&'a str),
    /// The drawing surface was taken away and did not come back. No place in the source is to blame for it by name, so
    /// it has a name of its own.
    LostSurface,
}

/// The name a stop is counted under, `None` where it is not counted. A page that never came as far as a game did not
/// load, whatever stopped it, a browser without WebGL among them, and no fault is counted for it; its visit is
/// `count.js`'s and is counted all the same (docs/TELEMETRY.md, "The page counts visits"). `has_begun` is whether a
/// picture of the game was ever asked for.
pub(crate) fn counted_as(stop: Stop<'_>, has_begun: bool) -> Option<String> {
    if !has_begun {
        return None;
    }
    Some(match stop {
        Stop::Panic(place) => name_of_a_panic(place),
        Stop::LostSurface => "nappy-fault-surface".to_owned(),
    })
}

/// The name a panic is counted under, made of where it stopped: the crate's folder, the file and the line, with
/// nothing of the machine that built the page. It begins with `nappy-`, as every count of the game does.
fn name_of_a_panic(place: &str) -> String {
    let parts: Vec<&str> = place.split(['/', '\\']).collect();
    let source = parts.iter().rposition(|part| *part == "src");
    let from = source.map_or(parts.len() - 1, |at| at.saturating_sub(1));
    let mut name = "nappy-fault".to_owned();
    for part in parts[from..].iter().filter(|part| **part != "src") {
        // The file at the end carries its line and its column, and the column is nothing to look up.
        let mut words = part.split(':');
        let file = words.next().unwrap_or_default();
        for word in [file.trim_end_matches(".rs")]
            .into_iter()
            .chain(words.next())
        {
            if !word.is_empty() {
                name = format!("{name}-{word}");
            }
        }
    }
    name.replace('_', "-").to_lowercase()
}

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
