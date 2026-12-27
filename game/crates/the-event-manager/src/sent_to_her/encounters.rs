//! Her encounters with the day's events and her bouts of running, counted for the page's counter. An encounter is told as
//! seen once most of the thing was in her picture, as influenced once it did something to her, and as passed when it is
//! over and was seen.
//!
//! Replaces `src/events/simulation/encounter_watch.gd`.

use base::{OrderedMap, Rect, tuning};
use facts::EventId;
use ports::{AroundHer, LiveEvents, Told};

/// How long a thing has to have been out of her picture, in seconds, before its coming back is another encounter: one that
/// goes behind a corner and out again is one.
const ENCOUNTER_GAP: f64 = 5.0;
/// How much of her meter one thing has to put on her within an encounter for it to have influenced her.
const ENCOUNTER_INFLUENCE_POINTS: f64 = tuning::METER_MAX * 0.1;
/// A run that starts again sooner than this after she stopped, in seconds, is the same bout.
const RUN_BOUT_GAP: f64 = 10.0;

/// What is known of one event since it was first looked at. It outlives its encounters, so that a second one counts what
/// lands on her from there on.
#[derive(Clone, Debug)]
struct Record {
    /// Kept, so that an encounter is named once its event is gone.
    name: String,
    is_open: bool,
    /// The clock when it was last in her picture or put something on her.
    last_present: f64,
    /// The look it was last looked at in: one not looked at in this one belongs to an event that is gone.
    last_look: u64,
    landed_at_open: f64,
    landed_last: f64,
    was_seen: bool,
    has_influenced: bool,
    /// It influenced her before she saw it: told when she sees it, or as unseen when the encounter is over.
    influence_waits: bool,
}

/// Counts them, for the day it was told last.
#[derive(Clone, Debug)]
pub(super) struct Encounters {
    day: u32,
    clock: f64,
    looks: u64,
    records: OrderedMap<EventId, Record>,
    /// Whose encounter is open. One that closes gives its place to the last, which is the order they are told in.
    open: Vec<EventId>,
    is_running: bool,
    ran_last: f64,
    /// What the end of a day still had to say. [`ports::SendsToHer::end_day`] is handed nowhere to tell it, so it waits for
    /// the next call that is.
    left_to_tell: Vec<Told>,
}

impl Default for Encounters {
    fn default() -> Self {
        Self {
            day: 0,
            clock: 0.0,
            looks: 0,
            records: OrderedMap::new(),
            open: Vec::new(),
            is_running: false,
            ran_last: f64::NEG_INFINITY,
            left_to_tell: Vec::new(),
        }
    }
}

impl Encounters {
    /// What follows is counted under `day`; what the day before left to say goes out under its own.
    pub(super) fn count_under(&mut self, day: u32, told: &mut Vec<Told>) {
        told.append(&mut self.left_to_tell);
        self.day = day;
    }

    /// One look at everything there is.
    pub(super) fn watch(&mut self, delta: f64, around: &mut AroundHer<'_>) {
        self.clock += delta;
        self.looks += 1;
        let picture = around.view.picture();
        for line in 0..around.events.ids().len() {
            let Some(id) = around.events.ids().get(line).copied() else {
                break;
            };
            if self.is_worth_a_look(id, picture, &*around.events) {
                self.look_at(id, around);
            }
        }
        self.close_what_is_over(around);
        let gone: Vec<EventId> = self
            .records
            .keys()
            .filter(|id| around.events.now(**id).is_none())
            .copied()
            .collect();
        for id in gone {
            self.records.erase(&id);
        }
        self.watch_the_running(around.her.run_excess > 0.0, around.on.told);
    }

    /// This one caught her where she stands now. No time passes for it.
    pub(super) fn caught_by(&mut self, id: EventId, around: &mut AroundHer<'_>) {
        self.looks += 1;
        self.look_at(id, around);
    }

    /// Every open encounter is over with the day, and none of them was passed.
    pub(super) fn end_day(&mut self) {
        for id in std::mem::take(&mut self.open) {
            let day = self.day;
            if let Some(record) = self.records.get_mut(&id) {
                close(record, day, false, &mut self.left_to_tell);
            }
        }
        self.records = OrderedMap::new();
        self.clock = 0.0;
        self.is_running = false;
        self.ran_last = f64::NEG_INFINITY;
    }

    /// Most of what is live is out of her picture with nothing open and nothing new on her, and is left at this question.
    fn is_worth_a_look(&self, id: EventId, picture: Rect, events: &dyn LiveEvents) -> bool {
        let record = self.records.get(&id);
        if record.is_some_and(|record| record.is_open) {
            return true;
        }
        let landed_before = record.map_or(0.0, |record| record.landed_last);
        events.landed(id).ever > landed_before
            || events
                .now(id)
                .is_some_and(|event| event.drawn.intersects(picture))
    }

    fn look_at(&mut self, id: EventId, around: &mut AroundHer<'_>) {
        let landed = around.events.landed(id).ever;
        let Some(event) = around.events.now(id) else {
            return;
        };
        let share = around.view.share_seen(event.drawn);
        let is_in_view = share > 0.0;
        let is_landing = landed > self.records.get(&id).map_or(0.0, |it| it.landed_last);
        if self.records.get(&id).is_none() {
            if !is_in_view && landed <= 0.0 {
                return;
            }
            self.records.insert(id, Record::of(&event.logged_name));
        }
        let Some(record) = self.records.get_mut(&id) else {
            return;
        };
        record.last_look = self.looks;
        if is_in_view || is_landing {
            if !record.is_open {
                record.open_again();
                self.open.push(id);
            }
            record.last_present = self.clock;
        }
        if !record.is_open {
            record.landed_last = landed;
            return;
        }
        let influenced = |record: &Record, seen| Told::EncounterInfluenced {
            day: self.day,
            name: record.name.clone(),
            seen,
        };
        if !record.was_seen && share >= tuning::ENCOUNTER_SEEN_SHARE {
            record.was_seen = true;
            around.on.told.push(Told::EncounterSeen {
                day: self.day,
                name: record.name.clone(),
            });
            if record.influence_waits {
                record.influence_waits = false;
                around.on.told.push(influenced(record, true));
            }
        }
        if !record.has_influenced && does_something_to_her(id, landed, record, around) {
            record.has_influenced = true;
            if record.was_seen {
                around.on.told.push(influenced(record, true));
            } else {
                record.influence_waits = true;
            }
        }
        record.landed_last = landed;
    }

    fn close_what_is_over(&mut self, around: &mut AroundHer<'_>) {
        let mut line = 0;
        while let Some(id) = self.open.get(line).copied() {
            let Some(record) = self.records.get_mut(&id) else {
                self.open.swap_remove(line);
                continue;
            };
            let is_gone = record.last_look != self.looks;
            if is_gone || self.clock - record.last_present >= ENCOUNTER_GAP {
                close(record, self.day, true, around.on.told);
                self.open.swap_remove(line);
            } else {
                line += 1;
            }
        }
    }

    fn watch_the_running(&mut self, is_running: bool, told: &mut Vec<Told>) {
        if is_running && !self.is_running && self.clock - self.ran_last >= RUN_BOUT_GAP {
            told.push(Told::RunBoutBegan { day: self.day });
        }
        self.is_running = is_running;
        if is_running {
            self.ran_last = self.clock;
        }
    }
}

impl Record {
    fn of(name: &str) -> Self {
        Self {
            name: name.to_owned(),
            is_open: false,
            last_present: f64::NEG_INFINITY,
            last_look: 0,
            landed_at_open: 0.0,
            landed_last: 0.0,
            was_seen: false,
            has_influenced: false,
            influence_waits: false,
        }
    }

    /// Nothing is seen of it yet, and what it puts on her counts from its last look.
    fn open_again(&mut self) {
        self.is_open = true;
        self.was_seen = false;
        self.has_influenced = false;
        self.influence_waits = false;
        self.landed_at_open = self.landed_last;
    }
}

/// `day_goes_on` is false where the day's end closes it: a thing she had not got past is not told as passed.
fn close(record: &mut Record, day: u32, day_goes_on: bool, told: &mut Vec<Told>) {
    record.is_open = false;
    if day_goes_on && record.was_seen {
        told.push(Told::EncounterPassed {
            day,
            name: record.name.clone(),
        });
    }
    if record.influence_waits {
        record.influence_waits = false;
        told.push(Told::EncounterInfluenced {
            day,
            name: record.name.clone(),
            seen: false,
        });
    }
}

/// The same for every row: it put a tenth of a meter on her, it is after her, it would end her day, or it is the
/// checkpoint that begins to hold her.
fn does_something_to_her(
    id: EventId,
    landed: f64,
    record: &Record,
    around: &AroundHer<'_>,
) -> bool {
    landed - record.landed_at_open >= ENCOUNTER_INFLUENCE_POINTS
        || around.events.now(id).is_some_and(|it| it.is.chasing)
        || around
            .events
            .ends_her_day_at(id, &*around.on.ground, around.on.ways, around.her)
        || around.events.would_hold_her(around.her.place) == Some(id)
}
