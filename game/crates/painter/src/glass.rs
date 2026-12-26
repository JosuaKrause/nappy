//! Where on the canvas the game is shown, and how a place of the world or of the screen comes there.

use base::{Rect, Vec2, screen};

/// The canvas, and the part of it the game fills: the screen's 1280 by 720 as large as it fits, or that turned a quarter
/// on a phone held upright. The shell works it out from the window.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Glass {
    /// In px of the canvas, as `area` is.
    pub width: i32,
    pub height: i32,
    pub area: Rect,
    pub is_turned: bool,
}

/// Takes places to px of the canvas. In 64 bits until the end, so that a street far from the map's corner lies as still as
/// one near it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Onto {
    /// The canvas's place of nothing, and what one px right and one px down add.
    from: (f64, f64),
    right: (f64, f64),
    down: (f64, f64),
}

impl Onto {
    /// `shown` fills the game's part of the canvas.
    pub(crate) fn of(glass: &Glass, shown: Rect) -> Self {
        let (at, size) = (glass.area.position, glass.area.size);
        let (across, high) = if glass.is_turned {
            (size.y(), size.x())
        } else {
            (size.x(), size.y())
        };
        let (wide, tall) = (across / shown.size.x(), high / shown.size.y());
        let (left, top) = (shown.position.x() * wide, shown.position.y() * tall);
        if glass.is_turned {
            // The screen's right is the canvas's down, and its down the canvas's left.
            Self {
                from: (at.x() + size.x() + top, at.y() - left),
                right: (0.0, wide),
                down: (-tall, 0.0),
            }
        } else {
            Self {
                from: (at.x() - left, at.y() - top),
                right: (wide, 0.0),
                down: (0.0, tall),
            }
        }
    }

    /// The whole screen, for its own furniture.
    pub(crate) fn screen(glass: &Glass) -> Self {
        Self::of(glass, Rect::at(Vec2::ZERO, screen::DESIGN_SIZE))
    }

    pub(crate) fn place(&self, at: Vec2) -> [f32; 2] {
        let part =
            |from: f64, right: f64, down: f64| (from + at.x() * right + at.y() * down) as f32;
        [
            part(self.from.0, self.right.0, self.down.0),
            part(self.from.1, self.right.1, self.down.1),
        ]
    }
}

#[cfg(test)]
mod tests;
