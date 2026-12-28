//! What of the live events stops her: every piece of a body that stands, and the one body of a car that drives, turned as
//! it goes.

use super::living::Living;
use base::{GroundShape, Rect, Vec2};
use ports::{LiveEvents, Solid, SolidNearHer, SolidOf, SolidShape, SolidThings};

/// The farthest a car that drives reaches from its middle, a little more than the longest one's half, in px. Its box is
/// empty while it drives ([`ports::EventNow::solid_box`]), so it is looked for by its middle.
const A_LONG_CAR: f64 = 160.0;

impl SolidThings for Living {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        for id in LiveEvents::ids(self) {
            let Some(now) = LiveEvents::now(self, *id) else {
                continue;
            };
            // None for one that is hidden, up, on its way out or not down yet.
            let Some(ground) = now.solid_box else {
                continue;
            };
            let mut push = |at: Vec2, axis: Vec2, shape: GroundShape| {
                out.push(Solid {
                    at,
                    axis,
                    shape: SolidShape::Ground(shape),
                    of: SolidOf::Event(*id),
                });
            };
            match (LiveEvents::stance(self, *id), &now.solid) {
                (Some(stance), _) if ground.intersects(within) => {
                    for piece in stance.pieces() {
                        push(piece.center(), piece.axis(), *piece.ground_shape());
                    }
                }
                (None, Some((shape, _))) if within.grow(A_LONG_CAR).has_point(now.body_place) => {
                    // A boom lies across the way it faces.
                    let seen = LiveEvents::seen(self, *id);
                    push(
                        now.body_place,
                        seen.map_or(now.facing, |seen| seen.axis),
                        *shape,
                    );
                }
                _ => {}
            }
        }
    }
}
