//! The seconds one start of the page took, in a line on the page and as a file.
//!
//! Replaces `src/ui/start_times.gd`: the same two moments, line and file, so that a start of the old page and one of this
//! are laid side by side (docs/TELEMETRY.md, "The page's start, in seconds").

use base::{Json, OrderedMap, words};
use ports::StartMoment;
use rows::texts;

/// What reads the page's clock: milliseconds since the browser began to open the page.
pub(crate) type Clock = fn() -> f64;

/// **Counted only where the page's address asks for it**, else no clock is read and nothing is shown. The figures are the
/// page's first start's: once that is over the line goes and none comes again.
#[derive(Clone, Debug, Default)]
pub(crate) struct StartTimes {
    clock: Option<Clock>,
    /// The second at which the city stood.
    city: Option<f64>,
    /// What had not come yet then, once that was asked.
    still_to_come: Option<Vec<String>>,
    /// The next picture drawn is the first she could walk from.
    waits_for_a_picture: bool,
    is_over: bool,
    /// The line is to be taken away, or never put up.
    goes: bool,
}

/// What the page does about its line.
#[derive(Clone, Debug, PartialEq)]
pub(crate) enum StartLine {
    Comes(StartFigures),
    Goes,
}

/// The two moments, in seconds. A start that made no city has the second alone.
#[derive(Clone, Debug, PartialEq)]
pub(crate) struct StartFigures {
    pub(crate) city: Option<f64>,
    pub(crate) walk: f64,
    /// The sheets that had not come when the city stood: this page fetches what is out of sight afterwards.
    pub(crate) still_to_come: Vec<String>,
}

impl StartTimes {
    pub(crate) fn on(clock: Clock) -> Self {
        Self {
            clock: Some(clock),
            ..Self::default()
        }
    }

    pub(crate) fn come_to(&mut self, moment: StartMoment) {
        let Some(clock) = self.clock.filter(|_| !self.is_over) else {
            return;
        };
        match moment {
            StartMoment::CityStands => self.city = Some(clock() / 1000.0),
            StartMoment::SheCanWalkFromTheNextPicture => self.waits_for_a_picture = true,
            StartMoment::IsOver => {
                self.is_over = true;
                self.goes = true;
                self.waits_for_a_picture = false;
            }
        }
    }

    /// A picture was drawn. `still_to_come` says which sheets are not here, and is asked once.
    pub(crate) fn a_picture_is_drawn(
        &mut self,
        still_to_come: impl FnOnce() -> Vec<String>,
    ) -> Option<StartLine> {
        let clock = self.clock?;
        if std::mem::take(&mut self.goes) {
            return Some(StartLine::Goes);
        }
        if self.city.is_some() && self.still_to_come.is_none() {
            self.still_to_come = Some(still_to_come());
        }
        std::mem::take(&mut self.waits_for_a_picture).then(|| {
            StartLine::Comes(StartFigures {
                city: self.city,
                walk: clock() / 1000.0,
                still_to_come: self.still_to_come.clone().unwrap_or_default(),
            })
        })
    }
}

impl StartFigures {
    /// The line the page shows.
    pub(crate) fn line(&self) -> String {
        let seconds = |line: &str, value: f64| line.replacen("%.1f", &words::fixed(value, 1), 1);
        match self.city {
            Some(city) => seconds(&seconds(texts::START_TIMES, city), self.walk),
            None => seconds(texts::START_TIMES_NO_CITY, self.walk),
        }
    }

    /// The file: the build, the two figures, and `facts`, what the browser says of the download, the screen and itself, as
    /// the page's script writes them. Nothing about the player and nothing of their run.
    pub(crate) fn text(&self, build: &str, facts: &str) -> String {
        let rounded = |seconds: f64| Json::Number((seconds * 1000.0).round() / 1000.0);
        let mut file = OrderedMap::new();
        let mut says = |what: &str, value: Json| {
            file.insert(what.to_owned(), value);
        };
        says("schema", Json::Text("nappy-start-times".to_owned()));
        says("schema_version", Json::Number(1.0));
        says("build", Json::Text(build.to_owned()));
        says("city_stands_seconds", self.city.map_or(Json::Null, rounded));
        says("she_can_walk_seconds", rounded(self.walk));
        let to_come = self.still_to_come.iter().cloned().map(Json::Text);
        says("still_to_come", Json::List(to_come.collect()));
        if let Ok(Json::Record(facts)) = Json::parse(facts) {
            for (what, value) in facts.iter() {
                says(what, value.clone());
            }
        }
        Json::Record(file).write("  ", true)
    }
}

#[cfg(test)]
mod tests;
