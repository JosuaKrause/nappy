//! **When she touches what the day offers**: near a bare place, her body on an ellipse, at the body of the thing the
//! place rides on, inside a man's own core, or let through a door. Which of these is decided as the place is offered and
//! asked again each step of the thing it rides on.
//!
//! Replaces `src/resistance/contact_point.gd`.

use super::REACH;
use base::{StreetLattice, Vec2, angles, tuning};
use facts::{EventId, Playground};
use ports::{AroundHer, EventPhase};
use rows::EventDef;
use rows::resistance_steps::{Step, TargetKind};

/// How finely the outline of an ellipse is walked: close enough that the overlap answered is the true one to within a
/// pixel.
const ELLIPSE_SAMPLES: i32 = 96;

/// How a place is touched where it rides on nothing that says otherwise.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Touch {
    /// Her middle within the offer's reach of it.
    Near,
    /// Her body over the ellipse of these half axes round it.
    Ellipse(Vec2),
    /// By being let through it: no distance completes it.
    Crossing,
}

/// How the place of `step` is touched, and how near her middle has to come for it: the reach is also how far out a guard
/// who waits there is worked from.
pub(super) fn of_a_place(
    step: &Step,
    mast: Option<&EventDef>,
    lattice: &StreetLattice,
) -> (Touch, f64) {
    match step.target_kind() {
        TargetKind::Door => (Touch::Crossing, REACH),
        TargetKind::Mast => {
            let pole = mast.map_or(0.0, EventDef::solid_reach);
            (Touch::Near, body_reach(pole, REACH))
        }
        TargetKind::ParkSwing => {
            let base = Playground::swing_reach();
            (Touch::Ellipse(base), base.x() + tuning::PLAYER_BODY_RADIUS)
        }
        TargetKind::StationDoor => (Touch::Near, base::frontage::door_reach(lattice)),
        TargetKind::Event | TargetKind::Scar | TargetKind::Neighbor => (Touch::Near, REACH),
    }
}

/// How far from a body's middle a touch of it counts: its furthest reach, her own body and `within`.
pub(super) fn body_reach(solid: f64, within: f64) -> f64 {
    solid + tuning::PLAYER_BODY_RADIUS + within
}

/// The event `id` while it is there to be touched.
pub(super) fn there<'a>(around: &'a AroundHer<'_>, id: EventId) -> Option<&'a ports::EventNow> {
    around
        .events
        .now(id)
        .filter(|event| event.phase != EventPhase::Gone)
}

/// Whether her standing at `her` completes the offer: `at` with `reach`, riding on `rider`.
pub(super) fn completes(
    around: &AroundHer<'_>,
    step: &Step,
    touch: Touch,
    at: Vec2,
    reach: f64,
    rider: Option<EventId>,
    her: Vec2,
) -> bool {
    if touch == Touch::Crossing {
        return false;
    }
    if let Some(event) = rider.and_then(|id| there(around, id)) {
        if step.completes_at_inner_radius {
            return event.place.distance_to(her) <= event.row.core_within();
        }
        // **A body is touched from any side of it**, a parked vehicle by the ground it is solid on, since it is several
        // times as long as it is wide.
        let solid = event.row.solid_reach();
        if solid > 0.0 {
            let within = tuning::PLAYER_BODY_RADIUS + REACH;
            return match event.solid_box {
                Some(ground) if event.row.body().stands_on_its_ground() => {
                    her.distance_to(her.clamp(ground.position, ground.end())) <= within
                }
                _ => her.distance_to(event.body_place) <= solid + within,
            };
        }
    }
    match touch {
        Touch::Ellipse(half) => overlaps(at, half, her),
        _ => at.distance_to(her) <= reach,
    }
}

/// Whether her body round `her` overlaps the ground ellipse round `center` with half axes `half`: her middle in it, or
/// within her body of its outline.
fn overlaps(center: Vec2, half: Vec2, her: Vec2) -> bool {
    let local = her - center;
    if half.x() <= 0.0 || half.y() <= 0.0 {
        return false;
    }
    if (local.x() * local.x()) / (half.x() * half.x())
        + (local.y() * local.y()) / (half.y() * half.y())
        <= 1.0
    {
        return true;
    }
    (0..ELLIPSE_SAMPLES).any(|sample| {
        let angle = angles::TAU * f64::from(sample) / f64::from(ELLIPSE_SAMPLES);
        let outline = Vec2::new(angles::cos(angle) * half.x(), angles::sin(angle) * half.y());
        local.distance_to(outline) <= tuning::PLAYER_BODY_RADIUS
    })
}

#[cfg(test)]
mod tests;
