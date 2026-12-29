//! What of the street's things stops her: the posts, the monuments, the feet of the parks' things, the barriers and the
//! dug up roads. A heap of garbage stops her by `city-dressing`'s answer, and nothing fixed for the run has a body.
//! Replaces the bodies of `Prop`, `ParkThing` and `City._spawn_barrier()`.

use crate::StreetThings;
use base::{Rect, Vec2};
use ports::{Solid, SolidNearHer, SolidOf, SolidShape, SolidThings};

/// One body with the box it reaches, worked out when it is made.
#[derive(Debug, Clone)]
pub(crate) struct Body {
    reach: Rect,
    solid: Solid,
}

impl Body {
    /// A body of this shape round `at`, turned by nothing.
    pub fn new(at: Vec2, shape: SolidShape, of: SolidOf) -> Self {
        let half = match &shape {
            SolidShape::Rectangle(half) => *half,
            SolidShape::Disc(radius) => Vec2::new(*radius, *radius),
            SolidShape::Capsule(half, radius) => Vec2::new(half + radius, *radius),
            SolidShape::Outline(corners) => corners.iter().fold(Vec2::ZERO, |most, corner| {
                Vec2::new(
                    most.x().max(corner.x().abs()),
                    most.y().max(corner.y().abs()),
                )
            }),
            SolidShape::Ground(shape) => Vec2::new(shape.reach(), shape.reach()),
        };
        Self {
            reach: Rect::at(at - half, half * 2.0),
            solid: Solid {
                at,
                axis: Vec2::RIGHT,
                shape,
                of,
            },
        }
    }
}

impl SolidThings for StreetThings {
    /// The day's props first, then what shuts the streets, each in the order it was stood.
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        out.extend(
            self.solids
                .iter()
                .filter(|body| body.reach.intersects(within))
                .map(|body| body.solid.clone()),
        );
    }
}

#[cfg(test)]
mod tests;
