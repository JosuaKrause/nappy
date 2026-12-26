//! Where a place on the screen is on the ground. Follows the engine's `core/math/transform_2d.cpp`; its notice stands in
//! `base`'s `LICENSE-godot.txt`.

use base::floats::deg_to_rad;
use base::screen::{DESIGN_SIZE, ROTATED_SIZE};
use base::{Vec2, angles};

/// **How the ground lies on the screen now**: the engine's `Transform2D` of the canvas, from the ground to the box the
/// game is laid out in as it is presented. A finger's place goes back through it, so the way a finger points holds
/// under every camera.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Glass {
    /// Where a px to the right on the ground goes, and one down.
    pub right: Vec2,
    pub down: Vec2,
    /// Where the ground's own beginning lies.
    pub origin: Vec2,
}

impl Glass {
    /// As a camera that looks at `middle` shows it, `zoom` times as large, turned a quarter with the layout.
    pub fn of_a_camera(middle: Vec2, zoom: f64, is_turned: bool) -> Self {
        let by = zoom as f32;
        let (right, down, box_size) = if is_turned {
            (
                Vec2 { x: 0.0, y: by },
                Vec2 { x: -by, y: 0.0 },
                ROTATED_SIZE,
            )
        } else {
            (Vec2 { x: by, y: 0.0 }, Vec2 { x: 0.0, y: by }, DESIGN_SIZE)
        };
        let lies = Self {
            right,
            down,
            origin: Vec2::ZERO,
        };
        Self {
            origin: box_size * 0.5 - lies.turned(middle),
            ..lies
        }
    }

    /// The layout's own quarter turn: from the box it is laid out in to the one it is presented in.
    fn of_the_layout() -> Self {
        let quarter = deg_to_rad(90.0) as f32;
        let (sine, cosine) = (angles::sin_32(quarter), angles::cos_32(quarter));
        let lies = Self {
            right: Vec2 { x: cosine, y: sine },
            down: Vec2 {
                x: -sine,
                y: cosine,
            },
            origin: Vec2::ZERO,
        };
        Self {
            origin: ROTATED_SIZE * 0.5 - lies.turned(DESIGN_SIZE * 0.5),
            ..lies
        }
    }

    fn turned(self, way: Vec2) -> Vec2 {
        Vec2 {
            x: self.right.x * way.x + self.down.x * way.y,
            y: self.right.y * way.x + self.down.y * way.y,
        }
    }

    /// Where a place on the ground is seen.
    pub fn seen(self, on_the_ground: Vec2) -> Vec2 {
        self.turned(on_the_ground) + self.origin
    }

    /// The other way round: `affine_inverse()`.
    fn back(self) -> Self {
        let whole = 1.0 / (self.right.x * self.down.y - self.right.y * self.down.x);
        let lies = Self {
            right: Vec2 {
                x: self.down.y * whole,
                y: self.right.y * -whole,
            },
            down: Vec2 {
                x: self.down.x * -whole,
                y: self.right.x * whole,
            },
            origin: Vec2::ZERO,
        };
        Self {
            origin: lies.turned(-self.origin),
            ..lies
        }
    }

    /// What of the ground is at a place on the screen.
    pub fn on_the_ground(self, seen: Vec2) -> Vec2 {
        self.back().seen(seen)
    }
}

/// A place of the layout as it is presented, the other way round of [`base::screen::to_design_space`].
pub(crate) fn to_presented(place: Vec2, is_turned: bool) -> Vec2 {
    if is_turned {
        Glass::of_the_layout().seen(place)
    } else {
        place
    }
}

#[cfg(test)]
mod tests;
