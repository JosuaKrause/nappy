//! What the game counts, writes down and photographs, and how far it says its start is.

use crate::start_times::StartTimes;
use ports::{Page, StartMoment};

/// What one field of a count says.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum CountField<'a> {
    Text(&'a str),
    Yes,
}

/// The fields a count goes to GoatCounter with: an event under its name, which counts every time it is sent. The site
/// keeps sessions for the page's visit, and `no_session` takes the event out of them (docs/TELEMETRY.md, "The page
/// counts visits"). The browser only puts these into the object it hands the counter.
pub(crate) fn count_fields(name: &str) -> [(&'static str, CountField<'_>); 4] {
    [
        ("path", CountField::Text(name)),
        ("title", CountField::Text(name)),
        ("event", CountField::Yes),
        ("no_session", CountField::Yes),
    ]
}

/// The most lines of the log that are held: hours of play, and still little beside one sheet.
const MOST_LINES: usize = 50_000;

/// The counts, the log and the pictures the game asks for in one picture, for the browser to carry out after it. Nothing
/// of it reaches the game again, whatever becomes of it.
#[derive(Clone, Debug, Default)]
pub struct SentHome {
    counts: Vec<String>,
    lines: Vec<String>,
    pictures: Vec<String>,
    files: Vec<(String, String)>,
    left_out: usize,
    /// Whether the page's counter had loaded when this picture was asked for.
    pub(crate) counter_is_there: bool,
    pub(crate) start: StartTimes,
}

impl SentHome {
    pub(crate) fn take_counts(&mut self) -> Vec<String> {
        std::mem::take(&mut self.counts)
    }

    pub(crate) fn take_pictures(&mut self) -> Vec<String> {
        std::mem::take(&mut self.pictures)
    }

    pub(crate) fn take_files(&mut self) -> Vec<(String, String)> {
        std::mem::take(&mut self.files)
    }

    /// The log as a file.
    pub fn log_text(&self) -> String {
        let mut text = self.lines.join("\n");
        if self.left_out > 0 {
            text = format!("{text}\n{} lines more were left out", self.left_out);
        }
        text + "\n"
    }
}

impl Page for SentHome {
    fn count(&mut self, name: &str) {
        self.counts.push(name.to_owned());
    }
    fn has_the_counter(&self) -> bool {
        self.counter_is_there
    }
    fn log(&mut self, line: &str) {
        if self.lines.len() < MOST_LINES {
            self.lines.push(line.to_owned());
        } else {
            self.left_out += 1;
        }
    }
    fn keep_the_picture(&mut self, name: &str) {
        self.pictures.push(name.to_owned());
    }
    fn keep_the_file(&mut self, name: &str, text: &str) {
        self.files.push((name.to_owned(), text.to_owned()));
    }
    fn start_comes_to(&mut self, moment: StartMoment) {
        self.start.come_to(moment);
    }
}

#[cfg(test)]
mod tests;
