//! Where each letter is, for whoever lays a line of text.

use crate::SheetId;
use base::{Rect, Vec2};

/// One letter as it is laid.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Letter {
    pub sheet: SheetId,
    /// Where on the sheet, in px; of no size for one that shows nothing. White, and its cover says how far the letter's edge
    /// is: half of it at the edge, more inside. So one sheet serves every size and every outline.
    pub from: Rect,
    /// Over how many px of the sheet the cover goes from none to whole.
    pub reach: f64,
    /// Where it is laid, from the pen's place on the base line, in px of the text.
    pub on: Rect,
    /// How far the pen goes on.
    pub width: f64,
}

/// The sheet of letters. Implemented by `text-and-menus`, asked by the painter for [`crate::Shape::Text`].
pub trait Letters {
    /// This letter at this size, with room for an outline so many px of the text wide. `None` for a letter the sheet has not, which is left out.
    fn letter(&self, letter: char, size: f64, outline: Option<f64>) -> Option<Letter>;
}

/// Every letter the whole of one sheet, half as wide as it is high.
#[derive(Clone, Copy, Debug)]
pub struct FakeLetters(pub SheetId);

impl Letters for FakeLetters {
    fn letter(&self, _letter: char, size: f64, outline: Option<f64>) -> Option<Letter> {
        let past = outline.unwrap_or(0.0);
        let laid = Rect {
            position: Vec2::new(0.0, -size),
            size: Vec2::new(size * 0.5, size),
        };
        Some(Letter {
            sheet: self.0,
            from: Rect::new(0.0, 0.0, 8.0, 16.0),
            reach: 4.0,
            on: laid.grow(past),
            width: size * 0.5,
        })
    }
}
