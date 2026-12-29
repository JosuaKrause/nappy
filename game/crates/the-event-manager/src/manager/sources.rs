//! The live events as one set of things that charge the baby. Replaces `src/events/simulation/event_sources.gd`.
//!
//! Two rules are the events' own. **Inside a hut that looks her over its toll is all that charges her**, and **the barriers
//! of one boundary charge as the strongest of them alone**, since two that stand side by side would else count twice.

use super::living::Living;
use super::source;
use base::Vec2;
use facts::{EventId, WorldMap};
use ports::{
    AllThatLands, ExcitementSources, HerNow, Landed, LiveEvent, LiveEvents, SourceId, Told,
};
use rows::EventDef;
use std::rc::Rc;

impl Living {
    fn of(&self, source: SourceId) -> Option<&dyn LiveEvent> {
        match source {
            SourceId::Event(id) => self.live.get(id).map(|event| &**event),
            SourceId::Crowd(_) | SourceId::Bump(_) => None,
        }
    }

    /// What one event would give at `at` if it were alone, whichever other outranks it: for whoever writes a step down.
    pub fn gives_alone(&self, id: EventId, world: &dyn WorldMap, at: Vec2) -> f64 {
        let event = self.live.get(id);
        event.map_or(0.0, |event| event.gives_at(world, at, 0.0))
    }

    fn event_of(source: SourceId) -> Option<EventId> {
        match source {
            SourceId::Event(id) => Some(id),
            SourceId::Crowd(_) | SourceId::Bump(_) => None,
        }
    }
}

impl ExcitementSources for Living {
    fn sources(&self) -> Vec<SourceId> {
        self.all_sources()
    }

    fn sources_at(&self, world: &dyn WorldMap, at: Vec2) -> Vec<(SourceId, f64)> {
        let gives = |id: EventId| self.gives_alone(id, world, at);
        if let Some(door) = self.door_holding_her_at(at) {
            return vec![(source(door), gives(door))];
        }
        self.loud_at(world, at)
    }

    fn loud_at(&self, world: &dyn WorldMap, at: Vec2) -> Vec<(SourceId, f64)> {
        let mut found = Vec::new();
        let mut strongest = None;
        let mut most = 0.0;
        for id in LiveEvents::ids(self) {
            let gives = self.gives_alone(*id, world, at);
            if gives <= 0.0 {
                continue;
            }
            let counts_as_one = self
                .now(*id)
                .is_some_and(|now| now.is.counted_as_one_barrier);
            if !counts_as_one {
                found.push((source(*id), gives));
            } else if gives > most {
                most = gives;
                strongest = Some((source(*id), gives));
            }
        }
        found.extend(strongest);
        found
    }

    fn holds_her_alone(&self, at: Vec2) -> bool {
        self.door_holding_her_at(at).is_some()
    }

    fn take_what_landed(&mut self, source: SourceId, points: f64, told: &mut Vec<Told>) {
        if let Some(id) = Self::event_of(source) {
            self.landed_on_her(id, points, told);
        }
    }

    fn expected_impact(
        &self,
        source: SourceId,
        world: &dyn WorldMap,
        at: Vec2,
        lands: Option<&AllThatLands>,
    ) -> f64 {
        self.of(source)
            .map_or(0.0, |event| ports::expected_impact(event, at, lands, world))
    }

    fn landed(&self, source: SourceId) -> Landed {
        self.of(source)
            .map_or(Landed::default(), |event| event.landed())
    }

    fn is_outranked(&self, source: SourceId) -> bool {
        Self::event_of(source).is_some_and(|id| self.outranked.contains(&id))
    }

    fn add_what_it_will_give(
        &self,
        source: SourceId,
        world: &dyn WorldMap,
        her: &HerNow,
        series: &mut [f64],
    ) {
        if self.is_outranked(source) {
            return;
        }
        if let Some(event) = self.of(source) {
            ports::add_what_it_will_give(event, her, world, series);
        }
    }

    fn will_be_lethal(&self, source: SourceId, world: &dyn WorldMap, her: &HerNow) -> bool {
        self.of(source)
            .is_some_and(|event| event.will_strike(world, her))
    }

    fn row_of(&self, source: SourceId) -> Option<Rc<EventDef>> {
        self.of(source).map(|event| Rc::clone(&event.now().row))
    }
}
