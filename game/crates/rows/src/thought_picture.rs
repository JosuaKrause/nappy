//! **The picture a thought bubble shows of a thing**, as the parts the street draws it from: regions of the sheets, back
//! to front, each with the rectangle it fills in the picture's own px, every part at the size it is handed. A value: it
//! holds names, sizes and places and reads nothing. Whoever knows what a thing is drawn as makes it (part
//! `picture-tables` for an event, `hints` for a barrier or a door), and the bubble lays every part where it says.
//!
//! Three layouts, each the way the street lays the parts: a silhouette over one canvas, its body and its wheels over each
//! other as the screen-edge badge lays them ([`ThoughtPicture::overlaid`]); a pack side by side, edge to edge on one
//! ground line ([`ThoughtPicture::beside`], one part at a time); and a part standing on its feet before the middle of the
//! others ([`ThoughtPicture::before_the_middle`]). No parts is no picture of its own.
//!
//! Replaces `src/events/simulation/views/thought_picture.gd`.

use base::{Rect, Vec2};

/// The parts of one thought's picture, back to front.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct ThoughtPicture {
    parts: Vec<(String, Rect)>,
    /// The box the parts fill, in the coordinates they were placed in, so a part above or left of the first is inside.
    covers: Rect,
}

impl ThoughtPicture {
    /// The parts `names` over one canvas of `canvas` size, the first part's own.
    pub fn overlaid(names: &[String], canvas: Vec2) -> Self {
        let mut picture = Self::default();
        for name in names {
            picture.add(name, Rect::at(Vec2::ZERO, canvas));
        }
        picture
    }

    /// Lays the part `name`, `size` big, to the right of the parts so far, its foot on the ground line.
    pub fn beside(&mut self, name: &str, size: Vec2) {
        let left = if self.parts.is_empty() {
            0.0
        } else {
            self.covers.end().x()
        };
        self.standing(name, size, Vec2::new(left + size.x() * 0.5, 0.0));
    }

    /// Lays the part `name` over the parts so far, its foot on their ground line at their middle: the sign on a run of
    /// fence.
    pub fn before_the_middle(&mut self, name: &str, size: Vec2) {
        let middle = self.covers.center().x();
        self.standing(name, size, Vec2::new(middle, 0.0));
    }

    /// Lays a part whose foot, the middle of its bottom edge, stands at `foot`.
    fn standing(&mut self, name: &str, size: Vec2, foot: Vec2) {
        let corner = foot - Vec2::new(size.x() * 0.5, size.y());
        self.add(name, Rect::at(corner, size));
    }

    fn add(&mut self, name: &str, on: Rect) {
        self.covers = if self.parts.is_empty() {
            on
        } else {
            self.covers.merge(on)
        };
        self.parts.push((name.to_owned(), on));
    }

    /// The names of its parts, back to front.
    pub fn names(&self) -> impl Iterator<Item = &str> {
        self.parts.iter().map(|(name, _)| name.as_str())
    }

    /// The rectangle part `index` fills, in the picture's own px, the picture's upper left corner at zero; no area for a
    /// part there is not.
    pub fn rect(&self, index: usize) -> Rect {
        self.parts.get(index).map_or(Rect::default(), |(_, on)| {
            Rect::at(on.position - self.covers.position, on.size)
        })
    }

    /// The picture's whole size: the box every part fills.
    pub fn size(&self) -> Vec2 {
        self.covers.size
    }

    /// Whether it has no part, and so is no picture of its own.
    pub fn is_empty(&self) -> bool {
        self.parts.is_empty()
    }
}

#[cfg(test)]
mod tests;
