//! One part of a house's front, laid. Replaces `Laid` of `src/city/house_front.gd`.

use base::{Color, Rect, Vec2, floats};
use rows::city_kit::Part;

/// Which part, where its ground point lies from the front's foot, in what color, and what of it shows: no more than lies on
/// the wall between two ends, and of the bricks no more than the wall's height.
#[derive(Clone, Debug)]
pub(crate) struct Laid {
    pub(crate) part: Part,
    pub(crate) at: Vec2,
    /// The two ends it is cut at, a west and an east one.
    between: Vec2,
    pub(crate) color: Color,
    height: f64,
}

impl Laid {
    pub(crate) fn new(part: Part, at: Vec2, between: Vec2) -> Self {
        Self {
            part,
            at,
            between,
            color: Color::WHITE,
            height: f64::INFINITY,
        }
    }

    pub(crate) fn tinted(self, color: Color) -> Self {
        Self { color, ..self }
    }

    pub(crate) fn no_higher_than(self, height: f64) -> Self {
        Self { height, ..self }
    }

    /// The piece of its picture, `size` px large, that shows.
    pub(crate) fn piece(&self, size: Vec2) -> Rect {
        let shown = self.part.piece_on_a_house(
            size,
            self.at.x() - self.between.x(),
            self.between.y() - self.between.x(),
        );
        let top = floats::maxf(
            shown.position.y(),
            self.part.ground_point().y() - self.height,
        );
        Rect::new(shown.position.x(), top, shown.size.x(), size.y() - top)
    }

    /// Where the corner of a piece of it comes, for a front whose foot is at `foot`.
    pub(crate) fn corner_of(&self, piece: Rect, foot: Vec2) -> Vec2 {
        foot + self.at - self.part.ground_point() + piece.position
    }
}
