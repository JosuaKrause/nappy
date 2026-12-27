//! What the hints are lent of the game for one step, and the questions they ask of the live events.
//!
//! The questions replace those `src/events/simulation/event_manager.gd` answered (`rows_in_sight()`,
//! `doors_in_sight()`, `sees_plainly()`, `sees_half_of()`, `bodies_centred_on()`) and
//! `EventInstance.holds_off()`, each asked here of [`ports::LiveEvents`] and [`ports::InView`].

use base::{Rect, Vec2, tuning};
use facts::{CityNow, EventId, ways::tutorial_route::TutorialRoute};
use paint::Pictures;
use ports::{EventNow, EventPhase, InView, LiveEvents};
use rows::{PictureSizes, barrier_kit};

/// **What the hints read of the game in one step**, all of it borrowed: nothing here is kept.
#[derive(Clone, Copy)]
pub struct Around<'a> {
    pub city: CityNow<'a>,
    pub events: &'a dyn LiveEvents,
    pub view: &'a dyn InView,
    /// The table of the baked pictures: a hint whose picture is not on the sheets puts up no bubble.
    pub pictures: &'a dyn Pictures,
    pub sizes: &'a PictureSizes,
    /// The walk's tutorial route, on a walk that has one. It is the same for a whole walk.
    pub route: Option<&'a TutorialRoute>,
    /// Where today's chalk mark is, while one is on offer: the resistance's tasks know it, and the root asks them.
    pub mark: Option<Vec2>,
    /// Whose roadblocks stand today, which the picture of one is taken from.
    pub force: barrier_kit::Force,
}

impl<'a> Around<'a> {
    /// The event as it is now, `None` for one that is gone.
    pub(crate) fn event(&self, id: EventId) -> Option<&'a EventNow> {
        self.events
            .now(id)
            .filter(|event| event.phase != EventPhase::Gone)
    }

    /// The live events that are not gone, in the order they came in.
    pub(crate) fn events_now(&self) -> impl Iterator<Item = &'a EventNow> {
        let events = self.events;
        events
            .ids()
            .iter()
            .filter_map(move |id| events.now(*id))
            .filter(|event| event.phase != EventPhase::Gone)
    }

    /// **The events any part of which is in the picture**, none that is on its way out.
    pub(crate) fn rows_in_sight(&self) -> impl Iterator<Item = &'a EventNow> {
        let view = self.view;
        self.events_now().filter(move |event| {
            event.phase < EventPhase::Leaving
                && event.drawn.has_area()
                && view.sees_any(event.drawn)
        })
    }

    pub(crate) fn is_in_sight(&self, id: EventId) -> bool {
        self.rows_in_sight().any(|event| event.id == id)
    }

    /// Whether at least half of what it draws is seen. One inside a hut is drawn nowhere.
    pub(crate) fn sees_half_of(&self, event: &EventNow) -> bool {
        !event.is.inside && self.view.share_seen(event.drawn) >= 0.5
    }

    /// Whether she sees the whole of it, or half of one too large for the picture ever to hold.
    pub(crate) fn sees_plainly(&self, event: &EventNow) -> bool {
        if !self.sees_half_of(event) || event.phase >= EventPhase::Leaving {
            return false;
        }
        let drawn = event.drawn;
        self.view.sees_all(drawn)
            || drawn.size.x() > tuning::VIEW_HALF_EXTENT.x()
            || drawn.size.y() > tuning::VIEW_HALF_EXTENT.y()
    }

    /// The doors she may walk through whose place is in the picture.
    pub(crate) fn doors_in_sight(&self) -> impl Iterator<Item = &'a EventNow> {
        let view = self.view;
        self.events_now()
            .filter(move |event| event.row.detains_again() && view.sees(event.place))
    }

    /// The events with a solid body whose middle is on `stretch`.
    pub(crate) fn bodies_centred_on(&self, stretch: Rect) -> impl Iterator<Item = &'a EventNow> {
        self.events_now()
            .filter(move |event| event.solid_box.is_some() && stretch.has_point(event.body_place))
    }

    /// Whether a solid piece of its body stops a disc of `radius` at `center`.
    pub(crate) fn holds_off(&self, id: EventId, center: Vec2, radius: f64) -> bool {
        let Some(stance) = self.events.stance(id) else {
            return false;
        };
        stance.pieces().iter().any(|piece| {
            let shape = piece.ground_shape();
            let offset = center - piece.center();
            let axis = piece.axis().normalized();
            let local = Vec2::new(offset.dot(axis), offset.dot(Vec2::new(-axis.y(), axis.x())));
            let rounding = if shape.is_rect() {
                0.0
            } else {
                shape.rounding_radius()
            };
            shape.distance_to_spine(local) < rounding + radius
        })
    }
}
