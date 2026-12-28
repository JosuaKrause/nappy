//! What came near, and what she saw and passed: events within reach, barriers, the chalk mark, the trail and the
//! planned events she met.

use super::Walk;
use crate::Book;
use crate::session::whole;
use base::{OrderedMap, OrderedSet, StreetId, Vec2, run_trace, tuning};
use facts::{EventId, PlanId, RoadClosure};

/// A line is written again once the distance has fallen to this share of the one written last.
const CLOSER_FRACTION: f64 = 0.55;
/// Below this there is nothing left to say.
const FLOOR: f64 = 26.0;
const CLOSURE_SIGHT: f64 = 200.0;
const CONTACT_SIGHT: f64 = 130.0;

/// Events whose field reaches her: by number, the distance last written.
#[derive(Clone, Debug, Default)]
pub(super) struct Near(OrderedMap<EventId, f64>);

impl Near {
    pub(super) fn watch(&mut self, book: &mut Book, walk: &Walk<'_>) {
        let mut reaching = Vec::new();
        for event in walk.live() {
            if !walk.field_reaches(event, walk.her.place) {
                continue;
            }
            let distance = walk.distance(event.place);
            reaching.push(event.id);
            if let Some(&last) = self.0.get(&event.id)
                && (distance > last * CLOSER_FRACTION || last <= FLOOR)
            {
                continue;
            }
            self.0.insert(event.id, distance);
            let warning = if event.is.telegraphing {
                " (telegraph)"
            } else {
                ""
            };
            let text = format!(
                "{}{warning} at {}, {}px, {}",
                event.logged_name,
                walk.tile(event.place),
                whole(distance),
                walk.meters()
            );
            book.note("near", &text);
        }
        let gone: Vec<EventId> = self
            .0
            .keys()
            .filter(|id| !reaching.contains(id))
            .copied()
            .collect();
        for id in gone {
            self.0.erase(&id);
        }
    }
}

/// What she saw and where she went. The trail and the met events are for the picture at dusk.
#[derive(Clone, Debug, Default)]
pub(super) struct Sights {
    /// The streets whose barrier has been seen, by their number; the one fenced park of a day has none.
    seen_closures: Vec<Option<StreetId>>,
    last_closure: Option<(String, f64)>,
    has_seen_the_mark: bool,
    trail: Vec<(Vec2, bool)>,
    met: OrderedSet<PlanId>,
}

impl Sights {
    /// The last barrier seen, by name, and when.
    pub(super) fn last_closure(&self) -> Option<(&str, f64)> {
        self.last_closure
            .as_ref()
            .map(|(name, at)| (name.as_str(), *at))
    }

    pub(super) fn watch(&mut self, book: &mut Book, walk: &Walk<'_>) {
        self.closures(book, walk);
        self.contact(book, walk);
        self.walked(walk);
        self.meet(walk);
    }

    /// Where she went, a point for each tile's length, with whether she ran there.
    pub(super) fn trail(&self) -> &[(Vec2, bool)] {
        &self.trail
    }

    /// The planned events she came near.
    pub(super) fn met(&self) -> &OrderedSet<PlanId> {
        &self.met
    }

    fn closures(&mut self, book: &mut Book, walk: &Walk<'_>) {
        let (Some(city), Some(streets)) = (walk.city, walk.streets) else {
            return;
        };
        let here = walk.her.place;
        for closure in streets.closures() {
            let street = closure.street_key();
            if self.seen_closures.contains(&street) {
                continue;
            }
            let mouths = closure.mouth_centers(city.map);
            if !mouths.iter().any(|m| m.distance_to(here) <= CLOSURE_SIGHT) {
                continue;
            }
            let name = RoadClosure::display_name(closure.kind()).to_ascii_lowercase();
            let on = closure.street_words();
            let text = format!("saw the {name} on {on} from {}", walk.tile(here));
            book.note("closure", &text);
            self.seen_closures.push(street);
            self.last_closure = Some((name, book.clock()));
        }
    }

    fn contact(&mut self, book: &mut Book, walk: &Walk<'_>) {
        let Some(at) = walk.contact else { return };
        let distance = at.distance_to(walk.her.place);
        if self.has_seen_the_mark || distance > CONTACT_SIGHT {
            return;
        }
        self.has_seen_the_mark = true;
        let tile = run_trace::tile(walk.world.world_to_tile(at));
        let text = format!(
            "walked within {}px of the chalk mark at {tile}",
            whole(distance)
        );
        book.note("contact", &text);
    }

    /// The trail, a point for each tile's length of ground covered; none in the building, which has no picture.
    fn walked(&mut self, walk: &Walk<'_>) {
        if walk.city.is_none() {
            return;
        }
        let here = walk.her.place;
        let step = tuning::TILE_SIZE as f64;
        if self
            .trail
            .last()
            .is_none_or(|(last, _)| here.distance_to(*last) >= step)
        {
            self.trail.push((here, walk.her.run_excess > 0.0));
        }
    }

    /// The planned events whose field she came into; one met stays met.
    fn meet(&mut self, walk: &Walk<'_>) {
        let (Some(_), Some(plans), Some((events, _))) = (walk.city, walk.plans, walk.events) else {
            return;
        };
        for &id in plans.ids() {
            if self.met.has(&id) || !plans.plan(id).is_placed() {
                continue;
            }
            let live = events.of_plan(id);
            if live.is_some_and(|event| events.field_reaches(event, walk.her.place)) {
                self.met.insert(id);
            }
        }
    }
}
