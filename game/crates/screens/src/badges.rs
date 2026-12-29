//! The badges at the edge of the view: what is coming, drawn while it is still off the screen. Replaces
//! `src/ui/badge_model.gd` and `src/ui/danger_edge.gd`.
//!
//! **A warning is put up before its thing exists** and points at where it will come from. The thing it creates
//! keeps the badge until any of it is in sight, and then has none again. A badge carries the thing's own picture,
//! says nothing of a reach, and writes the distance as a number.

use crate::text::{Paper, Style, ascent, disc, lay, line, round};
use crate::way::{Camera, chevron, metres, to_the_edge};
use base::floats::maxf;
use base::{Rect, Vec2, palette, screen, sort, tuning};
use facts::EventId;
use paint::{DrawList, Shape};
use ports::{Badge, EventNow, EventPhase, InView, LiveEvents, ScreenFit};
use rows::barrier_kit::Force;
use rows::{EventDef, event_pictures};
use std::rc::Rc;

/// How far in from the left, the top, the right and the bottom the badges ride: the clock is at the top and the
/// meters at the bottom left.
const MARGIN: [f64; 4] = [104.0, 116.0, 104.0, 148.0];
const CHEVRON: f64 = 19.0;
const ICON: f64 = 34.0;
const WORD_SIZE: f64 = 14.0;

/// One thing the edge may have to say something about.
#[derive(Clone, Debug)]
pub struct Subject {
    /// A live thing's number; `None` for a warning with nothing in the world yet.
    pub live: Option<EventId>,
    pub row: Rc<EventDef>,
    pub logged_name: String,
    /// Where the thing is, or where it will come from.
    pub place: Vec2,
    /// Any of a live thing is in sight.
    pub is_shown: bool,
    /// The seconds a warning has left.
    pub seconds_left: f64,
}

/// One badge as it is drawn and logged.
#[derive(Clone, Debug)]
pub struct Coming {
    pub row: Rc<EventDef>,
    pub logged_name: String,
    pub points_at: Vec2,
    /// From her, and how fast it closes.
    pub distance: f64,
    pub approach: f64,
    pub arrives_in: f64,
}

/// Which dangers get a badge, when it goes up and when it comes down.
#[derive(Clone, Debug, Default)]
pub struct BadgeModel {
    coming: Vec<Coming>,
    /// The warned things she has seen: their badge has done its job.
    seen: Vec<EventId>,
}

impl BadgeModel {
    /// One picture, her standing at `here`. The live subjects are those created under a warning.
    pub fn step(&mut self, here: Vec2, subjects: &[Subject]) {
        self.coming.clear();
        let mut handed = Vec::new();
        for subject in subjects {
            if !subject.row.announces_its_coming(tuning::WALK_SPEED) {
                continue;
            }
            let distance = subject.place.distance_to(here);
            let approach = subject.row.approach_speed();
            let arrives_in = match subject.live {
                None => maxf(subject.seconds_left, 0.0),
                Some(id) => {
                    handed.push(id);
                    if subject.is_shown && !self.seen.contains(&id) {
                        self.seen.push(id);
                    }
                    if self.seen.contains(&id) {
                        continue;
                    }
                    let gap = maxf(0.0, distance - subject.row.heard_within());
                    gap / maxf(approach, 1.0)
                }
            };
            self.coming.push(Coming {
                row: Rc::clone(&subject.row),
                logged_name: subject.logged_name.clone(),
                points_at: subject.place,
                distance,
                approach,
                arrives_in,
            });
        }
        self.seen.retain(|id| handed.contains(id));
        sort::sort_custom(&mut self.coming, |a, b| a.arrives_in < b.arrives_in);
    }

    /// What is on the edge, soonest arrival first.
    pub fn coming(&self) -> &[Coming] {
        &self.coming
    }

    pub fn clear(&mut self) {
        self.coming.clear();
    }
}

/// The edge itself: it asks the events and the view, and draws.
#[derive(Clone, Debug, Default)]
pub struct DangerEdge {
    model: BadgeModel,
}

impl DangerEdge {
    /// One picture: `warned` are the badges of the warnings that are up.
    pub fn measure(
        &mut self,
        delta: f64,
        here: Vec2,
        events: &dyn LiveEvents,
        warned: &[Badge],
        view: &dyn InView,
    ) {
        self.model.clear();
        if delta <= 0.0 {
            return;
        }
        let mut subjects = Vec::new();
        for id in events.ids() {
            // What is over stays in the list to the next step, and nothing of it is still to come.
            let is_coming =
                |event: &&EventNow| event.is.warned_of && event.phase != EventPhase::Gone;
            let Some(event) = events.now(*id).filter(is_coming) else {
                continue;
            };
            let is_shown =
                view.sees(event.place) || (event.drawn.has_area() && view.sees_any(event.drawn));
            subjects.push(Subject {
                live: Some(*id),
                row: Rc::clone(&event.row),
                logged_name: event.logged_name.clone(),
                place: event.place,
                is_shown,
                seconds_left: 0.0,
            });
        }
        for badge in warned {
            if badge.points_at.is_finite() {
                subjects.push(Subject {
                    live: None,
                    row: Rc::clone(&badge.row),
                    logged_name: badge.logged_name.clone(),
                    place: badge.points_at,
                    is_shown: false,
                    seconds_left: badge.seconds_left,
                });
            }
        }
        self.model.step(here, &subjects);
    }

    /// What the run log reads.
    pub fn coming(&self) -> &[Coming] {
        self.model.coming()
    }

    /// The farthest arrival first, so the soonest lies on top.
    /// How the screen is held moves no badge ([`Camera::on_the_screen`]), so `_fit` is not read.
    pub fn draw(&self, camera: Camera, _fit: ScreenFit, paper: &Paper, list: &mut DrawList) {
        for badge in self.model.coming().iter().rev() {
            draw_one(badge, camera, paper, list);
        }
    }
}

fn draw_one(badge: &Coming, camera: Camera, paper: &Paper, list: &mut DrawList) {
    let middle = screen::DESIGN_SIZE * 0.5;
    let off = camera.on_the_screen(badge.points_at) - middle;
    if off.length() < 1.0 {
        return;
    }
    let [left, top, right, bottom] = MARGIN;
    let bounds = Rect::at(
        Vec2::new(left, top),
        screen::DESIGN_SIZE - Vec2::new(left + right, top + bottom),
    );
    let way = off.normalized();
    let at = middle + way * to_the_edge(bounds, middle, way);
    // The caret's two colors, meaning the same two things.
    let color = if badge.row.ends_the_day() {
        palette::MARK_LETHAL
    } else {
        palette::MARK_COSTLY
    };
    lay(list, palette::OUTLINE.faded_to(0.72), disc(at, ICON * 0.72));
    let mut ring = round(at, ICON * 0.72, 27);
    ring.push(ring[0]);
    lay(list, color, Shape::Line(ring, 2.0));
    chevron(list, at + way * (ICON * 0.95), way, CHEVRON, color);
    let pictures = event_pictures::silhouette_of(badge.row.picture(), Force::Police);
    let found: Vec<_> = pictures
        .iter()
        .filter_map(|name| paper.pictures.find(name))
        .collect();
    if let Some(first) = found.first() {
        // Fitted with its shape kept; wheels share the body's canvas and go over it.
        let region = paper.pictures.region(*first);
        let fit = ICON / maxf(region.size.x(), region.size.y());
        let size = region.size * fit;
        let on = Rect::at(at - size * 0.5, size);
        for picture in &found {
            lay(list, base::Color::WHITE, Shape::picture(*picture, on));
        }
    }
    let label = metres(badge.distance);
    let left = at.x() - paper.width(&label, WORD_SIZE) * 0.5;
    let top = at.y() + ICON * 0.72 + 16.0 - ascent(WORD_SIZE);
    line(
        list,
        &label,
        left + 1.0,
        top + 1.0,
        Style::plain(WORD_SIZE, palette::OUTLINE),
    );
    line(list, &label, left, top, Style::plain(WORD_SIZE, color));
}

#[cfg(test)]
mod tests;
