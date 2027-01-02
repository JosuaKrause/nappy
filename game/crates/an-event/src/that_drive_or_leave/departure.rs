//! Going away: an event that is over walks, drives or flies until she could not be watching, and is gone.
//!
//! **There is one end for whoever leaves: out of her sight** ([`rows::EventDef::out_of_sight_beyond`]), however long it
//! takes. One that finds no way stands where it is, over and harmless, until she has gone that far from it.
//!
//! Replaces `src/events/simulation/behaviours/event_departure.gd`.

use crate::the_event::moved_by;
use base::{Cell, CellRect, Json, OrderedMap, StreetKind, Vec2, tuning};
use facts::{WorldMap, makes_ground};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, EventCore, EventNow, EventPhase,
    EventSeen, EventState, GoesOnBy, GroundAndPlans, HerNow, LOOKS_ROUND_AFTER, LegAsk, WhatStands,
    mover_for,
};

/// The most it may spend on the way out while she is nobody's and so there is no sight to be out of.
const LEAVING_GIVES_UP: f64 = 6.0;
/// The most legs one step's walk asks for.
const LEGS_IN_A_STEP: i32 = 2;

#[derive(Default)]
pub(super) struct Departure {
    /// It has something to save.
    begun: bool,
    /// It was told to go since it came into the world: a word to go that names no way is then the second of one
    /// leaving, the way chosen for it. **Never saved**: one that comes back is told to go anew.
    told_to_go: bool,
    leaving_for: f64,
    /// How long, walking straight on, something solid has kept it from making ground.
    stood_for: f64,
    stands_for: f64,
    /// The way it was given, each place dropped as it is reached; the way planned on from its end; and ground that one
    /// never enters.
    way: Vec<Vec2>,
    way_on: Vec<Vec2>,
    avoids: CellRect,
    walks_a_way: bool,
    /// 0 for the row's own.
    way_speed: f64,
    goes_on_by: GoesOnBy,
}

fn turn_from(core: &mut dyn EventCore, her: Option<&HerNow>, toward: f64) {
    if let Some(her) = her
        && !core.place().is_equal_approx(her.place)
    {
        core.turn_to((her.place - core.place()).normalized() * toward);
    }
}

/// Whether what goes by the road drives out of the city here: the main road alone goes on past the map, into the tunnel
/// and over the bridge, and the crowd's cars leave by the same two.
fn drives_out_of_the_city(core: &dyn EventCore, world: &dyn WorldMap) -> bool {
    let way = core.heading();
    if !core.row().keeps_to_the_carriageway() || way.y().abs() <= way.x().abs() {
        return false;
    }
    let at = world.world_to_tile(core.place());
    let next = at + Cell::new(0, if way.y() > 0.0 { 1 } else { -1 });
    let is_on_the_main_road =
        || world.is_carriageway(at) && world.street_kind_at(true, at) == StreetKind::Main;
    !world.in_bounds(next) && (!world.in_bounds(at) || is_on_the_main_road())
}

/// The smallest rectangle of tiles that holds them all, empty for none.
fn around_the_tiles(tiles: &[Cell]) -> CellRect {
    let Some(&first) = tiles.first() else {
        return CellRect::default();
    };
    let (mut low, mut high) = (first, first);
    for &tile in tiles {
        low = Cell::new(low.x.min(tile.x), low.y.min(tile.y));
        high = Cell::new(high.x.max(tile.x), high.y.max(tile.y));
    }
    CellRect::at(low, high - low + Cell::ONE)
}

/// Whether the tile lies in the rectangle, its far edges left out.
pub(super) fn holds_tile(rect: CellRect, tile: Cell) -> bool {
    let end = rect.end();
    tile.x >= rect.position.x && tile.y >= rect.position.y && tile.x < end.x && tile.y < end.y
}

impl Departure {
    fn reset(&mut self) {
        let (way, way_on, way_speed, goes_on_by) = (
            std::mem::take(&mut self.way),
            std::mem::take(&mut self.way_on),
            self.way_speed,
            self.goes_on_by,
        );
        *self = Self {
            way,
            way_on,
            way_speed,
            goes_on_by,
            ..Self::default()
        };
    }

    /// Its start, the step its event turns to leaving: on the way it was going where it has a route, else away from her.
    fn begin_to_go(
        &mut self,
        core: &mut dyn EventCore,
        her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) {
        self.begun = true;
        self.told_to_go = true;
        self.leaving_for = 0.0;
        self.stood_for = 0.0;
        let has_a_route = core.row().moves() && core.walks().len() > 1;
        if !has_a_route
            && let Some(her) = her
            && !core.place().is_equal_approx(her.place)
        {
            core.turn_to((core.place() - her.place).normalized());
        }
        if self.goes_on_by != GoesOnBy::ItsRouteAlone {
            self.walks_a_way = true;
            self.way.clear();
            self.way_on.clear();
        }
        if core.says(AbilityAsk::HasLeftItsBody) {
            // He walks off over walkable ground and never through his own band.
            self.walks_a_way = true;
            self.way.clear();
            self.way_on.clear();
            self.avoids = around_the_tiles(&core.tiles_under_the_band());
            core.begin(Begin::TheFarGuardGoes, on);
        }
    }

    fn speed(&self, core: &dyn EventState) -> f64 {
        if self.way_speed > 0.0 {
            self.way_speed
        } else if core.says(AbilityAsk::HasLeftItsBody) {
            core.row().chase_speed()
        } else {
            core.row().departure_speed()
        }
    }

    /// Walks up to `step` px down the given way, or the planned one; what is left of the step once that way is walked.
    /// A way a solid stands across is given up where it stops.
    fn walk_points(
        &mut self,
        core: &mut dyn EventCore,
        around: &AroundAnEvent<'_>,
        planned: bool,
        step: f64,
    ) -> f64 {
        let mover = mover_for(core.row());
        let points = if planned { &self.way_on } else { &self.way };
        let world: &dyn WorldMap = &*around.on.ground;
        let walked = around.ways.walk(world, core.place(), points, step, mover);
        if walked.heading != Vec2::ZERO {
            core.turn_to(walked.heading);
        } else if self.goes_on_by != GoesOnBy::ItsRouteAlone && walked.toward != Vec2::ZERO {
            // A leg's last place is reached exactly and the next leg is asked from the way it faces.
            core.turn_to(walked.toward);
        }
        core.arrive_at(walked.at);
        core.cover(walked.travelled);
        let left = if walked.stopped {
            Vec::new()
        } else {
            walked.left
        };
        if planned {
            self.way_on = left;
        } else {
            self.way = left;
        }
        walked.unwalked
    }

    /// Its step of `by`, or none where it would end on the ground it avoids.
    fn clear_of_the_avoided(
        &self,
        core: &dyn EventCore,
        around: &AroundAnEvent<'_>,
        by: Vec2,
    ) -> Vec2 {
        let world: &dyn WorldMap = &*around.on.ground;
        let from = core.place();
        let to = around.ways.step(world, from, by, mover_for(core.row()));
        let moved = moved_by(from, by, to);
        if holds_tile(self.avoids, world.world_to_tile(from + moved)) {
            Vec2::ZERO
        } else {
            moved
        }
    }

    /// The given way; past its end the legs of one that goes on; where there are none a way planned from where it stands;
    /// and only where none is found straight away from her.
    fn walk_the_way(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        step: f64,
    ) {
        let mut left = self.walk_points(core, around, false, step);
        if left <= 0.0 {
            return;
        }
        let her = around.her.map(|her| her.place);
        if self.goes_on_by != GoesOnBy::ItsRouteAlone && self.way_on.is_empty() {
            // A leg is at least the rest of a junction box, so a step walks two at the most.
            for _leg in 0..LEGS_IN_A_STEP {
                let asked = LegAsk {
                    row: core.row().clone(),
                    // Nothing is asked of the day: what is leaving emits nothing.
                    rule: GoesOnBy::AnyWay,
                    at: core.place(),
                    heading: core.heading(),
                    her: her.unwrap_or(Vec2::new(f64::INFINITY, f64::INFINITY)),
                };
                let stands = WhatStands {
                    world: &*around.on.ground,
                    plans: &*around.on.plans,
                };
                let leg = around.legs.next_leg(stands, around.may_go_on, &asked);
                if leg.len() < 2 {
                    break;
                }
                self.way = leg[1..].to_vec();
                left = self.walk_points(core, around, false, left);
                if left <= 0.0 {
                    return;
                }
            }
        }
        if self.way_on.is_empty()
            && let Some(her) = her
        {
            let world: &dyn WorldMap = &*around.on.ground;
            self.way_on = around.ways.way_out(
                world,
                core.place(),
                her,
                tuning::OUT_OF_SIGHT,
                mover_for(core.row()),
                self.avoids,
            );
        }
        left = self.walk_points(core, around, true, left);
        if left <= 0.0 {
            return;
        }
        let mut away = core.heading();
        if let Some(her) = her
            && !core.place().is_equal_approx(her)
        {
            away = (core.place() - her).normalized();
        }
        let mut moved = self.clear_of_the_avoided(core, around, away * left);
        if moved.is_zero_approx()
            && let Some(her) = her
        {
            // A wall or the city's edge: along it, whichever way takes it farther from her.
            for side in [away.orthogonal(), -away.orthogonal()] {
                let along = self.clear_of_the_avoided(core, around, side * left);
                if !along.is_zero_approx()
                    && (core.place() + along).distance_to(her)
                        > (core.place() + moved).distance_to(her)
                {
                    moved = along;
                }
            }
        }
        if moved.is_zero_approx() {
            return;
        }
        core.turn_to(moved.normalized());
        core.arrive_at(core.place() + moved);
        core.cover(moved.length());
    }
}

fn places(list: &[Vec2]) -> Json {
    Json::List(
        list.iter()
            .map(|at| Json::List(vec![Json::Number(at.x()), Json::Number(at.y())]))
            .collect(),
    )
}
fn places_of(state: &Json, name: &str) -> Vec<Vec2> {
    let part = |place: &Json, at: usize| {
        let parts = place.as_list().and_then(|parts| parts.get(at));
        parts.and_then(Json::as_f64).unwrap_or(0.0)
    };
    state
        .get(name)
        .and_then(Json::as_list)
        .unwrap_or_default()
        .iter()
        .map(|place| Vec2::new(part(place, 0), part(place, 1)))
        .collect()
}
fn number(state: &Json, name: &str) -> f64 {
    state.get(name).and_then(Json::as_f64).unwrap_or(0.0)
}
fn flag(state: &Json, name: &str) -> bool {
    state.get(name).and_then(Json::as_bool).unwrap_or(false)
}

impl Ability for Departure {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Departure
    }
    fn is_stepped(&self) -> bool {
        false
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {}

    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        her: Option<&HerNow>,
        on: &mut GroundAndPlans<'_>,
    ) -> bool {
        match what {
            Begin::Leaving {
                way,
                speed,
                keep_off,
            } => {
                let names_no_way =
                    way.is_empty() && speed.is_none() && *keep_off == CellRect::default();
                // Told so a second time it is given a way with no place in it: it plans one from where it stands.
                if names_no_way && !self.told_to_go {
                    self.begin_to_go(core, her, on);
                } else {
                    self.way_speed = speed.unwrap_or(0.0);
                    self.way.clone_from(way);
                    self.way_on.clear();
                    self.avoids = *keep_off;
                    self.walks_a_way = true;
                    self.begun = true;
                }
            }
            Begin::FacingHerFirst(seconds) => {
                self.stands_for = *seconds;
                turn_from(core, her, 1.0);
            }
            Begin::LeavingACompletedTask => {
                // She is beside it, and it turns away whichever way a beat happened to be walking.
                self.begun = true;
                turn_from(core, her, -1.0);
            }
            Begin::GoingOnBy(rule) => self.goes_on_by = *rule,
            Begin::NoLongerLeaving => self.reset(),
            Begin::TheChase { .. }
            | Begin::TheGuardsChase
            | Begin::ItsWalk(_)
            | Begin::GoingIn(_)
            | Begin::LettingGo
            | Begin::TheFarGuardGoes
            | Begin::StandingAsTheBarrier
            | Begin::WalkingBack
            | Begin::StandingForHer(_)
            | Begin::BackAtTheBarrier
            | Begin::TheChat
            | Begin::LettingOut(_)
            | Begin::ComingOutOf(_)
            | Begin::ForgettingHerRun => return false,
        }
        true
    }

    fn step_leaving(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        delta: f64,
    ) {
        if self.stands_for > 0.0 {
            self.stands_for -= delta;
            let toward = if self.stands_for > 0.0 { 1.0 } else { -1.0 };
            turn_from(core, around.her, toward);
            return;
        }
        self.leaving_for += delta;
        let step = self.speed(core) * delta;
        let her = around.her.map(|her| her.place);
        if self.walks_a_way {
            self.walk_the_way(core, around, step);
        } else if core.says(AbilityAsk::WalksBack) {
            if !core.walk_back(around, step) {
                // He is in at his door, or cut off from it and walks off as anybody does.
                self.walks_a_way = true;
                if core.phase() == EventPhase::Gone {
                    return;
                }
            }
        } else {
            let wanted = core.heading() * step;
            let world: &dyn WorldMap = &*around.on.ground;
            let from = core.place();
            let moved = if drives_out_of_the_city(core, world) {
                wanted
            } else {
                let to = around.ways.step(world, from, wanted, mover_for(core.row()));
                moved_by(from, wanted, to)
            };
            self.stood_for = if makes_ground(moved, step) {
                0.0
            } else {
                self.stood_for + delta
            };
            let is_shut = moved.is_zero_approx() || self.stood_for >= LOOKS_ROUND_AFTER;
            if is_shut && !wanted.is_zero_approx() && her.is_some() {
                self.walks_a_way = true;
                self.way.clear();
                self.way_on.clear();
                self.walk_the_way(core, around, step);
            } else {
                core.arrive_at(from + moved);
                core.cover(if moved == wanted {
                    step
                } else {
                    moved.length()
                });
            }
        }
        let is_out_of_sight = match her {
            Some(her) => core.place().distance_to(her) > core.row().out_of_sight_beyond(),
            None => self.leaving_for >= LEAVING_GIVES_UP,
        };
        if is_out_of_sight {
            if core.says(AbilityAsk::HasLeftItsBody) {
                core.begin(Begin::StandingAsTheBarrier, &mut around.on);
                self.reset();
            } else {
                core.go_to(EventPhase::Gone);
            }
        }
    }

    fn leaves_at(&self, core: &dyn EventState) -> Option<f64> {
        Some(self.speed(core))
    }
    fn says(&self, ask: AbilityAsk) -> bool {
        ask == AbilityAsk::IsFacingHer && self.stands_for > 0.0
    }
    fn shows(&self, now: &mut EventNow, _seen: &mut EventSeen) {
        now.way_left.clone_from(&self.way);
    }

    /// Nothing before it has begun: a departure that never began is never written over.
    fn save(&self, _core: &dyn EventState) -> Option<Json> {
        if !self.begun {
            return None;
        }
        let avoids = [
            self.avoids.position.x,
            self.avoids.position.y,
            self.avoids.size.x,
            self.avoids.size.y,
        ];
        let mut state = OrderedMap::default();
        for (name, value) in [
            ("leaving_for", Json::Number(self.leaving_for)),
            ("way", places(&self.way)),
            ("way_on", places(&self.way_on)),
            (
                "way_avoids",
                Json::List(avoids.iter().map(|&v| Json::Number(v.into())).collect()),
            ),
            ("walks_a_way", Json::Bool(self.walks_a_way)),
            ("way_speed", Json::Number(self.way_speed)),
            ("stands_for", Json::Number(self.stands_for)),
            ("stood_for", Json::Number(self.stood_for)),
        ] {
            state.insert(name.to_owned(), value);
        }
        Some(Json::Record(state))
    }

    fn restore(&mut self, state: &Json, _core: &mut dyn EventCore, _on: &mut GroundAndPlans<'_>) {
        self.begun = true;
        self.stands_for = number(state, "stands_for");
        self.stood_for = number(state, "stood_for");
        self.leaving_for = number(state, "leaving_for");
        self.way = places_of(state, "way");
        self.way_on = places_of(state, "way_on");
        let avoids = state
            .get("way_avoids")
            .and_then(Json::as_list)
            .unwrap_or_default();
        let part = |at: usize| avoids.get(at).and_then(Json::as_f64).unwrap_or(0.0) as i32;
        self.avoids = CellRect::new(part(0), part(1), part(2), part(3));
        self.walks_a_way = flag(state, "walks_a_way");
        self.way_speed = number(state, "way_speed");
    }
}

#[cfg(test)]
mod tests;
