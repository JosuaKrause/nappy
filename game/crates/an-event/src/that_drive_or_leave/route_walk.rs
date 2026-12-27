//! Following a route or pacing a beat, and what a car's route needs beside: its berth, its back and the way it drives.
//!
//! Replaces `src/events/simulation/behaviours/event_route_walk.gd` and the door of `src/events/simulation/way_in.gd`.

use super::car_berth::CarBerth;
use super::departure::holds_tile;
use super::door_queue::DoorQueue;
use super::trailing_back::TrailingBack;
use base::floats::{fmod, maxf};
use base::{Json, TileType, Vec2, VehicleFootprint, tuning};
use facts::{DrivenWay, GateId, WorldMap};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Aside, Begin, DoorIn, EventCore, EventPhase,
    EventState, GoesOnBy, GroundAndPlans, HerNow, LegAsk, WhatStands, mover_for,
};

/// How many times a figure going to a door is given a way again at most.
const REROUTES: u32 = 8;

#[derive(Default)]
pub(super) struct RouteWalk {
    /// The door it goes in at, its place in a hut's line on the way, and the point in the doorway it is stepping to once
    /// it has come there.
    door: Option<DoorIn>,
    queue: DoorQueue,
    into_the_doorway: Option<Vec2>,
    reroutes: u32,
    goes_on_by: GoesOnBy,
    /// A car at its real size keeps over for her; a long one's back follows its middle. The driving sets both.
    berth: Option<CarBerth>,
    back: Option<TrailingBack>,
}

/// Whether the walk goes in this step, by where the row's kit put it: before the pursuit while it waits, after the
/// investigation while the car does not stand for her, after the run from a notice once it neither waits nor holds still.
fn goes(core: &dyn EventCore) -> bool {
    let row = core.row();
    if core.walks().len() <= 1 {
        return false;
    }
    if row.pursues() {
        core.is_waiting()
    } else if row.investigates() {
        !core.says(AbilityAsk::StandsForHer)
    } else if row.is_set_off_by_a_place() {
        true
    } else if row.waits_for_her() {
        !core.is_waiting() && !core.is_telegraphing_still()
    } else {
        !core.is_telegraphing_still() && !core.has_parked()
    }
}

impl RouteWalk {
    pub fn berth(&self) -> Option<CarBerth> {
        self.berth
    }
    pub fn berth_mut(&mut self) -> Option<&mut CarBerth> {
        self.berth.as_mut()
    }
    /// It goes past her at the curb as this berth says.
    pub fn keep_over_by(&mut self, berth: CarBerth) {
        self.berth = Some(berth);
    }
    pub fn pull_its_back_by(&mut self, back: TrailingBack) {
        self.back = Some(back);
    }

    /// The length of the whole route, in px.
    pub fn length(core: &dyn EventState) -> f64 {
        let mut total = 0.0;
        for leg in core.walks().windows(2) {
            total += leg[1].distance_to(leg[0]);
        }
        total
    }

    /// Where its route is beside it: where it is, for all but a car that keeps over.
    fn on_its_route(&self, core: &dyn EventCore) -> Vec2 {
        self.berth
            .map_or(core.place(), |berth| core.place() - berth.beside())
    }

    /// Walks `delta` seconds of its route at its route's speed.
    pub fn advance(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) {
        if self.steps_into_the_doorway(core, delta) {
            return;
        }
        if core
            .step_aside(Aside::StepsBack { delta }, around)
            .is_some()
        {
            return;
        }
        if self.door.is_some() && self.queue.holds_still(core, around, delta) {
            return;
        }
        let Some((target, is_the_end)) = self.cover_and_aim(core, delta) else {
            return;
        };
        if is_the_end
            && !core.row().paces_a_beat()
            && core.step_aside(Aside::GoesBackTo(target), around).is_some()
        {
            return;
        }
        if !self.keep_to(core, around, target, delta) || !is_the_end {
            return;
        }
        if core.row().paces_a_beat() {
            return;
        }
        if self.has_come_to_the_door(core, &around.on) || self.goes_on(core, around) {
            return;
        }
        core.end_its_route(&mut around.on);
    }

    /// Covers the step's way and answers the place of the route it has reached, and whether that is its end.
    fn cover_and_aim(&mut self, core: &mut dyn EventCore, delta: f64) -> Option<(Vec2, bool)> {
        let speed = core.row().speed();
        let walked = match &mut self.berth {
            Some(berth) => berth.pace(speed, delta) * delta,
            None => speed * delta,
        };
        core.cover(walked);
        if let Some(berth) = &mut self.berth {
            berth.drives(walked);
        }
        let mut remaining = core.travelled();
        // A beat is folded back and forth over the route, so its end is never reached and streaming it out and back
        // resumes it in the middle of the beat.
        let mut back = false;
        if core.row().paces_a_beat() {
            let beat = Self::length(core);
            if beat <= 0.0 {
                return None;
            }
            let cycle = fmod(core.travelled(), beat * 2.0);
            back = cycle > beat;
            remaining = if back { beat * 2.0 - cycle } else { cycle };
        }
        let mut aim = None;
        let path = core.walks();
        for i in 1..path.len() {
            let segment = path[i] - path[i - 1];
            let segment_length = segment.length();
            if remaining <= segment_length {
                let mut heading = match &mut self.back {
                    Some(pulled) => pulled.facing(path, i, remaining),
                    None => segment.normalized(),
                };
                // It faces the way it is walking.
                if back {
                    heading = -heading;
                }
                aim = Some((heading, path[i - 1] + segment.normalized() * remaining));
                break;
            }
            remaining -= segment_length;
        }
        match aim {
            Some((heading, place)) => {
                core.turn_to(heading);
                Some((place, false))
            }
            None => path.last().map(|&last| (last, true)),
        }
    }

    /// Moves it to the place its route has reached, as far beside it as it keeps over or has stepped aside; whether it got
    /// there. Where something solid put down since stands in the way, one that paces holds and any other is given a way
    /// again or has come to the end of its route.
    fn keep_to(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        mut on_the_route: Vec2,
        delta: f64,
    ) -> bool {
        if let Some(berth) = &mut self.berth {
            berth.faces(core.heading());
            on_the_route += berth.beside();
        }
        let Some(beside) = core.step_aside(
            Aside::Beside {
                on_its_way: on_the_route,
                delta,
            },
            around,
        ) else {
            return false;
        };
        if beside != on_the_route {
            core.arrive_at(beside);
            return true;
        }
        self.move_to(core, &mut around.on, on_the_route)
    }

    fn move_to(
        &mut self,
        core: &mut dyn EventCore,
        on: &mut GroundAndPlans<'_>,
        place: Vec2,
    ) -> bool {
        let world: &dyn WorldMap = &*on.ground;
        let reached = on
            .ways
            .move_to(world, core.place(), place, mover_for(core.row()));
        core.arrive_at(reached);
        if reached == place {
            return true;
        }
        if !core.row().paces_a_beat() && !self.is_given_a_way_again(core, on) {
            core.end_its_route(on);
        }
        false
    }

    /// Whether a figure stopped on its way is given another from where it stands: only one that goes to a door, and no
    /// more than [`REROUTES`] times.
    fn is_given_a_way_again(&mut self, core: &mut dyn EventCore, on: &GroundAndPlans<'_>) -> bool {
        let Some(door) = self.door else {
            return false;
        };
        if self.reroutes >= REROUTES {
            return false;
        }
        self.reroutes += 1;
        let asked = ports::PathAsk {
            from: core.place(),
            to: door.door,
            mover: mover_for(core.row()),
            avoid: base::CellRect::default(),
            inner: base::CellRect::default(),
            near: 0.0,
        };
        let world: &dyn WorldMap = &*on.ground;
        let mut way = on.ways.path(world, &asked);
        if way.is_empty() {
            return false;
        }
        way.insert(0, core.place());
        core.walk_anew(way);
        true
    }

    /// Whether its route has ended on the ground in front of its door: it starts to step into the doorway, or is gone at
    /// once for a door with no step.
    fn has_come_to_the_door(&mut self, core: &mut dyn EventCore, on: &GroundAndPlans<'_>) -> bool {
        if self.door.is_none() {
            return false;
        }
        let Some(city) = on.ground.city() else {
            return false;
        };
        let world: &dyn WorldMap = &*on.ground;
        let tile = world.world_to_tile(core.place());
        if !city.map.has_power_station() || !holds_tile(city.map.power_station_door_tiles(), tile) {
            return false;
        }
        let into = [
            base::Cell::RIGHT,
            base::Cell::DOWN,
            base::Cell::LEFT,
            base::Cell::UP,
        ]
        .into_iter()
        .find(|&step| {
            world.in_bounds(tile + step) && city.tile_at(tile + step) == TileType::Building
        });
        match into {
            Some(step) => {
                let toward = Vec2::new(f64::from(step.x), f64::from(step.y));
                let size = world.grid().size_of(tile);
                self.into_the_doorway = Some(world.tile_to_world(tile) + toward * size * 0.5);
            }
            None => core.go_to(EventPhase::Gone),
        }
        true
    }

    /// One step into the doorway, by hand since the door's own tile is not ground it walks on.
    fn steps_into_the_doorway(&mut self, core: &mut dyn EventCore, delta: f64) -> bool {
        let Some(into) = self.into_the_doorway else {
            return false;
        };
        let step = core.row().speed() * delta;
        let here = core.place();
        core.turn_to((into - here).normalized());
        core.cover(step);
        let next = here.move_toward(into, step);
        core.arrive_at(next);
        if next == into {
            core.go_to(EventPhase::Gone);
        }
        true
    }

    /// Whether it was given a further leg at the end of its route: only where its route is worked out as it goes, and
    /// only while she could be watching it.
    fn goes_on(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>) -> bool {
        if self.goes_on_by == GoesOnBy::ItsRouteAlone {
            return false;
        }
        let Some(her) = around.her.map(|her| her.place) else {
            return false;
        };
        if core.place().distance_to(her) > tuning::OUT_OF_SIGHT {
            return false;
        }
        let asked = LegAsk {
            row: core.row().clone(),
            rule: self.goes_on_by,
            at: self.on_its_route(core),
            heading: core.heading(),
            her,
        };
        let stands = WhatStands {
            world: &*around.on.ground,
            plans: &*around.on.plans,
        };
        let leg = around.legs.next_leg(stands, around.may_go_on, &asked);
        if leg.len() < 2 {
            return false;
        }
        core.walk_on(leg);
        true
    }

    /// The way it will drive from `at`, where it is, for whoever asks what is on it: what is left of its route, its
    /// corners with it, up to `sees` px, and straight on past the end of a route it does not stop at. It turns onto a
    /// street where the route comes along one that crosses the last it went along, until `leaves_after` px down it.
    pub fn its_way(
        &mut self,
        core: &dyn EventState,
        vehicle: &VehicleFootprint,
        at: Vec2,
        sees: f64,
        leaves_after: f64,
    ) -> DrivenWay {
        let mut way = DrivenWay::new(vehicle);
        let mut points = core.walks().to_vec();
        let mut left = core.travelled();
        if core.row().paces_a_beat() {
            left = fmod(left, maxf(1.0, Self::length(core) * 2.0));
            for i in (0..points.len().saturating_sub(1)).rev() {
                points.push(points[i]);
            }
        }
        let mut was = Vec2::ZERO;
        let mut heading = core.heading();
        let mut from = self.berth.map_or(at, |berth| at - berth.beside());
        let mut swings_on = 0.0;
        for i in 1..points.len() {
            let leg = points[i - 1].distance_to(points[i]);
            if leg <= 0.0 {
                continue;
            }
            let along = points[i - 1].direction_to(points[i]);
            if maxf(along.x().abs(), along.y().abs()) > 0.99 {
                if was != Vec2::ZERO && along.dot(was).abs() < 0.5 && left <= leaves_after {
                    way.turns_onto(along.y().abs() > along.x().abs());
                }
                was = along;
            }
            if left < leg {
                heading = along;
                let is_straight = self
                    .back
                    .as_mut()
                    .is_none_or(|back| back.is_straight(&points, i, maxf(left, 0.0)));
                if is_straight {
                    self.lay(&mut way, from, heading, leg - maxf(left, 0.0));
                } else {
                    swings_on = self.lay_a_swing(&mut way, &points, i, maxf(left, 0.0), swings_on);
                }
                from = points[i];
                if way.length() >= sees {
                    return way;
                }
            }
            left -= leg;
        }
        let rest = if core.row().parks_where_it_arrives() {
            0.0
        } else {
            sees - way.length()
        };
        self.lay(&mut way, from, heading, rest);
        way
    }

    /// Lays the rest of the piece that ends at `points[piece]`, `on` px along it, as places it goes through, facing off
    /// its way at each. The first is `first` px further on; the answer is how far into the next piece the next one is.
    fn lay_a_swing(
        &mut self,
        way: &mut DrivenWay,
        points: &[Vec2],
        piece: usize,
        on: f64,
        first: f64,
    ) -> f64 {
        let leg = points[piece - 1].distance_to(points[piece]);
        let along = points[piece - 1].direction_to(points[piece]);
        let mut here = on + first;
        while here < leg {
            if let Some(back) = &mut self.back {
                way.passes(
                    points[piece - 1] + along * here,
                    back.facing(points, piece, here),
                );
            }
            here += DrivenWay::PLACES_EVERY;
        }
        here - leg
    }

    fn lay(&self, way: &mut DrivenWay, from: Vec2, heading: Vec2, length: f64) {
        match &self.berth {
            None => way.goes_straight(from, heading, length),
            Some(berth) => berth.lay(way, from, heading, length),
        }
    }

    /// What it hears from the others: the door it goes in at, how it goes on, a walk given it.
    pub fn hears(&mut self, what: &Begin, core: &mut dyn EventCore) -> bool {
        match what {
            Begin::GoingIn(door) => self.door = Some(*door),
            Begin::GoingOnBy(rule) => self.goes_on_by = *rule,
            Begin::ItsWalk(points) => core.walk_anew(points.clone()),
            Begin::TheChase { .. }
            | Begin::TheGuardsChase
            | Begin::Leaving { .. }
            | Begin::LettingGo
            | Begin::TheFarGuardGoes
            | Begin::StandingAsTheBarrier
            | Begin::WalkingBack
            | Begin::StandingForHer(_)
            | Begin::BackAtTheBarrier
            | Begin::TheChat
            | Begin::LeavingACompletedTask
            | Begin::FacingHerFirst(_)
            | Begin::NoLongerLeaving
            | Begin::LettingOut(_)
            | Begin::ComingOutOf(_)
            | Begin::ForgettingHerRun => return false,
        }
        true
    }

    /// Its turn, where its place in the row's kit has it walk.
    pub fn take_its_turn(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) {
        if goes(core) {
            self.advance(core, around, delta);
        }
    }

    /// The event was given back how far it had come: it is set there on its route, as by an advance of no time.
    pub fn set_on_its_route(&mut self, core: &mut dyn EventCore, on: &mut GroundAndPlans<'_>) {
        if core.walks().len() <= 1 {
            return;
        }
        let Some((mut place, is_the_end)) = self.cover_and_aim(core, 0.0) else {
            return;
        };
        if let Some(berth) = &mut self.berth {
            berth.faces(core.heading());
            place += berth.beside();
        }
        if self.move_to(core, on, place) && is_the_end && !core.row().paces_a_beat() {
            core.end_its_route(on);
        }
    }

    pub fn leave_the_world(&self) -> Option<GateId> {
        self.queue.hut()
    }
}

impl Ability for RouteWalk {
    fn kind(&self) -> AbilityKind {
        AbilityKind::RouteWalk
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64) {
        self.take_its_turn(core, around, delta);
    }
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        _her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
    ) -> bool {
        self.hears(what, core)
    }
    fn stand_on_its_route(&mut self, core: &mut dyn EventCore, on: &mut GroundAndPlans<'_>) {
        self.set_on_its_route(core, on);
    }
    fn leave_the_world(&mut self) -> Option<GateId> {
        RouteWalk::leave_the_world(self)
    }
    fn save(&self, _core: &dyn EventState) -> Option<Json> {
        None
    }
}

#[cfg(test)]
mod tests;
