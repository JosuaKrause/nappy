//! Which way a long vehicle faces on its route: its middle goes along the route and its back wheels follow it as something
//! pulled does, so its back cuts inside its front round a corner.
//!
//! Replaces `src/events/simulation/behaviours/trailing_back.gd`. A function of the route and of how far along it the
//! vehicle is, so what it works out of a route it holds only until that changes.

use base::angles::{self, PI};
use base::crowd_numbers::BACK;
use base::floats::wrapf;
use base::{UnshortenedGround, Vec2};

/// Within how many radians it faces along a piece it counts as straight on it.
const STRAIGHT: f64 = PI / 360.0;

pub(super) struct TrailingBack {
    ground: UnshortenedGround,
    /// The route `off` was worked out for, by how many places it has and where it begins and ends.
    of: Option<(usize, Vec2, Vec2)>,
    /// By how much it faces off each piece as it comes onto it, in radians on the ground.
    off: Vec<f32>,
}

/// How far off its way what is `off` it still faces once it has been pulled `by` px straight along it.
fn pulled(off: f64, by: f64) -> f64 {
    let left = 2.0 * angles::atan(angles::tan(off * 0.5) * angles::exp(-by / BACK));
    if left.abs() > STRAIGHT { left } else { 0.0 }
}

impl TrailingBack {
    pub fn new(ground: UnshortenedGround) -> Self {
        Self {
            ground,
            of: None,
            off: Vec::new(),
        }
    }

    /// Which way it is seen facing `on` px along the piece of `route` that ends at its place `piece`.
    pub fn facing(&mut self, route: &[Vec2], piece: usize, on: f64) -> Vec2 {
        let along = route[piece] - route[piece - 1];
        let off = self.off_after(route, piece, on);
        if off == 0.0 {
            return along.normalized();
        }
        self.ground
            .seen(self.ground.of_seen(along).rotated(off))
            .normalized()
    }
    pub fn is_straight(&mut self, route: &[Vec2], piece: usize, on: f64) -> bool {
        self.off_after(route, piece, on) == 0.0
    }

    fn off_after(&mut self, route: &[Vec2], piece: usize, on: f64) -> f64 {
        self.work_out(route);
        let off = f64::from(self.off[piece - 1]);
        if off == 0.0 {
            return 0.0;
        }
        let along = (route[piece] - route[piece - 1]).normalized();
        pulled(off, on * self.ground.of_seen(along).length())
    }

    fn work_out(&mut self, route: &[Vec2]) {
        let asked = route
            .first()
            .zip(route.last())
            .map(|(&first, &last)| (route.len(), first, last));
        if asked == self.of {
            return;
        }
        self.of = asked;
        self.off.clear();
        let mut faces = 0.0;
        for i in 1..route.len() {
            let way = self.ground.of_seen(route[i] - route[i - 1]);
            if way == Vec2::ZERO {
                self.off.push(0.0);
                continue;
            }
            let mut off = if i > 1 {
                wrapf(faces - way.angle(), -PI, PI)
            } else {
                0.0
            };
            // Turned round on the spot it faces the new way at once, as a shorter one does.
            if off.abs() <= STRAIGHT || off.abs() > PI * 0.95 {
                off = 0.0;
            }
            self.off.push(off as f32);
            faces = way.angle() + pulled(off, way.length());
        }
    }
}

#[cfg(test)]
mod tests;
