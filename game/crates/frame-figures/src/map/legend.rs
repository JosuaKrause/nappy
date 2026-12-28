//! The short line of what each color means, beside the map.

use super::{HER, filled, still};
use base::{Color, Rect, Vec2};
use paint::{Drawn, Layer, Shape};

/// The room the words take, their swatches with them.
pub(super) const WIDTH: f64 = 232.0;
const SIZE: f64 = 20.0;
/// From one line's middle to the next.
const PITCH: f64 = 34.0;
const SWATCH: f64 = 18.0;
const WORDS: Color = Color::with_alpha(1.0, 1.0, 1.0, 0.95);

/// What stands before a line's words.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(super) enum Before {
    Square(Color),
    /// Her mark's shape, pointing up.
    Point(Color),
    /// What the day placed and does not end it.
    Cross,
    /// What the day placed and does end it.
    Block,
}

/// Every line, from the top.
pub(super) fn lines() -> [(Before, &'static str); 15] {
    use Before::{Block, Cross, Point, Square};
    [
        (Point(HER), "you, facing"),
        (Square(still::TRAIL), "walked"),
        (Square(still::TRAIL_RUNNING), "ran"),
        (Square(still::HOME), "home"),
        (Square(still::CALM), "calm place"),
        (Square(still::CORRIDOR), "today's routes"),
        (Square(still::SPINE), "main road"),
        (Square(still::CLOSURE), "closed street"),
        (Square(still::DEAD_END), "built over"),
        (Square(still::WALL), "wall"),
        (Square(still::FRICTION), "friction"),
        (Square(still::SET_PIECE), "set piece"),
        (Square(still::NO_ROLE), "other event"),
        (Cross, "costs you"),
        (Block, "ends the day"),
    ]
}

/// Writes the lines, the first one's swatch with its upper left corner at `corner`.
pub(super) fn write(into: &mut Vec<Drawn>, corner: Vec2) {
    for (row, (before, words)) in (0..).zip(lines()) {
        let at = corner + Vec2::new(0.0, f64::from(row) * PITCH);
        let square = |x: f64, y: f64, w: f64, h: f64, color: Color| {
            filled(Rect::at(at + Vec2::new(x, y), Vec2::new(w, h)), color)
        };
        let third = SWATCH / 3.0;
        match before {
            Before::Square(color) => into.push(square(0.0, 0.0, SWATCH, SWATCH, color)),
            Before::Point(color) => {
                let points = vec![
                    at + Vec2::new(SWATCH * 0.5, 0.0),
                    at + Vec2::new(SWATCH, SWATCH),
                    at + Vec2::new(0.0, SWATCH),
                ];
                let point = Drawn::new(Layer::Screen, 0.0, Shape::Outline(points));
                into.push(point.tinted(color));
            }
            Before::Cross => {
                into.push(square(0.0, third, SWATCH, third, WORDS));
                into.push(square(third, 0.0, third, SWATCH, WORDS));
            }
            Before::Block => into.push(square(0.0, 0.0, SWATCH, SWATCH, WORDS)),
        }
        let text = Shape::Text {
            words: words.to_owned(),
            at: at + Vec2::new(SWATCH + 10.0, SWATCH - 2.0),
            size: SIZE,
            outline: None,
        };
        into.push(Drawn::new(Layer::Screen, 0.0, text).tinted(WORDS));
    }
}
