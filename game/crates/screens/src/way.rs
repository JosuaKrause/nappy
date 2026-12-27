//! The arrow home and the arrow to the day's task, one kind in two colors. Replaces `src/ui/home_arrow.gd`.

use crate::text::{Paper, Style, ascent, lay, line};
use base::floats::{is_zero_approx, maxf, minf, roundi};
use base::{Color, Rect, Vec2, palette, screen, tuning};
use paint::{DrawList, Shape};
use ports::HerNow;
use rows::texts;

/// How far in from the screen's edge it stands for a target that is off it: clear of the pause button.
const MARGIN: f64 = 96.0;
/// How far the chevron reaches from its middle.
const SIZE: f64 = 15.0;
const WORD_SIZE: f64 = 12.0;

/// Where the camera stands, to place a thing of the world on the screen.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Camera {
    /// The ground at the middle of the picture.
    pub middle: Vec2,
    /// Screen px for one px of ground.
    pub zoom: f64,
}

impl Camera {
    /// Where a place of the world lies in the design box. On a phone held upright too: the world is turned with the
    /// screen's own furniture, so what lies east of her lies to the box's right however the phone is held.
    pub fn on_the_screen(self, place: Vec2) -> Vec2 {
        (place - self.middle) * self.zoom + screen::DESIGN_SIZE * 0.5
    }
}

/// How far a ray from `middle` goes along `way` until it leaves `bounds`.
pub(crate) fn to_the_edge(bounds: Rect, middle: Vec2, way: Vec2) -> f64 {
    let mut best = f64::INFINITY;
    if !is_zero_approx(way.x()) {
        let edge = if way.x() > 0.0 {
            bounds.end().x()
        } else {
            bounds.position.x()
        };
        best = minf(best, (edge - middle.x()) / way.x());
    }
    if !is_zero_approx(way.y()) {
        let edge = if way.y() > 0.0 {
            bounds.end().y()
        } else {
            bounds.position.y()
        };
        best = minf(best, (edge - middle.y()) / way.y());
    }
    maxf(best, 0.0)
}

/// A chevron reaching `size` from `at`, turned to `way` (of length 1), with its dark line.
pub(crate) fn chevron(list: &mut DrawList, at: Vec2, way: Vec2, size: f64, color: Color) {
    let turned =
        |x: f64, y: f64| at + Vec2::new(x * way.x() - y * way.y(), x * way.y() + y * way.x());
    let points = vec![
        turned(size, 0.0),
        turned(-size * 0.7, size * 0.8),
        turned(-size * 0.25, 0.0),
        turned(-size * 0.7, -size * 0.8),
    ];
    let mut round = points.clone();
    round.push(points[0]);
    lay(list, color, Shape::Outline(points));
    lay(list, palette::OUTLINE, Shape::Line(round, 1.5));
}

/// A distance in tiles, as metres: a tile reads as a metre and a half.
pub(crate) fn metres(distance: f64) -> String {
    let metres = roundi(distance / tuning::TILE_SIZE as f64 * 1.5);
    texts::DISTANCE_METRES.replacen("%d", &metres.to_string(), 1)
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HomeArrow {
    color: Color,
    /// The word under it once its target is on the screen.
    word: &'static str,
}

impl HomeArrow {
    pub fn new(color: Color, word: &'static str) -> Self {
        Self { color, word }
    }

    pub fn draw(
        &self,
        target: Vec2,
        her: Option<&HerNow>,
        camera: Camera,
        paper: &Paper,
        list: &mut DrawList,
    ) {
        let on_screen = camera.on_the_screen(target);
        let middle = screen::DESIGN_SIZE * 0.5;
        let off = on_screen - middle;
        if off.length() < 1.0 {
            return;
        }
        let bounds = Rect::at(
            Vec2::new(MARGIN, MARGIN),
            screen::DESIGN_SIZE - Vec2::new(MARGIN, MARGIN) * 2.0,
        );
        let way = off.normalized();
        let is_in = bounds.has_point(on_screen);
        let at = if is_in {
            on_screen
        } else {
            middle + way * to_the_edge(bounds, middle, way)
        };
        chevron(list, at, way, SIZE, self.color);
        let word = if is_in {
            self.word.to_owned()
        } else {
            metres(her.map_or(0.0, |her| her.place.distance_to(target)))
        };
        let left = at.x() - paper.width(&word, WORD_SIZE) * 0.5;
        let top = at.y() + SIZE + 15.0 - ascent(WORD_SIZE);
        line(list, &word, left, top, Style::plain(WORD_SIZE, self.color));
    }
}

#[cfg(test)]
mod tests;
