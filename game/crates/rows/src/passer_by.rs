//! Replaces `src/events/data/parts/passer_by.gd`.

use base::{Color, Vec2};

/// **A passer-by the crowd gave up to the man who took them**: where they stood and the coat they wore, what
/// the event draws held in the walker's place (`PassersBy::take()`). A value, made once by the crowd and never
/// changed.
#[derive(Clone, Debug)]
pub struct PasserBy {
    /// Starts as `Vec2::ZERO`.
    place: Vec2,
    /// Starts as `Color::WHITE`.
    coat: Color,
}

impl PasserBy {
    /// The passer-by who stood at `place` in `coat`.
    pub fn standing_at(place: Vec2, coat: Color) -> Self {
        todo!()
    }

    /// Where they stood when they were taken.
    pub fn place(&self) -> Vec2 {
        todo!()
    }

    /// The color of their coat.
    pub fn coat(&self) -> Color {
        todo!()
    }
}
