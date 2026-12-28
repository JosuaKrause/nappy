//! What a walker holds down: the two axes as the old rigs pressed them (`TouchControls.set_axis()`) and the key to run.

use base::{UnshortenedGround, Vec2};
use ports::HerKeys;

/// What is held until something else is held or it is let go of.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Press {
    /// The two axes, on the ground, as strongly as each is held: right and down are positive.
    pub axis: Vec2,
    pub runs: bool,
}

impl Press {
    pub const NONE: Self = Self {
        axis: Vec2::ZERO,
        runs: false,
    };

    /// What her step is handed for it: the way the four keys of the axes ask for, as the engine read them, turned from the
    /// ground to the screen as the controls turn a player's.
    pub fn keys(self, ground: &UnshortenedGround) -> HerKeys {
        let strength = |value: f64| (value as f32).clamp(0.0, 1.0);
        let (x, y) = (self.axis.x(), self.axis.y());
        let ways = [-x, x, -y, y].map(strength);
        HerKeys {
            way: ground.heading_seen(base::held_way::held_way(ways)),
            runs: self.runs,
        }
    }
}
