//! What came near, and what she saw: events within reach, barriers and the chalk mark.

use super::Walk;
use crate::Book;
use crate::session::whole;
use base::{Cell, OrderedMap, StreetId, run_trace};
use facts::{Closed, EventId, RoadClosure};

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

/// A barrier as it is told from the day's others: a closed street, or one side of a shut park, each of which is seen
/// for itself.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Barrier {
    Street(StreetId),
    /// Where its strip begins, and whether it runs across: two sides of a park begin in the same corner.
    SideOfAPark(Cell, bool),
}

impl Barrier {
    fn of(closure: &RoadClosure) -> Self {
        match closure.closed() {
            Closed::Street(street) => Self::Street(street.key()),
            Closed::Park(side) => Self::SideOfAPark(side.strip.position, side.outward.y != 0),
        }
    }
}

/// What she saw that is written once.
#[derive(Clone, Debug, Default)]
pub(super) struct Sights {
    seen_closures: Vec<Barrier>,
    has_seen_the_mark: bool,
}

impl Sights {
    pub(super) fn watch(&mut self, book: &mut Book, walk: &Walk<'_>) {
        self.closures(book, walk);
        self.contact(book, walk);
    }

    fn closures(&mut self, book: &mut Book, walk: &Walk<'_>) {
        let (Some(city), Some(streets)) = (walk.city, walk.streets) else {
            return;
        };
        let here = walk.her.place;
        for closure in streets.closures() {
            let barrier = Barrier::of(closure);
            if self.seen_closures.contains(&barrier) {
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
            self.seen_closures.push(barrier);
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
}
