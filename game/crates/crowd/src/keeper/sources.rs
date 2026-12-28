//! The crowd as one set of what charges the baby: every body is a source, a walker as much as a honking car, in the order
//! of the list. Replaces `src/crowd/crowd_sources.gd`.

use super::Keeper;
use base::Vec2;
use facts::WorldMap;
use ports::{AllThatLands, CrowdBody, ExcitementSources, Gives, HerNow, Landed, SourceId, Told};
use rows::EventDef;
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// What all these give at `at`, in the list's order: the crowd's figure of the run log's lines.
pub(super) fn given(bodies: &[Box<dyn CrowdBody>], world: &dyn WorldMap, at: Vec2) -> f64 {
    let each = bodies.iter().map(|body| body.gives_at(world, at, 0.0));
    each.filter(|&gives| gives > 0.0)
        .fold(0.0, |sum, gives| sum + gives)
}

impl Keeper {
    /// The body a source of the crowd is, `None` for one that has left the street or belongs to somebody else.
    fn body_of(&self, source: SourceId) -> Option<&dyn CrowdBody> {
        let SourceId::Crowd(id) = source else {
            return None;
        };
        // The sums ask body after body in the list's order, and a walk through the list for each would cost the
        // square of the crowd every picture.
        let next = self.last_asked.get() + 1;
        let is_next = self
            .bodies
            .get(next)
            .is_some_and(|body| body.now().id == id);
        let line = if is_next { next } else { self.find(id)? };
        self.last_asked.set(line);
        Some(&*self.bodies[line])
    }
}

impl ExcitementSources for Keeper {
    fn sources(&self) -> Vec<SourceId> {
        let ids = self.bodies.iter().map(|body| body.now().id);
        ids.map(SourceId::Crowd).collect()
    }
    fn sources_at(&self, world: &dyn WorldMap, at: Vec2) -> Vec<(SourceId, f64)> {
        let given = self.bodies.iter().filter_map(|body| {
            let gives = body.gives_at(world, at, 0.0);
            (gives > 0.0).then(|| (SourceId::Crowd(body.now().id), gives))
        });
        given.collect()
    }
    fn take_what_landed(&mut self, source: SourceId, points: f64, _told: &mut Vec<Told>) {
        let SourceId::Crowd(id) = source else {
            return;
        };
        if let Some(line) = self.find(id) {
            self.bodies[line].take_what_landed(points);
        }
    }
    fn expected_impact(
        &self,
        source: SourceId,
        world: &dyn WorldMap,
        at: Vec2,
        lands: Option<&AllThatLands>,
    ) -> f64 {
        self.body_of(source).map_or(0.0, |body| {
            ports::expected_impact(body as &dyn Gives, at, lands, world)
        })
    }
    fn landed(&self, source: SourceId) -> Landed {
        let body = self.body_of(source);
        body.map_or_else(Landed::default, CrowdBody::landed)
    }
    fn add_what_it_will_give(
        &self,
        source: SourceId,
        world: &dyn WorldMap,
        her: &HerNow,
        series: &mut [f64],
    ) {
        if let Some(body) = self.body_of(source) {
            ports::add_what_it_will_give(body as &dyn Gives, her, world, series);
        }
    }
    fn will_be_lethal(&self, source: SourceId, world: &dyn WorldMap, her: &HerNow) -> bool {
        self.body_of(source)
            .is_some_and(|body| body.strikes(world, &her.ground))
    }
    fn row_of(&self, _source: SourceId) -> Option<Rc<EventDef>> {
        None
    }
}
