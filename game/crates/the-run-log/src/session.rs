//! What heads a walk, what is out in it once it is planned, and how it ended. Replaces
//! `src/telemetry/run_session.gd`.
//!
//! The root calls these as the run flow gets there, and hands the trace to the book between them: [`world_stands`] before
//! anything is placed, so that the lines of the placing stand under this day's header; [`day_planned`] once all is
//! placed; [`day_ended`] as the day ends.

use crate::{Book, Observer, Walk, map};
use base::{DayResult, OrderedMap, OrderedSet, words};
use ports::{DaysPlans, Page};

/// What a walk's header names.
#[derive(Clone, Copy, Debug)]
pub enum Heading<'a> {
    Day {
        day: i64,
        act: i64,
        run_seed: i64,
        city_seed: i64,
        length: f64,
    },
    /// A section of the escape, by its title.
    Section {
        day: i64,
        title: &'a str,
        run_seed: i64,
        length: f64,
    },
}

/// Heads the walk whose world stands.
pub fn world_stands(book: &mut Book, heading: Heading<'_>, is_invincible: bool) {
    match heading {
        Heading::Day {
            day,
            act,
            run_seed,
            city_seed,
            length,
        } => book.begin_day((day, act), (run_seed, city_seed), length, is_invincible),
        Heading::Section {
            day,
            title,
            run_seed,
            length,
        } => book.begin_section(day, title, run_seed, length, is_invincible),
    }
}

/// The shape of the walk once everything is placed: on a day that closes streets what is shut, where the calm is and
/// what is out; then, in a city, the picture of the grid as the day is laid; then the observer's `start` line.
pub fn day_planned(
    book: &mut Book,
    observer: &mut Observer,
    walk: &Walk<'_>,
    closes_the_streets: bool,
    restarted: bool,
    page: &mut dyn Page,
) {
    if !book.is_open() {
        return;
    }
    if let (Some(city), Some(streets)) = (walk.city, walk.streets)
        && closes_the_streets
    {
        book.note("plan", &format!("closed: {}", streets.closure_summary()));
        book.note("plan", &format!("calm: {}", city.calm_summary(walk.arcs)));
        let out = walk.plans.map_or_else(|| "none".to_owned(), event_summary);
        book.note("plan", &format!("events: {out}"));
    }
    if let Some(picture) = map::of(walk, &[], &OrderedSet::new()) {
        page.keep_the_map(&map_name(book, walk, ""), picture);
    }
    observer.start(book, walk, restarted);
}

/// The walk's end: the outcome, then in a city the picture of the grid with where she went, and the section closed.
pub fn day_ended(
    book: &mut Book,
    observer: &mut Observer,
    walk: &Walk<'_>,
    (result, cause, loss_reason): (DayResult, &str, &str),
    page: &mut dyn Page,
) {
    if !book.is_open() {
        return;
    }
    observer.day_finished(book, walk, (result, cause, loss_reason), page);
    if let Some(picture) = observer.dusk_map(walk) {
        page.keep_the_map(&map_name(book, walk, "-dusk"), picture);
    }
    book.end_day();
}

/// The name of a day's picture: its day, its attempt and at dusk a word more, so that no attempt's picture is written
/// over another's.
fn map_name(book: &Book, walk: &Walk<'_>, dusk: &str) -> String {
    format!("day{:02}-attempt{}{dusk}", walk.day.day, book.attempt())
}

/// A picture a person asked for, at what `context` says.
pub fn picture_asked(book: &mut Book, context: &str, page: &mut dyn Page) {
    if book.is_open() {
        book.note("shot", &format!("asked for a picture at {context}"));
        page.keep_the_picture(&format!("asked-attempt{}", book.attempt()));
    }
}

/// What the day placed, each row by name with its count where it is more than one. Replaces
/// `EventManager.event_summary()`.
fn event_summary(plans: &dyn DaysPlans) -> String {
    let mut counts: OrderedMap<String, u32> = OrderedMap::new();
    for &id in plans.ids() {
        *counts.get_or_insert_with(plans.plan(id).row_id(), || 0) += 1;
    }
    let mut parts: Vec<String> = counts
        .iter()
        .map(|(row, &count)| {
            if count > 1 {
                format!("{row} x{count}")
            } else {
                row.clone()
            }
        })
        .collect();
    parts.sort();
    if parts.is_empty() {
        "none".to_owned()
    } else {
        parts.join(", ")
    }
}

/// A number with no decimals, as `%.0f` writes it.
pub(crate) fn whole(value: f64) -> String {
    words::fixed(value, 0)
}

/// A number with one decimal, as `%.1f` writes it.
pub(crate) fn tenth(value: f64) -> String {
    words::fixed(value, 1)
}

#[cfg(test)]
mod tests;
