//! The live events of one step as the recording has them.

use base::{GroundShape, Rect, Vec2};
use facts::{BodyStance, CityMap, CityNow, EventId, WorldMap};
use ports::{EventNow, EventPhase, EventSeen, GuardNow, HerNow, LiveEvents, WayFinder};
use std::collections::BTreeMap;

/// One event, and what stands beside its values.
#[derive(Clone)]
pub struct Recorded {
    pub now: EventNow,
    pub seen: EventSeen,
    pub stance: Option<BodyStance>,
    pub mean_over_its_beat: f64,
}

/// A number's and a place's bits, so that a question is found again by exactly what was asked.
pub type Asked = (u32, u32, u32);

#[derive(Clone, Default)]
pub struct Replayed {
    pub ids: Vec<EventId>,
    pub events: Vec<Recorded>,
    pub loudest: BTreeMap<Asked, f64>,
    /// The first question the recording holds no answer to.
    pub unasked: std::cell::RefCell<Option<String>>,
}

impl Replayed {
    fn event(&self, id: EventId) -> Option<&Recorded> {
        self.events.iter().find(|event| event.now.id == id)
    }
}

impl LiveEvents for Replayed {
    fn ids(&self) -> &[EventId] {
        &self.ids
    }
    fn now(&self, id: EventId) -> Option<&EventNow> {
        self.event(id).map(|event| &event.now)
    }
    fn seen(&self, id: EventId) -> Option<&EventSeen> {
        self.event(id).map(|event| &event.seen)
    }
    fn bodies_on(&self, stretch: Rect) -> Vec<EventId> {
        self.events
            .iter()
            .filter(|event| {
                event.now.phase != EventPhase::Gone
                    && event
                        .now
                        .solid_box
                        .is_some_and(|solid| stretch.intersects(solid))
            })
            .map(|event| event.now.id)
            .collect()
    }
    fn loudest_at(&self, id: EventId, place: Vec2) -> f64 {
        let asked = (id.seat, place.x.to_bits(), place.y.to_bits());
        self.loudest.get(&asked).copied().unwrap_or_else(|| {
            self.unasked.borrow_mut().get_or_insert(format!(
                "the noise of event {} at {} {}, which the old game did not ask",
                id.seat,
                place.x(),
                place.y()
            ));
            0.0
        })
    }
    fn mean_at(&self, id: EventId, place: Vec2) -> f64 {
        let mean = self.event(id).map_or(0.0, |event| event.mean_over_its_beat);
        self.loudest_at(id, place) * mean
    }
    fn landed(&self, _id: EventId) -> ports::Landed {
        unreachable!("no hint asks")
    }
    fn stance(&self, id: EventId) -> Option<&BodyStance> {
        self.event(id).and_then(|event| event.stance.as_ref())
    }
    fn ends_her_day_at(
        &self,
        _id: EventId,
        _world: &dyn WorldMap,
        _ways: &dyn WayFinder,
        _her: &HerNow,
    ) -> bool {
        unreachable!("no hint asks")
    }
    fn closes_on(&self, _id: EventId, _world: &dyn WorldMap, _her: &HerNow) -> bool {
        unreachable!("no hint asks")
    }
    fn field_reaches(&self, _id: EventId, _at: Vec2) -> bool {
        unreachable!("no hint asks")
    }
    fn would_hold_her(&self, _at: Vec2) -> Option<EventId> {
        unreachable!("no hint asks")
    }
}

/// Keeps the names these need in one place.
pub fn city_now<'a>(map: &'a CityMap, today: &'a facts::Today) -> CityNow<'a> {
    CityNow { map, today }
}

pub fn guard(has_chatted: bool, inspects_her: bool) -> GuardNow {
    GuardNow {
        is_a_boom: false,
        is_raised: false,
        moved_at: 0.0,
        detains_her: false,
        detains_again: false,
        inspects_her,
        is_chatting: false,
        has_chatted,
        is_warning: false,
        is_gone: false,
        detain_distance: 0.0,
        detains_for: 0.0,
        feet: Vec2::ZERO,
    }
}

pub fn shape(is_rect: bool, half_length: f64, radius: f64, half_extents: Vec2) -> GroundShape {
    if is_rect {
        GroundShape::rect(half_extents)
    } else if half_length > 0.0 {
        GroundShape::segment(half_length, radius)
    } else {
        GroundShape::point(radius)
    }
}
