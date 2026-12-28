//! What the game counts, writes down and photographs, and how far it says its start is.

use crate::start_times::StartTimes;
use ports::{MapDrawing, Page, StartMoment};

/// The most lines of the log that are held: hours of play, and still little beside one sheet.
const MOST_LINES: usize = 50_000;

/// The counts, the log and the pictures the game asks for in one picture, for the browser to carry out after it. Nothing
/// of it reaches the game again, whatever becomes of it.
#[derive(Clone, Debug, Default)]
pub struct SentHome {
    counts: Vec<String>,
    lines: Vec<String>,
    pictures: Vec<String>,
    left_out: usize,
    pub(crate) start: StartTimes,
}

impl SentHome {
    pub(crate) fn take_counts(&mut self) -> Vec<String> {
        std::mem::take(&mut self.counts)
    }

    pub(crate) fn take_pictures(&mut self) -> Vec<String> {
        std::mem::take(&mut self.pictures)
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
    /// A page has no folder for the log's maps: the old game writes them into one of the browser's that nothing hands
    /// out, and this keeps none.
    fn keep_the_map(&mut self, _name: &str, _map: MapDrawing) {}
    fn start_comes_to(&mut self, moment: StartMoment) {
        self.start.come_to(moment);
    }
}

#[cfg(test)]
mod tests;
