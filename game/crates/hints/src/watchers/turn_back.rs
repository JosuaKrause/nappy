//! Turn back: she has pressed into a barrier that closes its street.
//!
//! Replaces `src/player/hints/turn_back_watcher.gd`.

use crate::{
    Around, HintKind,
    frame::HintFrame,
    pictures::Subject,
    shut_streets::shuts_its_street,
    watcher::{Ask, Watcher},
    way::Way,
    way_back::WayBack,
};
use base::{Cell, Rect, Vec2, floats::signf, her_numbers, tuning};
use facts::{CityNow, WorldMap};
use rows::picture_names;

/// How long a barrier must be pressed against, without a break, before the bubble asks.
const PRESS_SECONDS: f64 = picture_names::PRESS_TO_TEAR;
/// How far in front of her the barrier is looked for.
const DEPTH: f64 = picture_names::PRESS_REACH;
/// How far past where she stands her circles are tried against a body.
const SLACK: f64 =
    picture_names::PRESS_REACH - (tuning::PLAYER_BODY_RADIUS + her_numbers::PRAM_BODY_RADIUS);
/// How far along its street she must stand from the barrier's middle for the press to be head-on: less than any
/// head-on stop, more than a graze of the end of a long body.
const HEAD_ON_PIXELS: f64 = 28.0;
/// How far she must have moved from where the press began, once no longer pressed, for the bubble to be over.
const WALKED_AWAY_PIXELS: f64 = 8.0;

/// **It waits for her to be pressed against the barrier**, a closed tile or a solid body that shuts its street, for
/// a moment without a break, and asks once; armed again once nothing presses her. **The bubble goes up at every
/// press, with a U-turn arrow pointing back only where one is true**: a press head-on, with a street to go back to.
/// Obsolete once she walks away.
#[derive(Debug)]
pub(crate) struct TurnBack {
    way: WayBack,
    armed: bool,
    pressed: f64,
    /// What she is against: a body's or the park's fence; `None` at a closed street, whose barriers are the fixed
    /// picture.
    subject: Option<Subject>,
    /// The barrier she was last pressed against: its tile and where it stands.
    barrier: Option<(Cell, Vec2)>,
    her: Vec2,
    /// The way back as of the press asked last, and as of the press the cloud standing now carries.
    way_at_press: Cell,
    way_standing: Cell,
    /// Where she stood the step a press last asked, `None` before one has.
    press_at: Option<Vec2>,
    held: bool,
}

impl Default for TurnBack {
    fn default() -> Self {
        Self {
            way: WayBack::default(),
            armed: true,
            pressed: 0.0,
            subject: None,
            barrier: None,
            her: Vec2::ZERO,
            way_at_press: Cell::ZERO,
            way_standing: Cell::ZERO,
            press_at: None,
            held: false,
        }
    }
}

/// The rectangle in front of her body along `step`: `DEPTH` deep, her radius to each side.
fn rect_ahead(at: Vec2, step: Cell) -> Rect {
    let half = tuning::PLAYER_BODY_RADIUS;
    if step.x != 0 {
        let x = if step.x > 0 { at.x() } else { at.x() - DEPTH };
        return Rect::new(x, at.y() - half, DEPTH, half * 2.0);
    }
    let y = if step.y > 0 { at.y() } else { at.y() - DEPTH };
    Rect::new(at.x() - half, y, half * 2.0, DEPTH)
}

/// The first closed tile under `rect`.
fn closed_tile_under(city: CityNow<'_>, rect: Rect) -> Option<Cell> {
    let first = city.world_to_tile(rect.position);
    let last = city.world_to_tile(rect.end() - Vec2::ONE * 0.01);
    for x in first.x..=last.x {
        for y in first.y..=last.y {
            if city.today.is_closed(Cell::new(x, y)) {
                return Some(Cell::new(x, y));
            }
        }
    }
    None
}

/// The tile step along the larger axis of `heading`, zero for no heading.
fn step_along(heading: Vec2) -> Cell {
    if heading.length() < 0.5 {
        return Cell::ZERO;
    }
    if heading.x().abs() >= heading.y().abs() {
        Cell::new(signf(heading.x()) as i32, 0)
    } else {
        Cell::new(0, signf(heading.y()) as i32)
    }
}

impl TurnBack {
    fn pressed_into_a_barrier(&mut self, around: &Around<'_>, frame: &HintFrame) -> bool {
        let step = step_along(frame.heading);
        if step == Cell::ZERO {
            return false;
        }
        let city = around.city;
        let at = frame.position;
        let ahead = rect_ahead(at, step);
        if let Some(closed) = closed_tile_under(city, ahead) {
            self.subject = city
                .today
                .is_in_the_fenced_park(closed)
                .then_some(Subject::ParksFence);
            self.barrier = Some((closed, city.tile_to_world(closed)));
            return true;
        }
        let along = step.to_vec2();
        for id in around.events.bodies_on(ahead) {
            let Some(body) = around.event(id) else {
                continue;
            };
            let tile = city.world_to_tile(body.body_place);
            if !shuts_its_street(city, tile) {
                continue;
            }
            let her_own = at + along * SLACK;
            let the_prams = at + along * (tuning::PLAYER_BODY_RADIUS + SLACK);
            if around.holds_off(id, her_own, tuning::PLAYER_BODY_RADIUS)
                || around.holds_off(id, the_prams, her_numbers::PRAM_BODY_RADIUS)
            {
                self.subject = Some(Subject::Badge(body.row.picture()));
                self.barrier = Some((tile, body.body_place));
                return true;
            }
        }
        false
    }

    /// The way back for the barrier as the map gives it now; zero where the press `pressed` had no true arrow.
    fn way_back_now(&self, city: CityNow<'_>, pressed: Cell) -> Cell {
        match self.barrier {
            Some((tile, _)) if pressed != Cell::ZERO => self.way.from(city, tile),
            _ => Cell::ZERO,
        }
    }

    /// The way back when the press is head-on: she walks toward the barrier along its street, from far enough off.
    fn way_back_head_on(&self, city: CityNow<'_>, step: Cell) -> Cell {
        let Some((tile, at)) = self.barrier else {
            return Cell::ZERO;
        };
        let along = city.map.street_runs_along(tile);
        if along == Cell::ZERO {
            return Cell::ZERO;
        }
        let apart = if along.x != 0 {
            (self.her - at).x()
        } else {
            (self.her - at).y()
        };
        let side = signf(apart) as i32;
        if apart.abs() < HEAD_ON_PIXELS || step != -along * Cell::new(side, side) {
            return Cell::ZERO;
        }
        self.way.from(city, tile)
    }
}

impl Watcher for TurnBack {
    fn kind(&self) -> HintKind {
        HintKind::TurnBack
    }

    fn pre_empts(&self) -> bool {
        true
    }

    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {
        *self = Self::default();
    }

    fn subject(&self) -> Option<Subject> {
        self.subject
    }

    /// The way back for the press asked last, which is the cloud's own once it stands.
    fn way(&self, ask: &Ask<'_, '_>) -> Way {
        Way::back(self.way_back_now(ask.around.city, self.way_at_press))
    }

    /// No way back, or not the way it was when the standing press began. A press with no arrow has none to lose.
    fn is_over(&mut self, ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        self.way_back_now(ask.around.city, self.way_standing) != self.way_standing
    }

    fn is_obsolete(&mut self, _ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        !self.held
            && self
                .press_at
                .is_some_and(|at| frame.position.distance_to(at) >= WALKED_AWAY_PIXELS)
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        let city = ask.around.city;
        self.her = frame.position;
        self.way.walked(city, city.world_to_tile(self.her));
        self.held = self.pressed_into_a_barrier(ask.around, frame);
        if !self.held {
            self.pressed = 0.0;
            self.armed = true;
            return false;
        }
        self.pressed += frame.delta;
        if !self.armed || self.pressed < PRESS_SECONDS {
            return false;
        }
        self.way_at_press = self.way_back_head_on(city, step_along(frame.heading));
        self.press_at = Some(self.her);
        true
    }

    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {
        self.armed = false;
        self.way_standing = self.way_at_press;
    }

    /// A second press while the cloud stands is the press the cloud carries from then on.
    fn stands_again(&mut self) -> bool {
        self.way_standing = self.way_at_press;
        true
    }
}

#[cfg(test)]
mod tests;
