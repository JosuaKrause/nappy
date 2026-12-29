//! The badges at the edge of the view: what is coming, drawn while it is still off the screen. Replaces
//! `src/ui/badge_model.gd` and `src/ui/danger_edge.gd`.
//!
//! **A warning is put up before its thing exists** and points at where it will come from. The thing it creates
//! keeps the badge until any of it is in sight, and then has none again. A badge carries what is coming, as a white
//! pictogram where one is drawn and by the thing's own picture elsewhere, and says nothing of a reach or a distance.
//! **A small yellow sign flashes over it**, which says that something is coming, while the badge itself stays steady.

use crate::hud;
use crate::text::{Paper, disc, lay, round};
use crate::way::{Camera, chevron, to_the_edge};
use base::floats::{fposmod, maxf};
use base::{Rect, Vec2, palette, screen, sort, tuning};
use facts::EventId;
use paint::{DrawList, Pictures, Shape, Turn};
use ports::{Badge, EventNow, EventPhase, InView, LiveEvents, ScreenFit};
use rows::barrier_kit::Force;
use rows::event_def::Look;
use rows::{EventDef, event_pictures};
use std::rc::Rc;

/// How far in from the left, the top, the right and the bottom the badges ride: the clock is at the top and the
/// meters at the bottom left.
const MARGIN: [f64; 4] = [104.0, 116.0, 104.0, 148.0];
const CHEVRON: f64 = 19.0;
const ICON: f64 = 34.0;

/// The yellow sign with its exclamation mark, laid at this share of its drawing's px, its middle so far from the badge's:
/// a gap is left between the two.
const SIGN: &str = "ui/edge_sign_solid";
const SIGN_SIZE: f64 = 0.32;
const SIGN_FROM_THE_BADGE: f64 = 48.0;
/// The seconds it shows and the seconds it does not, over and over: 1.25 flashes a second, well under the three above
/// which flashing may harm somebody.
const SIGN_SHOWS: f64 = 0.5;
const SIGN_IS_GONE: f64 = 0.3;

const FIRE_TRUCK: &str = "ui/edge_fire_truck";
const ROBBER: &str = "ui/edge_robber";

/// The white pictogram of what comes, drawn facing left; `None` for a thing that has none yet.
fn pictogram_of(look: Look) -> Option<&'static str> {
    match look {
        Look::FireEngine => Some(FIRE_TRUCK),
        Look::Robber | Look::RobberGivingChase => Some(ROBBER),
        _ => None,
    }
}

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
    /// The seconds of play for which there has been a badge without a break. All the signs flash together, and the first
    /// one shows as its badge goes up.
    up_for: Option<f64>,
}

impl DangerEdge {
    /// The names of its own pictures that no sheet has.
    pub fn missing(pictures: &dyn Pictures) -> impl Iterator<Item = &'static str> {
        let its_own = [SIGN, FIRE_TRUCK, ROBBER].into_iter();
        its_own.filter(move |name| pictures.find(name).is_none())
    }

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

    /// The sign flashes on by `played`, the seconds of play since the last picture: none while the game is stopped.
    pub fn flash(&mut self, played: f64) {
        let is_up = !self.model.coming().is_empty();
        self.up_for = is_up.then(|| self.up_for.map_or(0.0, |so_far| so_far + played));
    }

    fn shows_the_sign(&self) -> bool {
        fposmod(self.up_for.unwrap_or(0.0), SIGN_SHOWS + SIGN_IS_GONE) < SIGN_SHOWS
    }

    /// What the run log reads.
    pub fn coming(&self) -> &[Coming] {
        self.model.coming()
    }

    /// The farthest arrival first, so the soonest lies on top.
    /// How the screen is held moves no badge ([`Camera::on_the_screen`]), so `_fit` is not read.
    pub fn draw(&self, camera: Camera, _fit: ScreenFit, paper: &Paper, list: &mut DrawList) {
        for badge in self.model.coming().iter().rev() {
            draw_one(badge, self.shows_the_sign(), camera, paper, list);
        }
    }
}

fn draw_one(
    badge: &Coming,
    shows_the_sign: bool,
    camera: Camera,
    paper: &Paper,
    list: &mut DrawList,
) {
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
    draw_what_comes(badge.row.picture(), at, way, paper, list);
    if shows_the_sign && let Some(sign) = paper.pictures.find(SIGN) {
        let size = paper.pictures.region(sign).size * SIGN_SIZE;
        // Over the badge, and under it where the clock, the meters or the pause button are in the way: there the thing
        // comes from above, and the pointer is on that side too.
        let is_clear = at.y() - SIGN_FROM_THE_BADGE - size.y() * 0.5 >= hud::TOP_ENDS;
        let side = if is_clear { -1.0 } else { 1.0 };
        let middle = at + Vec2::new(0.0, side * SIGN_FROM_THE_BADGE);
        let on = Rect::at(middle - size * 0.5, size);
        lay(list, base::Color::WHITE, Shape::picture(sign, on));
    }
}

/// What comes, in the badge's disc with its middle at `at`: its pictogram at its own size, turned the way it comes, or the
/// thing's picture fitted with its shape kept.
fn draw_what_comes(look: Look, at: Vec2, way: Vec2, paper: &Paper, list: &mut DrawList) {
    if let Some(pictogram) = pictogram_of(look).and_then(|name| paper.pictures.find(name)) {
        let size = paper.pictures.region(pictogram).size;
        let turn = Turn {
            angle: 0.0,
            is_mirrored: way.x() < 0.0,
        };
        let on = Rect::at(at - size * 0.5, size);
        let what = Shape::Picture {
            picture: pictogram,
            on,
            turn,
        };
        lay(list, base::Color::WHITE, what);
        return;
    }
    let pictures = event_pictures::silhouette_of(look, Force::Police);
    let found: Vec<_> = pictures
        .iter()
        .filter_map(|name| paper.pictures.find(name))
        .collect();
    if let Some(first) = found.first() {
        // Wheels share the body's canvas and go over it.
        let region = paper.pictures.region(*first);
        let fit = ICON / maxf(region.size.x(), region.size.y());
        let size = region.size * fit;
        let on = Rect::at(at - size * 0.5, size);
        for picture in &found {
            lay(list, base::Color::WHITE, Shape::picture(*picture, on));
        }
    }
}

#[cfg(test)]
mod tests;
