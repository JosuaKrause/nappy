//! The log of the run, joined to the play: when each of `the_run_log`'s mechanisms is asked, and what it is lent.
//!
//! It only reads, so a day is the same with it open and without. While it is closed each of these does nothing.

use crate::events::Events;
use crate::people::People;
use crate::{City, Day};
use base::RunTrace;
use base::tuning::act_for_day;
use escape_building::Building;
use facts::{CityNow, RunState};
use ports::{Page, Told};
use rows::RunConfig;
use rows::day_spec::Section;
use screens::DangerEdge;
use the_run_log::{BadgeSeen, Book, Observer, Walk, session};

/// The kind under which the log holds what the page alone knows: what did not load, what broke, what it draws from. The
/// old game's log has no such line.
const OF_THE_PAGE: &str = "page";

/// The run's log and what watches the walk for it.
#[derive(Clone, Debug, Default)]
pub struct RunLog {
    book: Book,
    observer: Observer,
    /// The badges as they stand after each step. The screen's own are measured once a picture, and the log's lines are of
    /// steps.
    edge: DangerEdge,
    /// How much of what this step told the observer has heard.
    heard: usize,
    /// The walk has been looked at since it was planned.
    has_looked: bool,
}

/// What of the play a walk is watched with, lent for one call.
#[derive(Clone, Copy)]
pub(crate) struct Watched<'a> {
    pub city: &'a City,
    pub now: CityNow<'a>,
    /// The escape's building while she walks in it, where nothing is asked about streets.
    pub building: Option<&'a Building>,
    pub day: &'a Day,
    pub events: &'a Events,
    pub people: &'a People,
    pub run: &'a RunState,
}

impl Watched<'_> {
    fn walk<'a>(&'a self, badges: &'a [BadgeSeen]) -> Walk<'a> {
        let day = self.day;
        let number = u32::try_from(day.spec.day_number()).unwrap_or(0);
        let is_in_the_city = self.building.is_none();
        Walk {
            day: day.flow.now(number),
            her: day.her.now(),
            baby: day.baby.now(),
            world: match self.building {
                Some(building) => building,
                None => &self.now,
            },
            city: is_in_the_city.then_some(self.now),
            streets: is_in_the_city.then_some(&day.streets),
            routes: day.streets.routes().map(|routes| routes as _),
            events: Some((self.events.living(), self.events.living())),
            crowd: is_in_the_city.then(|| self.people.sources()),
            plans: Some(self.events.plans()),
            arcs: self.run.attempt_spend().block_arcs(),
            contact: self.events.tasks().contact_stands_at(),
            badges,
            section: match day.spec.section_kind() {
                Section::None => "",
                Section::Building => "the building",
                Section::City => "the city",
            },
        }
    }
}

impl RunLog {
    /// Opens the log of a run, where this page keeps one. `stamp` is the date and time, `version` what the page is
    /// built from, without its commit, and `played` whether a person is at the controls.
    pub fn open(&mut self, played: bool, stamp: &str, version: &str, config: &RunConfig) {
        self.book
            .open(played, stamp, version, &config.settings_in_words());
    }

    pub fn is_open(&self) -> bool {
        self.book.is_open()
    }

    /// Something the page alone knows.
    pub(crate) fn note_of_the_page(&mut self, line: &str) {
        self.book.note(OF_THE_PAGE, line);
    }

    /// A picture a person asked for at what `context` says, kept by the page under `name`. A page with no log keeps none.
    pub(crate) fn picture_asked(&mut self, context: &str, name: &str, page: &mut dyn Page) {
        session::picture_asked(&mut self.book, context, name, page);
    }

    /// How the names of this attempt's pictures say which it is, the first one too.
    pub(crate) fn attempt_in_a_name(&self) -> String {
        format!("-attempt{}", self.book.attempt())
    }

    /// What was left on `trace` since it was taken last.
    pub(crate) fn take(&mut self, trace: &mut RunTrace) {
        self.book.take_trace(trace);
    }

    /// The lines written since this was asked last.
    pub(crate) fn take_lines(&mut self) -> Vec<String> {
        self.book.take_lines()
    }

    /// A walk is planned and nobody has stepped yet: what its dawn left on `trace` stands under its header.
    /// `restarted`: a section of the escape that was lost and is tried again.
    pub(crate) fn a_walk_begins(
        &mut self,
        of: Watched<'_>,
        restarted: bool,
        config: &RunConfig,
        trace: &mut RunTrace,
    ) {
        if !self.is_open() {
            return;
        }
        let day = of.day.spec.day_number();
        let run_seed = of.run.header().run_seed();
        let heading = if of.day.spec.section_kind() == Section::None {
            session::Heading::Day {
                day,
                act: act_for_day(day),
                run_seed,
                city_seed: of.city.map.city_seed(),
                length: config.day_length_for(day),
            }
        } else {
            session::Heading::Section {
                day,
                title: of.day.spec.title(),
                run_seed,
                length: of.day.spec.seconds_on_the_clock(),
            }
        };
        session::world_stands(&mut self.book, heading, config.is_invincible());
        self.take(trace);
        let closes = of.day.spec.closes_the_streets();
        let walk = of.walk(&[]);
        session::day_planned(&mut self.book, &mut self.observer, &walk, closes, restarted);
        self.edge = DangerEdge::default();
        self.has_looked = false;
    }

    /// A step begins, and what the last one told is gone. **The walk is looked at once before its first step**, as the old
    /// game's picture before it did: from then on her time on and off the day's routes counts.
    pub(crate) fn a_step_begins(&mut self, of: Watched<'_>) {
        self.heard = 0;
        self.observer.a_step_begins();
        if self.is_open() && !self.has_looked && of.day.flow.is_running() {
            self.has_looked = true;
            self.observer.step(&mut self.book, &of.walk(&[]), &[], 0.0);
        }
    }

    /// A part of the step is through: what it left on `trace`, then what it told, so that the lines of the parts after it
    /// stand below both.
    pub(crate) fn hear(&mut self, of: Watched<'_>, told: &[Told], trace: &mut RunTrace) {
        let new = told.get(self.heard..).unwrap_or_default();
        if !self.is_open() || new.is_empty() {
            return;
        }
        self.take(trace);
        self.observer
            .hear_what_is_told(&mut self.book, &of.walk(&[]), new);
        self.heard = told.len();
    }

    /// The step is through: the lines it left on `trace`, then what is seen of it.
    pub(crate) fn see(&mut self, of: Watched<'_>, told: &[Told], delta: f64, trace: &mut RunTrace) {
        if !self.is_open() {
            return;
        }
        self.take(trace);
        let warned = of.events.manager().warnings().badges();
        let here = of.day.her.now().place;
        let view = of.day.view();
        self.edge
            .measure(delta, here, of.events.living(), &warned, &view);
        let seen = |coming: &screens::Coming| BadgeSeen {
            logged_name: coming.logged_name.clone(),
            distance: coming.distance,
            approach: coming.approach,
        };
        let badges: Vec<BadgeSeen> = self.edge.coming().iter().map(seen).collect();
        let new = told.get(self.heard..).unwrap_or_default();
        self.observer
            .step(&mut self.book, &of.walk(&badges), new, delta);
        self.heard = told.len();
    }

    /// The day is settled, and `told` holds how it ended: the outcome stands above the nerve it cost, which is on `trace`.
    pub(crate) fn the_day_ends(
        &mut self,
        of: Watched<'_>,
        told: &[Told],
        loss_reason: &str,
        trace: &mut RunTrace,
    ) {
        if !self.is_open() {
            return;
        }
        let walk = of.walk(&[]);
        let new = told.get(self.heard..).unwrap_or_default();
        self.observer.step(&mut self.book, &walk, new, 0.0);
        self.heard = told.len();
        let end = new.iter().find_map(|told| match told {
            Told::DayEnded { result, cause, .. } => Some((*result, cause.as_str())),
            _ => None,
        });
        if let Some((result, cause)) = end {
            let end = (result, cause, loss_reason);
            session::day_ended(&mut self.book, &mut self.observer, &walk, end);
        }
        self.take(trace);
    }
}

#[cfg(test)]
mod tests;
