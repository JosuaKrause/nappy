//! Whether new cars may come in. Replaces `src/crowd/car_entry_hold.gd` and `held_ground.gd`.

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
    pub fn holds_the_entry_at(&self, at: Vec2) -> bool {
        todo!()
    }
}
