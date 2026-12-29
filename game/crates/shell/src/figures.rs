//! What the page measures of itself.

mod spread;

use crate::{SheetsNow, Turn};
use base::{Json, OrderedMap};
use spread::Spread;

/// Below this a picture is told from its neighbor: what counts as a stutter.
const LONG_MS: f64 = 50.0;

/// **The figures the player can save as a file** (inbox #2866 in gentle-lynx): when the page came to each thing after it was
/// opened, how long pictures and steps took, and how much picture memory is held.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Figures {
    reached: Vec<(&'static str, f64)>,
    pictures: u32,
    steps: u32,
    long_pictures: u32,
    longest_ms: f64,
    between_ms: f64,
    work_ms: f64,
    longest_work_ms: f64,
    lost_seconds: f64,
    surfaces_lost: u32,
    sheets: SheetsNow,
    last: Option<f64>,
    /// What is taken again and again, by its name in the file.
    spreads: OrderedMap<&'static str, Spread>,
}

impl Figures {
    /// The page came to `what`, so many milliseconds after it was opened: "first_seen", "city_stands", "she_can_walk". Only
    /// the first time counts.
    pub fn reach(&mut self, what: &'static str, now: f64) {
        if !self.reached.iter().any(|(there, _)| *there == what) {
            self.reached.push((what, now));
        }
    }

    /// `what` was so much this time: how long a step took, how many cars are out. The file has the middle one and the one that
    /// only one in a hundred passed.
    pub fn note(&mut self, what: &'static str, value: f64) {
        if self.spreads.get(&what).is_none() {
            self.spreads.insert(what, Spread::default());
        }
        if let Some(spread) = self.spreads.get_mut(&what) {
            spread.take(value);
        }
    }

    /// One picture was made: asked for at `now`, and the game was at work for `work_ms`.
    pub(crate) fn picture(&mut self, now: f64, turn: &Turn, work_ms: f64, sheets: SheetsNow) {
        if let Some(last) = self.last.replace(now) {
            let between = now - last;
            self.pictures += 1;
            self.between_ms += between;
            self.longest_ms = self.longest_ms.max(between);
            self.long_pictures += u32::from(between > LONG_MS);
            self.note("between_pictures_ms", between);
        }
        self.note("work_ms", work_ms);
        self.steps += turn.steps;
        self.work_ms += work_ms;
        self.longest_work_ms = self.longest_work_ms.max(work_ms);
        self.lost_seconds += turn.lost;
        self.sheets = sheets;
    }

    /// The page is not seen: the time until the next picture is nobody's.
    pub(crate) fn rest(&mut self) {
        self.last = None;
    }

    pub(crate) fn lost_the_surface(&mut self) {
        self.surfaces_lost += 1;
    }

    pub fn pictures_a_second(&self) -> f64 {
        if self.between_ms > 0.0 {
            f64::from(self.pictures) * 1000.0 / self.between_ms
        } else {
            0.0
        }
    }

    /// The file.
    pub fn text(&self, build: &str) -> String {
        let number = |value: f64| Json::Number((value * 1000.0).round() / 1000.0);
        let mut reached = OrderedMap::new();
        for (what, now) in &self.reached {
            reached.insert(format!("{what}_ms"), number(*now));
        }
        let mut record = OrderedMap::new();
        record.insert("build".to_owned(), Json::Text(build.to_owned()));
        record.insert("reached".to_owned(), Json::Record(reached));
        let megabytes = |bytes: u64| bytes as f64 / 1.0e6;
        let mean_work = self.work_ms / f64::from(self.pictures.max(1));
        for (name, value) in [
            ("pictures", f64::from(self.pictures)),
            ("pictures_a_second", self.pictures_a_second()),
            ("pictures_over_50_ms", f64::from(self.long_pictures)),
            ("longest_picture_ms", self.longest_ms),
            ("steps", f64::from(self.steps)),
            ("work_a_picture_ms", mean_work),
            ("longest_work_ms", self.longest_work_ms),
            ("seconds_the_world_left_out", self.lost_seconds),
            ("surfaces_lost", f64::from(self.surfaces_lost)),
            ("sheets_held", self.sheets.held as f64),
            ("sheets_megabytes", megabytes(self.sheets.bytes)),
            ("sheets_most_megabytes", megabytes(self.sheets.most_bytes)),
        ] {
            record.insert(name.to_owned(), number(value));
        }
        for (what, spread) in self.spreads.iter() {
            record.insert(format!("{what}_middle"), number(spread.at(0.5)));
            record.insert(
                format!("{what}_worst_of_a_hundred"),
                number(spread.at(0.99)),
            );
        }
        Json::Record(record).write("  ", false)
    }
}

#[cfg(test)]
mod tests;
