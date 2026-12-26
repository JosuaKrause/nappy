//! The day's walls and doors between the city's regions, and the state of a checkpoint's boom.
//!
//! **Cut from the old `region_planner.gd`.** Which region each junction is in is laid while the city is made
//! (`CityDraft::record_junction_regions()`), and the questions of the regions are the map's (`CityMap::ground_region_of()`,
//! `boundary_segments()`, `home_region()`, `region_has_calm()`). This is what a *day* makes of them. The bodies here are
//! as dawn stood them; while she walks, the same bodies are asked for in the `DayPlan`, which holds them too.
//!
//! Replaces `src/routes/region_plan.gd`, `src/routes/gate_state.gd`.

use crate::below::*;

/// One region growth's result for a day: which boundary crossings are wall today and which are doors, plus the
/// bodies the wall and the doors stand as. Built by `RegionPlanner.plan_day()` (and a scene recipe's authored
/// checkpoint through `RegionPlanner.stand_door()`), which add to it through the `add_*` methods; every other class
/// asks it through the readers.
#[derive(Clone, Debug, Default)]
pub struct RegionPlan {
    /// Boundary segments that are wall today: the whole day if before `Tuning.REGION_WALL_FIRST_DAY`, since nothing
    /// is drawn before then.
    walls: Vec<Segment>,
    /// Boundary segments the day's tree crosses: a hut on each sidewalk and a gate over the road, from
    /// `Tuning.REGION_WALL_FIRST_DAY`.
    doors: Vec<Segment>,
    /// Through-alley rects that are crossings (`RegionPlanner.ground_region_of` differs at their two mouths), each
    /// of them wall on every day the wall stands, since no route goes through an alley (`RouteTree`), both mouths
    /// walled: the alley equivalent of `_walls`.
    alley_walls: Vec<CellRect>,
    /// The wall's own bodies, as `EventPlan`: hard seals of the roadblock row, one tile deep at a boundary
    /// segment's mouth or an alley's two mouths.
    wall_bodies: Vec<EventPlan>,
    /// The door structure's own bodies: two `checkpoint_hut`s and a `checkpoint_gate` at every street door's mouth.
    door_bodies: Vec<EventPlan>,
    /// One `GateState` per street door, in the same order as `_doors`: `Crowd` reads this to know where today's
    /// gates are and to raise and lower them; the `checkpoint_gate` `EventPlan` at the same crossing carries the
    /// identical object.
    gates: Gates,
    /// Where the traffic lights stand that a wall of today stands over, which are not seen today.
    lights_down: Vec<Vec2>,
}

impl RegionPlan {
    /// A day with no wall and no door, to be filled.
    pub fn new() -> Self {
        Self::default()
    }

    /// The boundary segments that are wall today.
    pub fn wall_segments(&self) -> &[Segment] {
        &self.walls
    }

    /// The boundary segments the day's tree crosses, each a door.
    pub fn door_segments(&self) -> &[Segment] {
        &self.doors
    }

    /// The crossing alleys' rects that are wall today.
    pub fn walled_alleys(&self) -> &[CellRect] {
        &self.alley_walls
    }

    /// The plans the wall's bodies stand as.
    pub fn wall_plans(&self) -> &[EventPlan] {
        &self.wall_bodies
    }

    /// The plans the doors' bodies stand as.
    pub fn door_plans(&self) -> &[EventPlan] {
        &self.door_bodies
    }

    /// Where the traffic lights taken down for the day stand.
    pub fn lights_taken_down(&self) -> &[Vec2] {
        &self.lights_down
    }

    /// The gates of today's street doors, in the order of `door_segments()`.
    pub fn gates(&self) -> &Gates {
        &self.gates
    }

    /// Records `segment` as wall today.
    pub fn add_wall(&mut self, segment: Segment) {
        self.walls.push(segment);
    }

    /// Records `segment` as a door today.
    pub fn add_door(&mut self, segment: Segment) {
        self.doors.push(segment);
    }

    /// Records a crossing alley's `rect` as wall today.
    pub fn add_walled_alley(&mut self, rect: CellRect) {
        self.alley_walls.push(rect);
    }

    /// Takes the traffic lights standing at `places` down for the day.
    pub fn take_down_lights(&mut self, places: &[Vec2]) {
        self.lights_down.extend_from_slice(places);
    }

    /// Adds the plan one wall body stands as.
    pub fn add_wall_plan(&mut self, body: EventPlan) {
        self.wall_bodies.push(body);
    }

    /// Adds the plans a wall stands as.
    pub fn add_wall_plans(&mut self, bodies: Vec<EventPlan>) {
        self.wall_bodies.extend(bodies);
    }

    /// Adds the plan one door body stands as.
    pub fn add_door_plan(&mut self, body: EventPlan) {
        self.door_bodies.push(body);
    }

    /// Adds the gate of the street door just recorded.
    pub fn add_gate(&mut self, gate: GateState) -> GateId {
        self.gates.add(gate)
    }
}

/// The shared state of one checkpoint gate: its own ground point, whether the boom is up right now and whether it
/// ever lowers for the cars.
#[derive(Clone, Debug, PartialEq)]
pub struct GateState {
    /// The gate's own ground point, in world space: the position its `checkpoint_gate` instance stands at.
    position: Vec2,
    /// Whether the boom is up.
    raised: bool,
    /// Seconds the car at the front of this gate's queue has been held at the stop line, `Crowd`'s own clock for
    /// `Crowd.GATE_STOP_SECONDS`, reset the moment nobody is held here.
    stopped_for: f64,
    /// Whether the boom lowers for the cars, so the crowd holds one at its stop line until it rises.
    holds_cars: bool,
}

impl GateState {
    /// `holds_cars` is false for a gate whose boom stays up for the traffic (the main road's), which starts it
    /// raised: nobody ever lowers it.
    /// The old default of `at`: `Vector2.ZERO`.
    /// The old default of `holds_cars`: `true`.
    pub fn new(at: Vec2, holds_cars: bool) -> Self {
        Self {
            position: at,
            raised: !holds_cars,
            stopped_for: 0.0,
            holds_cars,
        }
    }

    /// Whether the crowd holds a car here until the boom rises: true for every door's gate but the main road's,
    /// whose traffic is never held (`RegionPlanner`'s class doc, "The main road is never walled"). Decided once, by
    /// the planner that stands the door, so the crowd asks the gate rather than working out again which street it
    /// stands on.
    pub fn holds_cars(&self) -> bool {
        self.holds_cars
    }

    /// Where the gate stands, in world space: what `Crowd` measures a car's and her distance from.
    pub fn ground_point(&self) -> Vec2 {
        self.position
    }

    /// Whether the boom's arm is up right now.
    pub fn is_boom_up(&self) -> bool {
        self.raised
    }

    /// Raises or lowers the boom. `Crowd._stop_for_gates()` is the only caller; the instance only asks
    /// `is_boom_up()`, once a frame, to choose which of the four boom textures to draw.
    pub fn set_boom_up(&mut self, up: bool) {
        self.raised = up;
    }

    /// How long the car at the front of this gate's queue has been held at the stop line, in seconds.
    pub fn held_for(&self) -> f64 {
        self.stopped_for
    }

    /// Counts `seconds` more of the car at the front being held at the stop line.
    pub fn hold_for(&mut self, seconds: f64) {
        self.stopped_for += seconds;
    }

    /// Forgets the hold: nobody is held at this gate's stop line.
    pub fn release_hold(&mut self) {
        self.stopped_for = 0.0;
    }
}

#[cfg(test)]
mod tests;
