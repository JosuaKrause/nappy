//! Turn here: on day 1, past the crossing street where the route turns, both sidewalks ahead are blocked.
//!
//! Replaces `src/player/hints/turn_here_watcher.gd`.

use crate::{
    Around, HintKind,
    far_sidewalk::{FarSidewalk, ROOM},
    frame::HintFrame,
    pictures::Subject,
    watcher::{Ask, Watcher},
    way::Way,
};
use base::{CellRect, Vec2};
use facts::{WorldMap, ways::tutorial_route::Bend};
use rows::event_def;

/// How much of her heading must lie along the way on for her to have turned.
const ALONG_COSINE: f64 = 0.7;

/// **The barrier on the sidewalk before her with the arrow down the street the route takes**, so that the turn has
/// a reason she can see. It is true or it is not said: a body that leaves her no room must stand on each of the two
/// sidewalks, each at least half in the picture. Once a walk, and on the way out alone.
#[derive(Debug)]
pub(crate) struct TurnHere {
    armed: bool,
    /// Whether she has been past the turn on this walk, after which the thought is done with.
    gone_past: bool,
    subject: Option<event_def::Look>,
}

impl Default for TurnHere {
    fn default() -> Self {
        Self {
            armed: true,
            gone_past: false,
            subject: None,
        }
    }
}

fn bend_of<'a>(around: &Around<'a>) -> Option<&'a Bend> {
    around.route.and_then(|route| route.bend())
}

fn heads_the_way_on(bend: Option<&Bend>, frame: &HintFrame) -> bool {
    bend.is_some_and(|bend| frame.heading.normalized().dot(bend.way_on().to_vec2()) >= ALONG_COSINE)
}

/// The look of the body she sees on `sidewalk` that leaves her no room to pass.
fn barrier_on(around: &Around<'_>, bend: &Bend, sidewalk: CellRect) -> Option<event_def::Look> {
    let stretch = around.city.tile_rect_to_world(sidewalk);
    let came: Vec2 = bend.came_by().to_vec2();
    let street = FarSidewalk::new(around.city, stretch.center(), came);
    around
        .bodies_centred_on(stretch)
        .find(|body| {
            around.sees_half_of(body)
                && body
                    .solid_box
                    .is_some_and(|solid| street.room_beside(solid) < ROOM)
        })
        .map(|body| body.row.picture())
}

impl TurnHere {
    fn applies(&mut self, around: &Around<'_>, frame: &HintFrame) -> bool {
        let Some(bend) = bend_of(around) else {
            return false;
        };
        if self.gone_past || heads_the_way_on(Some(bend), frame) {
            return false;
        }
        let corner = bend.corner_at(around.city.world_to_tile(frame.position));
        if corner < 0 {
            return false;
        }
        let mut ahead = None;
        for (index, sidewalk) in bend.ahead.iter().enumerate() {
            let Some(barrier) = barrier_on(around, bend, *sidewalk) else {
                return false;
            };
            if i64::try_from(index) == Ok(corner) {
                ahead = Some(barrier);
            }
        }
        self.subject = ahead;
        true
    }
}

impl Watcher for TurnHere {
    fn kind(&self) -> HintKind {
        HintKind::TurnHere
    }

    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {
        *self = Self::default();
    }

    /// The barrier on the sidewalk ahead of her, as of the step the thought applied.
    fn subject(&self) -> Option<Subject> {
        self.subject.map(Subject::Badge)
    }

    fn way(&self, ask: &Ask<'_, '_>) -> Way {
        bend_of(ask.around).map_or(Way::NONE, |bend| Way::walk(bend.way_on()))
    }

    fn asks(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        if bend_of(ask.around)
            .is_some_and(|bend| bend.is_past(ask.around.city.world_to_tile(frame.position)))
        {
            self.gone_past = true;
        }
        self.armed && self.applies(ask.around, frame)
    }

    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {
        self.armed = false;
    }

    fn show_given_back(&mut self, _ask: &mut Ask<'_, '_>) {
        self.armed = true;
    }

    /// Whether the way on is no longer one she can walk from where she stands.
    fn is_over(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        bend_of(ask.around).is_none_or(|bend| {
            !bend.has_the_way_on_from(ask.around.city.world_to_tile(frame.position))
        })
    }

    fn is_obsolete(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        heads_the_way_on(bend_of(ask.around), frame)
    }

    fn comes_back(&mut self, ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        self.applies(ask.around, frame)
    }
}

#[cfg(test)]
mod tests;
