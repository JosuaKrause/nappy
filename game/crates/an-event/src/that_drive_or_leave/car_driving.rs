//! A car that drives: its route walk with the driving round it. A body that moves and never into her, standing for her,
//! giving way where the crowd's cars do, and a strike ahead of its nose while it drives.
//!
//! Replaces `src/events/simulation/behaviours/event_car_driving.gd`. It is the check on its event's step: the pose is
//! noted as the step is proposed and checked once the tick has proposed one, and whatever would bring the body into her
//! or turn it onto her is taken back, the end of the route with it. It stops rather than pushes. It saves nothing: it
//! comes into the world standing and decides again in every step.

use super::car_berth::CarBerth;
use super::route_walk::RouteWalk;
use super::trailing_back::TrailingBack;
use base::crowd_numbers::{
    self, CAR_ZEBRA_APPROACH_BRAKE, CAR_ZEBRA_WAIT_RADIUS, CRAWLS_AT, FIGURE_SETBACK,
};
use base::floats::{ceili, maxf, minf, signf};
use base::her_numbers::PRAM_BODY_RADIUS;
use base::{Cell, Json, Vec2, VehicleFootprint, VehicleTouch, tuning, vehicle_touch};
use facts::{CarOnTheRoad, CrowdLanes, DrivenWay, GateId, RoadShare, WorldMap};
use ports::{
    Ability, AbilityAsk, AbilityKind, AroundAnEvent, Begin, BerthAsk, Brakes, EventCore,
    EventPhase, EventState, GroundAndPlans, HerNow, PastHerAnswer,
};
use rows::EventDef;
use std::rc::Rc;

/// How far past the touch its strike reaches ahead of its nose, in seconds of its own travel. It never moves its body
/// into her, so a strike stated over the touch alone could never fire.
const STRIKE_LEAD: f64 = 0.1;
/// How near its body may be moved to her and her pram, in px.
const DRIVEN_CLEARANCE: f64 = 0.5;
/// How long before its turn a long vehicle is to be on its lane's line again, in px.
const BACK_ON_ITS_LINE_WITHIN: f64 = 72.0;

/// What is noted as the step is proposed, to check the proposal against and to put back.
#[derive(Clone, Copy)]
struct Noted {
    heading_was: Vec2,
    travelled: f64,
    stride: f64,
    was: f64,
    line: f64,
    asked_at: Vec2,
    left: f64,
    warning: f64,
    known: bool,
    ahead_before: bool,
    was_leaving: bool,
    berth: Option<CarBerth>,
}

impl Default for Noted {
    fn default() -> Self {
        Self {
            heading_was: Vec2::ZERO,
            travelled: 0.0,
            stride: 0.0,
            was: f64::INFINITY,
            line: f64::INFINITY,
            asked_at: Vec2::ZERO,
            left: f64::INFINITY,
            warning: 0.0,
            known: false,
            ahead_before: false,
            was_leaving: false,
            berth: None,
        }
    }
}

pub(super) struct CarDriving {
    walk: RouteWalk,
    /// Whether its last step's movement was taken back, or she is still in its lane within its warning. **It is made
    /// standing**, so it drives off only once she is out of its way.
    standing: bool,
    noted: Noted,
    past_her: PastHerAnswer,
    room_behind_a_car: f64,
    /// How far ahead a car that stood for its men goes on standing while she is in its lane, 0 for every other.
    stands_for_her_within: f64,
    ground: Option<VehicleFootprint>,
    touch: Option<VehicleTouch>,
    /// Whether it turns as a long vehicle does, and keeps behind the crowd's cars and takes a junction whole; told by
    /// the ground in its first step.
    is_long: bool,
}

/// `seconds` of its travel cut to the `left` px of a route it stops at.
fn short_of_its_stop(row: &EventDef, seconds: f64, left: f64) -> f64 {
    if left == f64::INFINITY || row.speed() <= 0.0 {
        seconds
    } else {
        minf(seconds, left / row.speed())
    }
}

/// How long before the touch it warns somebody at `her`, in seconds of its travel: the horn of the road she stands on,
/// and the lead its strike has over the touch.
fn warns_for(world: &dyn WorldMap, her: Vec2) -> f64 {
    STRIKE_LEAD + tuning::car_horn_time(world.road_px_at(world.world_to_tile(her)))
}

fn is_vertical(heading: Vec2) -> bool {
    heading.y().abs() > heading.x().abs()
}

impl CarDriving {
    pub fn of(row: &Rc<EventDef>) -> Self {
        let ground = row.vehicle_ground();
        let mut walk = RouteWalk::default();
        if row.drives_at_its_real_size() && row.moves() {
            walk.keep_over_by(CarBerth::default());
        }
        Self {
            walk,
            standing: true,
            noted: Noted::default(),
            past_her: PastHerAnswer::NOTHING,
            room_behind_a_car: f64::INFINITY,
            stands_for_her_within: 0.0,
            ground,
            touch: ground.map(|ground| VehicleTouch::new(&ground)),
            is_long: false,
        }
    }

    /// A long one is one on a street lattice whose ground is longer than a road is wide: its back follows its middle.
    fn learn_what_it_is(&mut self, row: &EventDef, world: &dyn WorldMap) {
        if self.is_long || self.walk.berth().is_none() {
            return;
        }
        if let (Some(lattice), Some(ground)) = (world.lattice(), self.ground)
            && row.drives_at_its_real_size()
            && crowd_numbers::is_for(&ground)
        {
            self.is_long = true;
            self.walk
                .pull_its_back_by(TrailingBack::new(*lattice.ground_rule().drawn()));
        }
    }

    /// Whether it is on its route: not standing still through a telegraph or parked, not leaving, not stopped to look for
    /// her, and fast enough to strike at all.
    fn drives_its_route(&self, core: &dyn EventState) -> bool {
        let phase = core.phase();
        if matches!(
            phase,
            EventPhase::Gone | EventPhase::Leaving | EventPhase::Parked
        ) {
            return false;
        }
        let row = core.row();
        if !row.moves() || core.walks().len() < 2 || core.is_telegraphing_still() {
            return false;
        }
        if row.pursues() && !core.is_waiting() {
            return false;
        }
        if row.investigates() && !core.says(AbilityAsk::RunsItsRoute) {
            return false;
        }
        row.speed() >= tuning::CAR_STRIKE_MIN_SPEED
    }

    fn is_driving(&self, core: &dyn EventState) -> bool {
        self.drives_its_route(core) && !self.standing
    }

    /// How far a car that stops where it arrives has still to go along its route; infinite for every other.
    fn route_left(core: &dyn EventState, travelled: f64) -> f64 {
        let row = core.row();
        if !row.parks_where_it_arrives() || row.paces_a_beat() || core.walks().len() < 2 {
            return f64::INFINITY;
        }
        maxf(RouteWalk::length(core) - travelled, 0.0)
    }

    /// How far apart its body would be from her and her pram with it at `at` facing `heading`: negative where they would
    /// overlap, infinite for one with no ground or nobody.
    fn gap_to_her(&self, her: Option<&HerNow>, at: Vec2, heading: Vec2) -> f64 {
        let (Some(touch), Some(her)) = (&self.touch, her) else {
            return f64::INFINITY;
        };
        // The corners of a long one come further in a turn than the rectangle it is else taken for.
        if self.is_long && heading.x().abs() > 0.01 && heading.y().abs() > 0.01 {
            touch.gap_in_a_turn(at, heading, &her.ground)
        } else {
            touch.there(at, heading).gap(&her.ground)
        }
    }

    /// Whether a circle is in front of it, within `seconds` of its travel past the touch: past the nose, across no wider
    /// than the body and the circle together. Nothing behind it and nothing beside it.
    fn in_front(
        &self,
        speed: f64,
        at: Vec2,
        heading: Vec2,
        center: Vec2,
        radius: f64,
        seconds: f64,
    ) -> bool {
        let Some(ground) = &self.ground else {
            return false;
        };
        let local = (center - at).rotated(-heading.angle());
        let nose = ground.core_extents(heading).x();
        let half = ground.half_extents(heading);
        if local.x() <= nose || local.y().abs() > half.y() + radius {
            return false;
        }
        local.x() <= half.x() + radius + speed * seconds
    }

    /// Whether her body or her pram, with her at `her`, is in front of it within `seconds`, **with her on the
    /// carriageway**: the kerb is the edge she chose to step over.
    fn meets_her(
        &self,
        core: &dyn EventState,
        world: &dyn WorldMap,
        at: Vec2,
        heading: Vec2,
        her: &HerNow,
        seconds: f64,
    ) -> bool {
        if !world.is_carriageway(world.world_to_tile(her.place)) {
            return false;
        }
        let speed = core.row().speed();
        if self.in_front(
            speed,
            at,
            heading,
            her.place,
            tuning::PLAYER_BODY_RADIUS,
            seconds,
        ) {
            return true;
        }
        her.ground.has_stroller()
            && self.in_front(
                speed,
                at,
                heading,
                her.ground.stroller(),
                PRAM_BODY_RADIUS,
                seconds,
            )
    }

    /// What is left of the line of this step from where it is now.
    fn left_to_its_line(&self, at: Vec2) -> f64 {
        if self.noted.line == f64::INFINITY {
            f64::INFINITY
        } else {
            self.noted.line - self.noted.asked_at.distance_to(at)
        }
    }

    fn stands_short_by(row: &EventDef) -> f64 {
        if row.drives_at_its_real_size() {
            tuning::CAR_STOP_LINE_SPARE
        } else {
            tuning::CAR_STOP_LINE_SETBACK
        }
    }

    /// Whether it stands at `at` and does not set off for her.
    fn stands_on_for_her(&self, core: &dyn EventState, world: &dyn WorldMap, at: Vec2) -> bool {
        if !self.standing {
            return false;
        }
        if !self.past_her.may_set_off {
            return true;
        }
        let Some(her) = core.her().filter(|_| self.noted.known) else {
            return false;
        };
        let (row, heading, left) = (core.row(), self.noted.heading_was, self.noted.left);
        let stood_for_her_ahead = self.stands_for_her_within > 0.0
            && row.speed() > 0.0
            && self.meets_her(
                core,
                world,
                at,
                heading,
                her,
                short_of_its_stop(row, self.stands_for_her_within / row.speed(), left),
            );
        // So near before its nose that it would strike her as it sets off.
        stood_for_her_ahead
            || self.meets_her(
                core,
                world,
                at,
                heading,
                her,
                short_of_its_stop(row, STRIKE_LEAD * 2.0, left),
            )
    }

    /// What she means to it on the way it will drive from `at`: asked only on its route.
    fn asks_its_way(
        &mut self,
        core: &dyn EventState,
        around: &AroundAnEvent<'_>,
        at: Vec2,
    ) -> PastHerAnswer {
        let (Some(touch), Some(vehicle)) = (&self.touch, self.ground) else {
            return PastHerAnswer::NOTHING;
        };
        if !self.noted.known || !self.drives_its_route(core) {
            return PastHerAnswer::NOTHING;
        }
        let world: &dyn WorldMap = &*around.on.ground;
        let street = world
            .lattice()
            .map_or(0.0, |lattice| lattice.widest_street_px());
        let half = touch.reach();
        let sees = tuning::CAR_JUNCTION_SIGHT + street + CAR_ZEBRA_WAIT_RADIUS + half;
        let on_the_street = around.on_the_street;
        let her = &on_the_street.ground;
        let speed = core.row().speed();
        let warns = speed * self.noted.warning;
        let is_near = !touch.is_out_of_reach(at, her, sees + CAR_ZEBRA_WAIT_RADIUS, 0.0);
        let may_set_off_soon = self.standing
            && !touch.is_out_of_reach(
                at,
                her,
                warns,
                on_the_street.going.length() * vehicle_touch::SEES_HER_COME,
            );
        let mut answer = PastHerAnswer::NOTHING;
        if is_near {
            let notices_in = speed * Brakes::NOTICES_WITHIN;
            let (gently, crawl) = if self.walk.berth().is_some() {
                (CAR_ZEBRA_APPROACH_BRAKE, CRAWLS_AT)
            } else {
                (0.0, 0.0)
            };
            let brakes = Brakes::StandsAtOnce {
                drives_on: notices_in,
                gently,
                crawl,
            };
            let way = self.walk.its_way(core, &vehicle, at, sees, street + half);
            answer = around
                .past_her
                .of(&way, brakes, on_the_street, &on_the_street.crossings);
        }
        if may_set_off_soon {
            let way = self.walk.its_way(core, &vehicle, at, warns, street + half);
            answer.may_set_off = around.past_her.may_set_off(&way, on_the_street, warns);
        }
        answer
    }

    /// How far over it keeps for her at the curb of a street its way goes along, from `at` on: the first stretch of its
    /// route that is beside her says it.
    fn berth_for_her(
        &mut self,
        core: &dyn EventState,
        around: &AroundAnEvent<'_>,
        at: Vec2,
    ) -> f64 {
        let world: &dyn WorldMap = &*around.on.ground;
        let (Some(lattice), Some(vehicle), Some(touch)) =
            (world.lattice(), self.ground, &self.touch)
        else {
            return 0.0;
        };
        let Some(her) = core.her().filter(|_| self.noted.known) else {
            return 0.0;
        };
        if !self.drives_its_route(core) {
            return 0.0;
        }
        // As far as its warning reaches at the least, or a fast one that stands would find no way past her.
        let sees = maxf(
            tuning::CAR_JUNCTION_SIGHT + lattice.widest_street_px(),
            core.row().speed() * self.noted.warning,
        );
        if at.distance_to(her.place) > sees + touch.reach() + her.ground.reach() {
            return 0.0;
        }
        let way = self.walk.its_way(core, &vehicle, at, sees, 0.0);
        // A long one's turn takes the whole road, so it comes to it on its lane's line.
        if self.is_long && way.turns_after() < BACK_ON_ITS_LINE_WITHIN {
            return 0.0;
        }
        for piece in way.pieces() {
            if self.is_long && piece.begins_after() >= way.turns_after() {
                return 0.0;
            }
            let heading = piece.heading();
            if maxf(heading.x().abs(), heading.y().abs()) < 0.99 {
                continue;
            }
            let up = is_vertical(heading);
            let street = lattice.streets(up);
            let from = piece.place(0.0);
            let direction = if up { heading.y() } else { heading.x() };
            let across = if up { from.x() } else { from.y() };
            let with_the_traffic = CrowdLanes::road_lane(street, direction);
            let mut lane = with_the_traffic;
            // The lane it is in, which one that paces before a door goes back in against the traffic.
            for &offset in street.road_lanes() {
                if street
                    .lane(offset)
                    .is_some_and(|lane| lane.holds(street.into_px(across)))
                {
                    lane = offset;
                }
            }
            let Some(street_lane) = street.lane(lane) else {
                continue;
            };
            let line = CrowdLanes::lane_center(street, street.index_at_px(across), lane);
            let by = around.past_her.berth_beside(&BerthAsk {
                her: her.ground,
                going: around.on_the_street.going,
                vehicle,
                lane: street_lane,
                runs_up: up,
                line,
                at: from,
                heading,
                runs: piece.length(),
            });
            if by > 0.0 {
                if let Some(berth) = self.walk.berth_mut() {
                    berth.lies_in_its_lane(heading, lane != with_the_traffic);
                }
                return by;
            }
        }
        0.0
    }

    /// How far the car's center may still go before it stands for a light or for her.
    fn room_to_its_line(
        &mut self,
        core: &dyn EventState,
        around: &AroundAnEvent<'_>,
        road: &RoadShare,
        at: Vec2,
    ) -> f64 {
        let world: &dyn WorldMap = &*around.on.ground;
        let (Some(lattice), Some(ground)) = (world.lattice(), self.ground) else {
            return f64::INFINITY;
        };
        if !self.drives_its_route(core) {
            return f64::INFINITY;
        }
        let heading = core.heading();
        let mut room = if self.past_her.pace <= 0.0 {
            0.0
        } else {
            self.past_her.room
        };
        let vertical = is_vertical(heading);
        let major = if vertical { heading.y() } else { heading.x() };
        if major.abs() < 0.99 {
            return room;
        }
        let direction = signf(major);
        let along = if vertical { at.y() } else { at.x() };
        let crossing = lattice.cross_streets(vertical);
        let to_the_box = crowd_numbers::distance_to_box(
            crossing,
            along,
            direction,
            ground.half_length(vertical),
        );
        if to_the_box < 0.0 || to_the_box > tuning::CAR_JUNCTION_SIGHT {
            return room;
        }
        let junction = crowd_numbers::junction_at(
            crowd_numbers::box_index(crossing, along, direction),
            lattice
                .streets(vertical)
                .index_at_px(if vertical { at.x() } else { at.y() }),
            vertical,
        );
        if around.lights.is_red(junction, vertical)
            || self.past_her.holds_before_the_junction
            || self.finds_a_car_in(core, world, road, junction, vertical, to_the_box)
        {
            room = minf(
                room,
                crowd_numbers::stop_line(to_the_box, Self::stands_short_by(core.row())),
            );
        }
        room
    }

    /// Whether a car of the crowd is in its way in the box `to_the_box` px ahead: any car where it turns there, one of
    /// the crossing street's where it goes straight on.
    fn finds_a_car_in(
        &mut self,
        core: &dyn EventState,
        world: &dyn WorldMap,
        road: &RoadShare,
        junction: Cell,
        vertical: bool,
        to_the_box: f64,
    ) -> bool {
        let (Some(lattice), Some(vehicle)) = (world.lattice(), self.ground) else {
            return false;
        };
        if !self.is_long {
            return false;
        }
        let way = self.walk.its_way(
            core,
            &vehicle,
            core.place(),
            to_the_box + lattice.widest_street_px(),
            0.0,
        );
        road.is_in_the_way_in(junction, vertical, way.turns_after() < f64::INFINITY)
    }

    /// The cars before it go first: at the next box, the one after it straight on, and the first on the street its way
    /// turns into.
    fn clears_its_way(road: &mut RoadShare, junction: Cell, heading: Vec2, way: &DrivenWay) {
        road.clears(junction, heading);
        road.clears(junction + heading.to_cell(), heading);
        if way.turns_after() < f64::INFINITY
            && let Some(last) = way.pieces().last()
        {
            let out = last.heading();
            if maxf(out.x().abs(), out.y().abs()) > 0.99 {
                road.clears(junction + out.round().to_cell(), out.round());
            }
        }
    }

    /// How far it may drive before it is in one of the crowd's cars, and the junctions it takes for itself. One she
    /// stands still has no junction ahead of it, takes none, and comes over nobody's road.
    fn asks_for_room(
        &mut self,
        core: &dyn EventState,
        world: &dyn WorldMap,
        lights: &facts::TrafficSignals,
        road: &mut RoadShare,
        at: Vec2,
    ) -> f64 {
        let (Some(lattice), Some(ground)) = (world.lattice(), self.ground) else {
            return f64::INFINITY;
        };
        if !self.is_long || !self.drives_its_route(core) {
            return f64::INFINITY;
        }
        let street = lattice.widest_street_px();
        let crowd_car = VehicleFootprint::of(base::vehicle_footprint::CROWD_CAR);
        let clears_in = (street + 2.0 * crowd_car.half_length(false)) / tuning::CAR_SPEED.x();
        let from = clears_in * core.row().speed();
        let heading = self.noted.heading_was;
        let way = self
            .walk
            .its_way(core, &ground, at, minf(from + street, self.noted.left), 0.0);
        road.asks(
            &CarOnTheRoad::new(at, heading, ground.half_extents(heading)),
            &way,
        );
        let room = road.room_along(&way, from + street);
        for end in [-1.0, 0.0, 1.0] {
            let reach = heading * ground.half_extents(heading).x() * end;
            let junction = lattice.junction_at(world.world_to_tile(at + reach));
            if junction.x >= 0 {
                road.takes(junction);
            }
        }
        let is_held_by_her = self.past_her.pace <= 0.0 || self.stands_on_for_her(core, world, at);
        let mut is_held = false;
        let vertical = is_vertical(heading);
        let major = if vertical { heading.y() } else { heading.x() };
        if major.abs() > 0.99 {
            let direction = signf(major);
            let along = if vertical { at.y() } else { at.x() };
            let crossing = lattice.cross_streets(vertical);
            let to_the_box = crowd_numbers::distance_to_box(
                crossing,
                along,
                direction,
                ground.half_length(vertical),
            );
            let junction = crowd_numbers::junction_at(
                crowd_numbers::box_index(crossing, along, direction),
                lattice
                    .streets(vertical)
                    .index_at_px(if vertical { at.x() } else { at.y() }),
                vertical,
            );
            let is_red = lights.is_red(junction, vertical);
            is_held = to_the_box >= 0.0
                && (is_red && to_the_box < tuning::CAR_JUNCTION_SIGHT
                    || self.past_her.holds_before_the_junction);
            // One past where it stops matters only for a queue that stands back from it into its way.
            if to_the_box >= 0.0
                && to_the_box < from
                && (to_the_box < self.noted.left || room < f64::INFINITY)
                && !is_red
                && !is_held_by_her
            {
                if to_the_box < minf(room, self.noted.left)
                    && !self.past_her.holds_before_the_junction
                {
                    road.takes(junction);
                }
                Self::clears_its_way(road, junction, heading.round(), &way);
            }
        }
        road.is_held(is_held || is_held_by_her);
        room - FIGURE_SETBACK
    }

    /// Notes, as its step is proposed, what the step will be checked against, and says how fast and how far over it goes.
    fn note_the_pose(&mut self, core: &dyn EventState, around: &mut AroundAnEvent<'_>) {
        let at = core.place();
        let heading = core.heading();
        let her = around.her;
        self.learn_what_it_is(core.row(), &*around.on.ground);
        let gap = self.gap_to_her(her, at, heading);
        let left = Self::route_left(core, core.travelled());
        self.noted = Noted {
            heading_was: heading,
            travelled: core.travelled(),
            stride: core.stride(),
            was: gap,
            line: self.noted.line,
            asked_at: self.noted.asked_at,
            left,
            warning: 0.0,
            known: her.is_some(),
            ahead_before: false,
            was_leaving: core.phase() == EventPhase::Leaving,
            berth: None,
        };
        if let Some(her) = her {
            let world: &dyn WorldMap = &*around.on.ground;
            self.noted.warning = short_of_its_stop(core.row(), warns_for(world, her.place), left);
            self.noted.ahead_before =
                self.meets_her(core, world, at, heading, her, self.noted.warning);
        }
        self.noted.berth = self.walk.berth();
        if self.walk.berth().is_some() {
            let by = self.berth_for_her(core, around, at);
            if let Some(berth) = self.walk.berth_mut() {
                berth.keep(by);
            }
        }
        self.past_her = self.asks_its_way(core, around, at);
        let mut road = std::mem::take(&mut around.on.moves.road);
        self.room_behind_a_car =
            self.asks_for_room(core, &*around.on.ground, around.lights, &mut road, at);
        if self.walk.berth().is_some() {
            let behind = if self.room_behind_a_car == f64::INFINITY {
                f64::INFINITY
            } else {
                (2.0 * tuning::CAR_BRAKE * maxf(0.0, self.room_behind_a_car)).sqrt()
            };
            let pace = minf(self.past_her.pace, behind);
            if let Some(berth) = self.walk.berth_mut() {
                berth.go_at(pace);
            }
        }
        let line = self.room_to_its_line(core, around, &road, at);
        around.on.moves.road = road;
        self.noted.line = minf(line, self.room_behind_a_car);
        self.noted.asked_at = at;
    }

    /// Checks the pose the tick proposed and takes it back where it is refused; whether the route's end it reached stands.
    fn check(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        ends_its_route: bool,
    ) -> bool {
        if core.phase() == EventPhase::Gone {
            self.standing = false;
            return ends_its_route;
        }
        let id = core.its_move();
        let Some((at, to)) = around
            .on
            .moves
            .proposed
            .the_move(id)
            .map(|its_move| (its_move.stands_at(), its_move.steps_to()))
        else {
            return ends_its_route;
        };
        let her = around.her;
        let departing = core.heading();
        let on_its_route = self.drives_its_route(core) && !ends_its_route;
        let now = self.gap_to_her(her, to, departing);
        let into_her = now < DRIVEN_CLEARANCE && now < self.noted.was - 0.001;
        let world: &dyn WorldMap = &*around.on.ground;
        let heading_was = self.noted.heading_was;
        let in_its_way = on_its_route && self.stands_on_for_her(core, world, at);
        let turns_onto_her = on_its_route
            && !self.noted.ahead_before
            && !departing.is_equal_approx(heading_was)
            && her.is_some_and(|her| {
                self.noted.known
                    && self.meets_her(core, world, to, departing, her, self.noted.warning)
            });
        let past_its_line = on_its_route
            && self.noted.line < f64::INFINITY
            && (to - at).dot(heading_was) > maxf(self.noted.line, 0.0) + 0.001;
        if !(into_her || in_its_way || turns_onto_her || past_its_line) {
            // One that stands and has no pace proposes no step that could be refused, and stands on.
            self.standing = self.standing && to == at && departing == heading_was;
            if !self.standing {
                self.stands_for_her_within = 0.0;
            }
            return ends_its_route;
        }
        let strikes_her = into_her
            && on_its_route
            && !self.standing
            && !turns_onto_her
            && !past_its_line
            && her.is_some_and(|her| {
                self.noted.known
                    && self.meets_her(
                        core,
                        world,
                        at,
                        heading_was,
                        her,
                        short_of_its_stop(core.row(), STRIKE_LEAD, self.noted.left),
                    )
            });
        if let Some(its_move) = around.on.moves.proposed.the_move_mut(id) {
            its_move.step_to(at);
        }
        let mut facing = heading_was;
        // A departure that began this step keeps the way it is leaving in, whatever else the step did.
        if core.phase() == EventPhase::Leaving
            && !self.noted.was_leaving
            && self.gap_to_her(her, at, departing) >= minf(self.noted.was, DRIVEN_CLEARANCE) - 0.001
        {
            facing = departing;
        }
        core.take_back_its_step(facing, self.noted.travelled, self.noted.stride);
        if let (Some(berth), Some(was)) = (self.walk.berth_mut(), &self.noted.berth) {
            berth.take_back(was);
        }
        self.standing = !strikes_her;
        false
    }
}

impl Ability for CarDriving {
    fn kind(&self) -> AbilityKind {
        AbilityKind::CarDriving
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, delta: f64) {
        self.walk.take_its_turn(core, around, delta);
    }
    fn before_its_step(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        _delta: f64,
    ) {
        self.note_the_pose(core, around);
    }
    fn check_its_step(
        &mut self,
        core: &mut dyn EventCore,
        around: &mut AroundAnEvent<'_>,
        ends_its_route: bool,
    ) -> bool {
        self.check(core, around, ends_its_route)
    }
    fn after_its_step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>) {
        if !core.row().drives_at_its_real_size() {
            return;
        }
        let Some(ground) = self.ground else {
            return;
        };
        let axis = core.axis();
        if let Some(its_move) = around.on.moves.proposed.the_move_mut(core.its_move()) {
            its_move.use_a_long_body(ground.half_extents(axis), axis);
        }
    }
    fn begin(
        &mut self,
        what: &Begin,
        core: &mut dyn EventCore,
        _her: Option<&HerNow>,
        _on: &mut GroundAndPlans<'_>,
    ) -> bool {
        if let Begin::StandingForHer(within) = what {
            self.standing = true;
            self.stands_for_her_within = *within;
            return true;
        }
        self.walk.hears(what, core)
    }
    fn stand_on_its_route(&mut self, core: &mut dyn EventCore, on: &mut GroundAndPlans<'_>) {
        // Before its first step, or a long one saved in a turn faces as a short one would and may park so.
        self.learn_what_it_is(core.row(), &*on.ground);
        self.walk.set_on_its_route(core, on);
    }
    fn strikes(&self, core: &dyn EventState, world: &dyn WorldMap, her: &HerNow) -> Option<bool> {
        let row = core.row();
        let left = Self::route_left(core, core.travelled());
        Some(
            self.is_driving(core)
                && self.meets_her(
                    core,
                    world,
                    core.place(),
                    core.heading(),
                    her,
                    short_of_its_stop(row, STRIKE_LEAD, left),
                ),
        )
    }
    fn will_strike(&self, core: &dyn EventState, world: &dyn WorldMap, her: &HerNow) -> bool {
        if !self.is_driving(core) {
            return false;
        }
        let row = core.row();
        let (speed, at, heading) = (row.speed(), core.place(), core.heading());
        let mut horizon = speed * tuning::EXPECTED_IMPACT_HORIZON;
        let line = self.left_to_its_line(at);
        if line < f64::INFINITY {
            horizon = minf(horizon, maxf(line, 0.0));
        }
        let left = Self::route_left(core, core.travelled());
        horizon = minf(horizon, left);
        (0..=ceili(horizon / (speed * 0.25))).any(|step| {
            let ahead = minf(step as f64 * speed * 0.25, horizon);
            self.meets_her(
                core,
                world,
                at + heading * ahead,
                heading,
                her,
                short_of_its_stop(row, STRIKE_LEAD, left - ahead),
            )
        })
    }
    /// Its warning: driving at her where she stands on the carriageway, the road's horn or less from the strike.
    fn closes_on(&self, core: &dyn EventState, world: &dyn WorldMap, her: &HerNow) -> bool {
        if !self.is_driving(core) {
            return false;
        }
        let (row, at) = (core.row(), core.place());
        let mut seconds = short_of_its_stop(
            row,
            warns_for(world, her.place),
            Self::route_left(core, core.travelled()),
        );
        let line = self.left_to_its_line(at);
        if line != f64::INFINITY && row.speed() > 0.0 {
            seconds = minf(seconds, STRIKE_LEAD + maxf(line, 0.0) / row.speed());
        }
        self.meets_her(core, world, at, core.heading(), her, seconds)
    }
    fn is_clear_of_her(&self, core: &dyn EventState) -> Option<bool> {
        Some(self.gap_to_her(core.her(), core.place(), core.heading()) >= 0.0)
    }
    fn leave_the_world(&mut self) -> Option<GateId> {
        self.walk.leave_the_world()
    }
    fn save(&self, _core: &dyn EventState) -> Option<Json> {
        None
    }
}

#[cfg(test)]
mod tests;
