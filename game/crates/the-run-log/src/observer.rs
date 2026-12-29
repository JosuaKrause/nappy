//! What is seen of the walk by itself, one step after another. Replaces `src/telemetry/telemetry_observer.gd`, but
//! for the kinds of line the new game's log does not hold (`base::run_trace::is_left_out_of_the_log`): no watch of
//! a frame's cost, of her doubling back or of her stepping off and onto the day's corridor.

use crate::Book;
use crate::session::{tenth, whole};
use base::{BabyState, Cell, DayResult, Vec2, run_trace};
use facts::{CityNow, CityState, DayStreets, RouteTree, WorldMap};
use ports::{
    BabyNow, DayNow, DaysPlans, EventNow, EventPhase, EventsAtHand, ExcitementSources, HerNow, Told,
};

mod chase;
mod near;
mod path;
mod spans;

/// What the log asks of the day's routes.
pub trait Strands {
    /// Whether the tile is one of the corridor's own.
    fn is_on_the_corridor(&self, tile: Cell) -> bool;
    /// The branches of the routes that run over the tile, by number.
    fn branches_on(&self, tile: Cell) -> Vec<i64>;
}

impl Strands for RouteTree {
    fn is_on_the_corridor(&self, tile: Cell) -> bool {
        self.corridor().depth(tile) == 0
    }
    fn branches_on(&self, tile: Cell) -> Vec<i64> {
        RouteTree::branches_on(self, tile)
    }
}

/// A screen-edge badge that is up, as the edge tells it: the name of what it points at, how far that is and how fast it
/// closes, in px and px a second.
#[derive(Clone, Debug, PartialEq)]
pub struct BadgeSeen {
    pub logged_name: String,
    pub distance: f64,
    pub approach: f64,
}

/// All that a walk is watched with, lent for one call. Nothing of it can be changed through this.
#[derive(Clone, Copy)]
pub struct Walk<'a> {
    pub day: DayNow,
    pub her: &'a HerNow,
    pub baby: &'a BabyNow,
    /// The map of the ground she walks: the city's, or the building's.
    pub world: &'a dyn WorldMap,
    /// The city, `None` in the escape's building, which switches off all that asks about streets.
    pub city: Option<CityNow<'a>>,
    pub streets: Option<&'a DayStreets>,
    /// The day's routes ([`DayStreets::routes`]), `None` on a day that has none.
    pub routes: Option<&'a dyn Strands>,
    /// The live events and what they charge her.
    pub events: Option<(&'a dyn EventsAtHand, &'a dyn ExcitementSources)>,
    pub crowd: Option<&'a dyn ExcitementSources>,
    pub plans: Option<&'a dyn DaysPlans>,
    /// The run's block arcs, for what a calm block is now.
    pub arcs: &'a CityState,
    /// Where the resistance's chalk mark is.
    pub contact: Option<Vec2>,
    pub badges: &'a [BadgeSeen],
    /// "the building" or "the city" in a section of the escape, "" on a day.
    pub section: &'a str,
}

impl<'a> Walk<'a> {
    fn tile(&self, at: Vec2) -> String {
        run_trace::tile(self.world.world_to_tile(at))
    }

    /// The live events that are not gone, in the order they came.
    fn live(&self) -> impl Iterator<Item = &'a EventNow> {
        let events = self.events.map(|(events, _)| events);
        events.into_iter().flat_map(|events| {
            let all = events.ids().iter().filter_map(|&id| events.now(id));
            all.filter(|event| event.phase != EventPhase::Gone)
        })
    }

    fn field_reaches(&self, event: &EventNow, at: Vec2) -> bool {
        self.events
            .is_some_and(|(events, _)| events.field_reaches(event.id, at))
    }

    /// How far off `at` she is.
    fn distance(&self, at: Vec2) -> f64 {
        at.distance_to(self.her.place)
    }

    /// Where the excitement comes from, and both meters.
    fn meters(&self) -> String {
        self.meters_with(None)
    }

    /// [`Walk::meters`] with what the crowd gave her at the moment the line is about, where that was told; what it gives
    /// her now otherwise.
    fn meters_with(&self, from_the_crowd: Option<f64>) -> String {
        let total = |sources: &dyn ExcitementSources| {
            let each = sources.sources_at(self.world, self.her.place);
            each.iter().fold(0.0, |sum, (_, rate)| sum + rate)
        };
        let from_events = self.events.map_or(0.0, |(_, sources)| total(sources));
        let from_crowd = from_the_crowd.unwrap_or_else(|| self.crowd.map_or(0.0, total));
        format!(
            "exc {}, in {}/s (crowd {}, events {}), sleep {}",
            whole(self.baby.excitement),
            tenth(self.baby.incoming),
            tenth(from_crowd),
            tenth(from_events),
            whole(self.baby.sleepiness)
        )
    }

    /// The closest live event and how far off it is.
    fn nearest(&self) -> String {
        let mut closest: Option<(&EventNow, f64)> = None;
        for event in self.live() {
            let distance = self.distance(event.place);
            if closest.is_none_or(|(_, best)| distance < best) {
                closest = Some((event, distance));
            }
        }
        let Some((event, distance)) = closest else {
            return "nothing live".to_owned();
        };
        let out = if self.field_reaches(event, self.her.place) {
            ""
        } else {
            " (out of range)"
        };
        format!("{} {}px{out}", event.logged_name, whole(distance))
    }
}

/// Every watch, each with its own state; all of it is of one walk.
#[derive(Clone, Debug, Default)]
pub struct Observer {
    corridor: path::Corridor,
    ground: path::Ground,
    cues: spans::Cues,
    spans: spans::Spans,
    near: near::Near,
    chase: chase::Chases,
    sights: near::Sights,
    /// What the crowd gave her as a car struck her.
    struck: Option<f64>,
}

impl Observer {
    pub fn new() -> Self {
        Self::default()
    }

    /// The walk is placed and its clock is about to run, the first time or again after a loss: forgets the walk before
    /// and writes the `start` line. **A stand that is under way is not forgotten**, as the old game does not: one that
    /// reaches over the day's end is reckoned from the last day's second.
    pub fn start(&mut self, book: &mut Book, walk: &Walk<'_>, restarted: bool) {
        *self = Self {
            spans: self.spans.of_a_new_walk(),
            ..Self::default()
        };
        self.ground.start(walk);
        book.set_clock(0.0);
        let at = walk.tile(walk.her.place);
        let facing = run_trace::compass(walk.her.facing);
        let text = if walk.section.is_empty() {
            format!("doorstep {at}, facing {facing}")
        } else {
            let how = if restarted { "restarted" } else { "entered" };
            format!("{how} {} at {at}, facing {facing}", walk.section)
        };
        book.note("start", &text);
    }

    /// A step begins. A strike is of the step it is told in: one that ended no day says nothing later.
    pub fn a_step_begins(&mut self) {
        self.struck = None;
    }

    /// One step of `delta` seconds, after every part has had it. `told` is what the step told. What was told stands
    /// under the clock of the step before, as in the old game, where a signal came before the observer's own turn.
    ///
    /// What was told may be handed over a piece at a time ahead of this ([`Observer::hear_what_is_told`]), so that the line
    /// of a thing stands before those that others left on the trace after it. `told` is then what is left of it.
    pub fn step(&mut self, book: &mut Book, walk: &Walk<'_>, told: &[Told], delta: f64) {
        self.hear_what_is_told(book, walk, told);
        if !book.is_open() || !walk.day.is_running {
            return;
        }
        book.set_clock(walk.day.seconds_total - walk.day.seconds_left);
        self.corridor.watch(book, walk);
        self.ground.watch(book, walk, delta);
        self.cues.watch(book, walk, delta);
        self.spans.watch(book, walk);
        self.near.watch(book, walk);
        self.chase.watch(book, walk, delta);
        self.sights.watch(book, walk);
    }

    /// What a part of the step has just told.
    ///
    /// **In the step that ends the day, what was told before [`Told::DayEnded`] is heard as in a running day**: the old
    /// game asked whether the day runs as each signal was sent, so a bump or a horn ahead of the strike has its line.
    pub fn hear_what_is_told(&mut self, book: &mut Book, walk: &Walk<'_>, told: &[Told]) {
        if !book.is_open() {
            return;
        }
        let ends = |told: &Told| matches!(told, Told::DayEnded { .. });
        // A day can only end if it ran as the step began.
        let mut is_running = walk.day.is_running || told.iter().any(ends);
        for told in told {
            is_running &= !ends(told);
            self.hear(book, walk, told, is_running);
        }
    }

    /// The end of the day, with what was around at that moment.
    pub(crate) fn day_finished(
        &mut self,
        book: &mut Book,
        walk: &Walk<'_>,
        (result, cause, loss_reason): (DayResult, &str, &str),
    ) {
        self.ground.flush_road(book, walk);
        self.corridor.flush(book);
        let name = match result {
            DayResult::Won => {
                book.note("home", &won_line(walk));
                return;
            }
            DayResult::LostCrying => "lost_crying",
            DayResult::LostTimeout => "lost_timeout",
            DayResult::LostHardFail => "lost_hard_fail",
        };
        let inside = if walk.section.is_empty() {
            String::new()
        } else {
            format!(" in {}", walk.section)
        };
        let to = if cause.is_empty() {
            String::new()
        } else {
            format!(" to {cause}")
        };
        let after = tenth(walk.day.seconds_total - walk.day.seconds_left);
        book.note(
            "lost",
            &format!(
                "{name}{inside} after {after}s{to} — {loss_reason} | {} | near: {}",
                walk.meters_with(self.struck),
                walk.nearest()
            ),
        );
    }

    /// What is written as a signal is heard.
    fn hear(&mut self, book: &mut Book, walk: &Walk<'_>, told: &Told, is_running: bool) {
        match told {
            // A section of the escape begins with her asleep, before its clock runs.
            Told::ReturnBegan if walk.section.is_empty() || is_running => {
                let after = tenth(book.clock());
                book.note(
                    "asleep",
                    &format!("asleep after {after}s, {}", walk.meters()),
                );
            }
            Told::BabyStateChanged(BabyState::Awake) if is_running => {
                let place = if walk.section.is_empty() {
                    "on the way home".to_owned()
                } else {
                    format!("in {}", walk.section)
                };
                let sleep = whole(walk.baby.sleepiness);
                let near = walk.nearest();
                book.note(
                    "woke",
                    &format!("woken {place}, sleep back to {sleep} | near: {near}"),
                );
            }
            Told::CityWentQuiet => {
                book.note("quiet", "the blackout came; every city-wide source is off");
            }
            Told::CrowdBumped(at, given) if is_running => {
                self.spans.bumped(book, walk, (*at, *given))
            }
            Told::CarNearMiss(at, given) if is_running => {
                let text = format!(
                    "a car sounded its horn at her in the road at {} | {}",
                    walk.tile(*at),
                    walk.meters_with(Some(*given))
                );
                book.note("crowd", &text);
            }
            // The strike ends the day: the `lost` line says what the crowd gave her as the car struck.
            Told::CarStruck(given) => self.struck = Some(*given),
            Told::PelicanSighted(id, _) => pelican(book, walk, *id, "on screen"),
            Told::PelicanStruckHer(id, _) => pelican(book, walk, *id, "struck her"),
            // Every other value is no line of the observer's.
            _ => {}
        }
    }
}

fn pelican(book: &mut Book, walk: &Walk<'_>, id: facts::EventId, what: &str) {
    let Some(event) = walk.events.and_then(|(events, _)| events.now(id)) else {
        return;
    };
    let text = format!(
        "{} {what} at {}, {}px, {}",
        event.logged_name,
        walk.tile(event.place),
        whole(walk.distance(event.place)),
        walk.meters()
    );
    book.note("near", &text);
}

/// A won day's `home` line: the margin, and in the escape the way out.
fn won_line(walk: &Walk<'_>) -> String {
    let left = tenth(walk.day.seconds_left);
    if walk.section.is_empty() {
        return format!("WON, {left}s to spare");
    }
    let way = walk.day.exit_taken.map_or_else(
        || format!("out of {}", walk.section),
        |exit| format!("escaped by the {}", exit.name()),
    );
    format!("{way}, {left}s to spare | {}", walk.meters())
}

#[cfg(test)]
mod tests;
