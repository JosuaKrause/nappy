//! The ground an event has covered, as far back as what follows it reaches.
//!
//! Replaces `src/events/simulation/behaviours/event_trail.gd`.

use base::{Json, OrderedMap, Vec2};
use ports::{
    Ability, AbilityKind, AroundAnEvent, EventCore, EventNow, EventSeen, EventState, GroundAndPlans,
};

/// The least ground between two places it keeps, in px.
const LEAST_STEP: f64 = 1.0;

/// The places it stood, so that those behind it take the corner it took and do not swing round it in one picture. It has
/// the last turn of all, so it keeps where each step ends, whatever moved the event.
#[derive(Clone, Debug)]
pub(super) struct Trail {
    /// Twice what the row trails: room to read a little past the last of them.
    keeps: f64,
    places: Vec<Vec2>,
    /// The ground from the oldest place to the newest, in px.
    length: f64,
    covered: f64,
}

impl Trail {
    pub fn of(trails_behind: f64) -> Self {
        Self {
            keeps: trails_behind * 2.0,
            places: Vec::new(),
            length: 0.0,
            covered: 0.0,
        }
    }

    /// A place farther from the last than the ground it keeps begins the trail anew, straight back behind its heading.
    fn keep_where_it_stands(&mut self, core: &dyn EventState) {
        let here = core.place();
        let from_the_last = self.places.last().map(|last| here.distance_to(*last));
        let Some(step) = from_the_last.filter(|step| *step <= self.keeps) else {
            self.places.clear();
            self.places.push(here - core.heading() * self.keeps);
            self.places.push(here);
            self.length = self.keeps;
            return;
        };
        if step < LEAST_STEP {
            return;
        }
        self.places.push(here);
        self.length += step;
        self.covered += step;
        while let [oldest, next, _, ..] = self.places[..] {
            let span = oldest.distance_to(next);
            if self.length - span < self.keeps {
                break;
            }
            self.length -= span;
            self.places.remove(0);
        }
    }
}

impl Ability for Trail {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Trail
    }
    fn step(&mut self, core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {
        self.keep_where_it_stands(&*core);
    }
    fn step_leaving(
        &mut self,
        core: &mut dyn EventCore,
        _around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
        self.keep_where_it_stands(&*core);
    }
    fn trail(&self) -> &[Vec2] {
        &self.places
    }
    fn shows(&self, _now: &mut EventNow, seen: &mut EventSeen) {
        seen.trail.clone_from(&self.places);
        seen.trail_covered = self.covered;
    }
    fn save(&self, _core: &dyn EventState) -> Option<(&'static str, Json)> {
        let places = self
            .places
            .iter()
            .map(|at| Json::List(vec![Json::Number(at.x()), Json::Number(at.y())]));
        let mut state = OrderedMap::default();
        state.insert("places".to_owned(), Json::List(places.collect()));
        state.insert("covered".to_owned(), Json::Number(self.covered));
        Some(("EventTrail", Json::Record(state)))
    }
    fn restore(&mut self, state: &Json, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        let places = state
            .get("places")
            .and_then(Json::as_list)
            .unwrap_or_default();
        self.places = places
            .iter()
            .filter_map(|at| match at.as_list()? {
                [x, y] => Some(Vec2::new(x.as_f64()?, y.as_f64()?)),
                _ => None,
            })
            .collect();
        self.covered = state.get("covered").and_then(Json::as_f64).unwrap_or(0.0);
        self.length = 0.0;
        for pair in self.places.windows(2) {
            self.length += pair[0].distance_to(pair[1]);
        }
    }
}
