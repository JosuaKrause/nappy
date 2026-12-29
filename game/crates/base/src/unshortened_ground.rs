//! Replaces `src/unshortened_ground.gd`.

use crate::Vec2;
use crate::tuning;

/// **The ground before it is shortened up the screen, by one share**: a length running up the screen is seen at
/// the share of its length, and one running across it whole. A place in the world is a place as seen (a tile is
/// as high on the screen as it is wide), so what is meant to be the same in every direction is worked out here
/// and shown by `seen()`: a car's turn is a circle here and an ellipse on the screen (`CarTurn`), and she
/// covers as much ground in a second going up as going across while the screen shows her going slower
/// (`Stroller`).
///
/// Which share it is built with says what the lengths are of: a run has one for what movers cover and one for
/// what the pictures show (`GroundRule`). A share of 1 shortens nothing, and every answer is then the px it was
/// handed, to the bit.
///
/// Arithmetic only, the same for every place: a point is stretched about the map's top edge, so only
/// differences between two points are lengths on the ground.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct UnshortenedGround {
    /// How much of its length ground running up the screen is seen at.
    up_the_screen: f64,
}

impl UnshortenedGround {
    pub fn new(up_the_screen: f64) -> Self {
        Self { up_the_screen }
    }

    /// A place or a way as seen, on the ground.
    pub fn of_seen(&self, seen_at: Vec2) -> Vec2 {
        Vec2::new(seen_at.x(), seen_at.y() / self.up_the_screen)
    }

    /// A place or a way on the ground, as seen.
    pub fn seen(&self, on_the_ground: Vec2) -> Vec2 {
        Vec2::new(on_the_ground.x(), on_the_ground.y() * self.up_the_screen)
    }

    /// How long `length_seen`, seen running up the screen where `vertical` and across it otherwise, is on the
    /// ground.
    pub fn length_of_seen(&self, vertical: bool, length_seen: f64) -> f64 {
        if vertical {
            length_seen / self.up_the_screen
        } else {
            length_seen
        }
    }

    /// How long `on_the_ground` is seen, running up the screen where `vertical` and across it otherwise.
    pub fn seen_length(&self, vertical: bool, on_the_ground: f64) -> f64 {
        if vertical {
            on_the_ground * self.up_the_screen
        } else {
            on_the_ground
        }
    }

    /// How long a way as seen is on the ground: what a mover that went it has covered, and of a velocity as
    /// seen, how much ground it covers a second.
    pub fn length(&self, way: Vec2) -> f64 {
        self.of_seen(way).length()
    }

    /// How far a mover heading `heading` on the screen is seen to go for each px of ground it covers: 1 across
    /// the screen, the share up it, between the two on a diagonal. Exactly 1 for every heading where the share
    /// is 1.
    pub fn pace(&self, heading: Vec2) -> f64 {
        if heading == Vec2::ZERO {
            1.0
        } else {
            heading.length() / self.length(heading)
        }
    }

    /// The heading on the ground of a mover seen heading `heading` on the screen, as long as that is.
    pub fn heading_of_seen(&self, heading: Vec2) -> Vec2 {
        self.of_seen(heading) * self.pace(heading)
    }

    /// The heading on the screen of a mover heading `on_the_ground`, as long as that is: `heading_of_seen()`
    /// back.
    pub fn heading_seen(&self, on_the_ground: Vec2) -> Vec2 {
        if on_the_ground == Vec2::ZERO {
            return Vec2::ZERO;
        }
        let shown = self.seen(on_the_ground);
        shown * (on_the_ground.length() / shown.length())
    }

    /// Where a mover that covers `covered` px of ground is seen to go, along `heading` on the screen. A heading
    /// shorter than one covers its own share of them, as a stick held part of the way walks her slower.
    pub fn step(&self, heading: Vec2, covered: f64) -> Vec2 {
        heading * (covered * self.pace(heading))
    }

    /// Her velocity as seen, one step on from `from`: toward `heading` at `speed` px of ground a second, or toward
    /// standing. She goes the way she is steered on the screen, and speeds up and slows over the ground, so up the screen
    /// she is seen to go slower and takes as long to get there. Her own step and a scripted walk's plan ask the same one.
    pub fn eased(&self, from: Vec2, heading: Vec2, speed: f64, delta: f64) -> Vec2 {
        let going = self.of_seen(from);
        let speed = if heading == Vec2::ZERO { 0.0 } else { speed };
        let wanted = self.of_seen(self.step(heading, speed));
        self.seen(going.move_toward(wanted, tuning::quickness(going, wanted) * delta))
    }
}

#[cfg(test)]
mod tests;
