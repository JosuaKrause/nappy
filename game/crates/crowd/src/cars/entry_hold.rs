//! Whether new cars may come in. Replaces `src/crowd/car_entry_hold.gd`.

use base::Vec2;
use ports::HeldGround;

/// Everywhere, on one patch, or nowhere: one state, since a hold on the whole city takes the place of one on a patch.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub enum CarEntryHold {
    #[default]
    Free,
    Everywhere,
    On(HeldGround),
}

impl CarEntryHold {
    pub fn holds_every_entry(&self) -> bool {
        *self == Self::Everywhere
    }
    /// Whether `at` is on the patch: false while every entry is held, which is its own
    /// question.
    pub fn holds_the_entry_at(&self, at: Vec2) -> bool {
        match self {
            Self::On(patch) => patch.covers(at),
            Self::Free | Self::Everywhere => false,
        }
    }
}

#[cfg(test)]
mod tests;
