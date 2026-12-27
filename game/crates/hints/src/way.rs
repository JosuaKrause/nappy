//! The way a thought of hers names, and how she goes it.
//!
//! Replaces `src/player/hints/thought_way.gd`.

use base::Cell;

/// How she goes the way: not at all (the thought names none), on along it, or back.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Manner {
    #[default]
    None,
    Walk,
    Back,
}

/// **One of the four screen steps and a manner**, which is which arrow says it. A value: it is read from a watcher
/// when its cloud goes up, and the arrow in the cloud follows from it, so no second place works out what the arrow
/// is.
///
/// **An arrow is true or it is not there**: [`Way::walk`] and [`Way::back`] answer none for a direction that is not
/// one of the four screen steps, so a way never holds a direction that points nowhere or between two axes.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Way {
    manner: Manner,
    direction: Cell,
}

impl Way {
    /// The way a thought that names none holds.
    pub const NONE: Self = Self {
        manner: Manner::None,
        direction: Cell::ZERO,
    };

    /// A way she walks on.
    pub fn walk(direction: Cell) -> Self {
        Self::of(Manner::Walk, direction)
    }

    /// A way back.
    pub fn back(direction: Cell) -> Self {
        Self::of(Manner::Back, direction)
    }

    fn of(manner: Manner, direction: Cell) -> Self {
        if ![Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT].contains(&direction) {
            return Self::NONE;
        }
        Self { manner, direction }
    }

    /// Whether the thought names no way.
    pub fn is_none(self) -> bool {
        self.manner == Manner::None
    }

    pub fn manner(self) -> Manner {
        self.manner
    }

    /// The screen step the way takes; zero for none.
    pub fn direction(self) -> Cell {
        self.direction
    }
}

#[cfg(test)]
mod tests;
