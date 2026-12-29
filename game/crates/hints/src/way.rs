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
    /// On along it, once she has taken the turn into it.
    Turn,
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
    /// The step she comes to the turn by; zero for a way with no turn.
    came: Cell,
}

impl Way {
    /// The way a thought that names none holds.
    pub const NONE: Self = Self {
        manner: Manner::None,
        direction: Cell::ZERO,
        came: Cell::ZERO,
    };

    /// A way she walks on.
    pub fn walk(direction: Cell) -> Self {
        Self::of(Manner::Walk, direction)
    }

    /// A way back.
    pub fn back(direction: Cell) -> Self {
        Self::of(Manner::Back, direction)
    }

    /// The way on past a turn she comes to by `came`. No turn is one that goes on straight or back.
    pub fn turn(came: Cell, direction: Cell) -> Self {
        let is_a_turn = is_a_step(came) && (came.x == 0) != (direction.x == 0);
        match Self::of(Manner::Turn, direction) {
            way if is_a_turn && !way.is_none() => Self { came, ..way },
            _ => Self::NONE,
        }
    }

    fn of(manner: Manner, direction: Cell) -> Self {
        if !is_a_step(direction) {
            return Self::NONE;
        }
        Self {
            manner,
            direction,
            came: Cell::ZERO,
        }
    }

    /// Whether the thought names no way.
    pub fn is_none(self) -> bool {
        self.manner == Manner::None
    }

    pub fn manner(self) -> Manner {
        self.manner
    }

    /// The step she comes to the turn by; zero for a way with no turn.
    pub fn came(self) -> Cell {
        self.came
    }

    /// The screen step the way takes; zero for none.
    pub fn direction(self) -> Cell {
        self.direction
    }
}

fn is_a_step(step: Cell) -> bool {
    [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT].contains(&step)
}

#[cfg(test)]
mod tests;
