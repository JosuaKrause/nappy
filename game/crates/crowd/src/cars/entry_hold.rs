//! Whether new cars may come in. Replaces `src/crowd/car_entry_hold.gd` and `held_ground.gd`.

use base::floats::maxf;
use base::{Rect, Vec2};

/// Everywhere, on patches, or nowhere: one state, since a hold on the whole city takes the place of one on patches.
#[derive(Clone, Debug, Default, PartialEq)]
pub enum CarEntryHold {
    #[default]
    Free,
    Everywhere,
    On(Vec<Rect>),
}

impl CarEntryHold {
    pub fn holds_every_entry(&self) -> bool {
        *self == Self::Everywhere
    }
    /// Whether `at` is on one of the patches, their edges included: false while every entry is held, which is its own
    /// question.
    pub fn holds_the_entry_at(&self, at: Vec2) -> bool {
        let Self::On(patches) = self else {
            return false;
        };
        patches.iter().any(|patch| {
            let (from, to) = (patch.position, patch.end());
            let across = maxf(maxf(from.x() - at.x(), at.x() - to.x()), 0.0);
            let along = maxf(maxf(from.y() - at.y(), at.y() - to.y()), 0.0);
            across + along <= 0.0
        })
    }
}

#[cfg(test)]
mod tests;
