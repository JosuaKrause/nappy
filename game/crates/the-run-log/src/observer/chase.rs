//! Pursuits: the warning of one that warns by how near she is, and the chase itself, each a line as it begins and one
//! as it ends.

use super::Walk;
use crate::Book;
use crate::session::{tenth, whole};
use base::{OrderedMap, floats};
use facts::EventId;
use ports::{EventNow, EventPhase, Page};

#[derive(Clone, Debug)]
struct Chase {
    since: f64,
    closest: f64,
    ran: f64,
    row: &'static str,
    gave_up: bool,
    stopped_her: bool,
    is_over: bool,
}

#[derive(Clone, Debug)]
struct Warning {
    since: f64,
    closest: f64,
    row: &'static str,
}

#[derive(Clone, Debug, Default)]
pub(super) struct Chases {
    chases: OrderedMap<EventId, Chase>,
    warnings: OrderedMap<EventId, Warning>,
}

/// Whether it is warning her by how near she is, rather than chasing or waiting.
fn is_warning(event: &EventNow) -> bool {
    let is = &event.is;
    is.pursuing && !is.waiting && is.warning_by_radius && is.telegraphing
}

impl Chases {
    pub(super) fn watch(
        &mut self,
        book: &mut Book,
        walk: &Walk<'_>,
        delta: f64,
        page: &mut dyn Page,
    ) {
        self.warnings(book, walk);
        let mut seen = Vec::new();
        for event in walk.live() {
            let is = &event.is;
            if !is.pursuing || is.after_a_passer_by || is.waiting || is_warning(event) {
                continue;
            }
            let id = event.id;
            let row = event.row.id();
            seen.push(id);
            if !self.chases.has(&id) {
                let chase = Chase {
                    since: book.clock(),
                    closest: f64::INFINITY,
                    ran: 0.0,
                    row,
                    gave_up: false,
                    stopped_her: false,
                    is_over: false,
                };
                self.chases.insert(id, chase);
                let text = format!(
                    "{row} came for her at {} | {}",
                    walk.tile(event.place),
                    walk.meters()
                );
                book.note("chase", &text);
                page.keep_the_picture(&format!("chase-{row}-attempt{}", book.attempt()));
            }
            let Some(chase) = self.chases.get_mut(&id) else {
                continue;
            };
            if chase.is_over {
                continue;
            }
            chase.closest = floats::minf(chase.closest, walk.distance(event.place));
            chase.gave_up |= is.given_up;
            chase.stopped_her |= is.stopping_her;
            if walk.her.run_excess > 0.0 {
                chase.ran += delta;
            }
            if event.phase == EventPhase::Leaving {
                chase.is_over = true;
                write_the_chase(book, walk, chase);
            }
        }
        let ended: Vec<EventId> = self
            .chases
            .keys()
            .filter(|id| !seen.contains(id))
            .copied()
            .collect();
        for id in ended {
            if let Some(chase) = self.chases.erase(&id)
                && !chase.is_over
            {
                write_the_chase(book, walk, &chase);
            }
        }
    }

    fn warnings(&mut self, book: &mut Book, walk: &Walk<'_>) {
        let (mut seen, mut charged, mut waits) = (Vec::new(), Vec::new(), Vec::new());
        for event in walk.live() {
            let id = event.id;
            if !is_warning(event) {
                if self.warnings.has(&id) && event.is.waiting {
                    waits.push(id);
                } else if self.warnings.has(&id) && event.is.pursuing {
                    charged.push(id);
                }
                continue;
            }
            seen.push(id);
            if !self.warnings.has(&id) {
                let row = event.row.id();
                let warning = Warning {
                    since: book.clock(),
                    closest: f64::INFINITY,
                    row,
                };
                self.warnings.insert(id, warning);
                let text = format!(
                    "{row} warned her at {} | {}",
                    walk.tile(event.place),
                    walk.meters()
                );
                book.note("chase", &text);
            }
            if let Some(warning) = self.warnings.get_mut(&id) {
                warning.closest = floats::minf(warning.closest, walk.distance(event.place));
            }
        }
        let ended: Vec<EventId> = self
            .warnings
            .keys()
            .filter(|id| !seen.contains(id))
            .copied()
            .collect();
        for id in ended {
            let Some(warning) = self.warnings.erase(&id) else {
                continue;
            };
            let how = if charged.contains(&id) {
                "ended in its charge"
            } else if waits.contains(&id) {
                "ended, she was out of its radius"
            } else {
                "ended without a charge"
            };
            let text = format!(
                "{}'s warning {how} after {}s — closest {}px | {}",
                warning.row,
                tenth(book.clock() - warning.since),
                whole(warning.closest),
                walk.meters()
            );
            book.note("chase", &text);
        }
    }
}

fn write_the_chase(book: &mut Book, walk: &Walk<'_>, chase: &Chase) {
    let how = if chase.gave_up {
        "gave up"
    } else if chase.stopped_her {
        "reached her and stopped her"
    } else {
        "stopped chasing"
    };
    let text = format!(
        "{} {how} after {}s — closest {}px, she ran {}s of it | {}",
        chase.row,
        tenth(book.clock() - chase.since),
        whole(chase.closest),
        tenth(chase.ran),
        walk.meters()
    );
    book.note("chase", &text);
}
