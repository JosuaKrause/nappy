//! What makes a body a car. Replaces `src/crowd/car_strategy.gd`; how it speeds up, brakes and what room it wants past a
//! box is in `base::crowd_numbers`, how it keeps over for her in `ports::Berth`, how it turns in `planning`, what she means
//! to it in `her`, where it comes in and leaves in `entry`.
//!
//! A car keeps to its own lane and cannot step anywhere else, so all it does about the road ahead is decided early and
//! checked before it moves: it brakes toward a point, turns along an arc it has found room for, and leaves the city by the
//! main road's tunnel or bridge.

mod entry;
mod her;
mod planning;

use super::sizes::CarSizes;
use super::turn::{CarTurn, LaneOfATurn};
use crate::kind::LaneKind;
use base::crowd_numbers::{
    CAR_ACCELERATE, CAR_HORIZONTAL, CAR_VERTICAL, CAR_ZEBRA_APPROACH_BRAKE, CRAWLS_AT,
    FIGURE_SETBACK, STANDS_FOR_PEOPLE, braking_distance, world,
};
use base::floats::{maxf, minf, wrapf};
use base::vehicle_touch::{MOVES_FROM, VehicleTouch};
use base::{
    Cell, Color, GroundShape, HerGround, Vec2, eight_direction, palette, rolling_wheels, tuning,
};
use facts::{CityNow, CrowdLanes, Mover, Moves, WorldMap, map::tiles::Tile};
use ports::{
    Berth, CrowdSeen, HerOnTheStreet, KeptBy, LaneBody, LaneKey, LaneNow, PastHerAnswer,
    RoadBefore, Streets,
};
use std::rc::Rc;

/// The ways of turning a car tries, in this order, and why each did not fit when it was tried last.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum TurnCandidate {
    NearArm = 0,
    FarArm = 1,
    BoxAboutFace = 2,
    StreetAboutFace = 3,
}

/// What turned an arc away. A landing that is taken and she who stands there go away by themselves, so the car asks again;
/// everything else is the ground and never changes while it waits.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
enum TurnRefusal {
    #[default]
    NotTried,
    Fits,
    LandingTaken,
    SheIsThere,
    OutOfSight,
    PastTheBlockage,
    TooTight,
    SweepBlocked,
    ExitPlugged,
}

/// How far ahead of a figure's own travel, in steps, a car looks for it coming into its lane.
const FIGURE_LEAD_STEPS: f64 = 15.0;
/// How much more road than its arc needs a car leaves itself as it brakes for what shuts its street: the brake arrives a
/// step late and the sweep is sampled.
const TURN_ROOM_MARGIN: f64 = 4.0;
/// Below this it is seen to stand, for the way it is drawn in.
const IDLE_SPEED: f64 = 5.0;

/// She as the crowd told of her last: a car on a half turn goes by it until it is told again.
#[derive(Clone, Copy, Debug)]
struct SheIs {
    ground: HerGround,
    going: Vec2,
}

/// A car: what it plans, what it was told of her, of the people and of the junction, and how long it stands.
#[derive(Clone, Debug)]
pub struct Car {
    sizes: Rc<CarSizes>,
    runs_up: bool,
    // Its turn.
    turn: Option<CarTurn>,
    /// While it looks how it goes past her: how much longer its straight before the arc has become, and whether the body is
    /// to be told of the turn.
    run_up_grew: f64,
    turn_is_news: bool,
    refusals: [TurnRefusal; 4],
    waited_to_turn: f64,
    nowhere_to_turn: bool,
    speeding_up: bool,
    // She.
    her: Option<SheIs>,
    past_her: PastHerAnswer,
    stopped_for_her: bool,
    /// It stood and has not come to its lane's speed since: until then it stands again for somebody who turns back into its
    /// way.
    has_only_begun: bool,
    stood_for_her: f64,
    berth: Berth,
    over_for_her: f64,
    // The people.
    before_people: RoadBefore,
    has_stood: f64,
    stood_at: Option<Cell>,
    is_free_but_for_people: bool,
    is_at_red: bool,
}

/// Its place in its queue, growing the way it goes.
fn queue_position(lane: &LaneNow) -> f64 {
    lane.along() * lane.direction
}

fn lane_key(lane: &LaneNow) -> LaneKey {
    let its_lane = LaneOfATurn {
        runs_up: lane.runs_up,
        corridor: lane.corridor,
        lane: lane.lane,
        direction: lane.direction,
    };
    its_lane.key()
}

/// The fastest it may go to come to a stand within `room` px as it means to brake, whatever `wanted` was if that is slower.
fn to_stand_within(wanted: f64, room: f64) -> f64 {
    if room < f64::INFINITY {
        minf(wanted, (2.0 * CAR_ZEBRA_APPROACH_BRAKE * room).sqrt())
    } else {
        wanted
    }
}

impl Car {
    pub fn new(sizes: Rc<CarSizes>) -> Self {
        Self {
            sizes,
            runs_up: false,
            turn: None,
            run_up_grew: 0.0,
            turn_is_news: false,
            refusals: [TurnRefusal::NotTried; 4],
            waited_to_turn: 0.0,
            nowhere_to_turn: false,
            speeding_up: false,
            her: None,
            past_her: PastHerAnswer::NOTHING,
            stopped_for_her: false,
            has_only_begun: false,
            stood_for_her: 0.0,
            berth: Berth::default(),
            over_for_her: 0.0,
            before_people: RoadBefore::EMPTY,
            has_stood: 0.0,
            stood_at: None,
            is_free_but_for_people: false,
            is_at_red: false,
        }
    }

    // ---- its turn as it stands
    fn run_up(&self, lane: &LaneNow) -> f64 {
        lane.run_up + self.run_up_grew
    }
    fn is_in_the_arc(&self, lane: &LaneNow) -> bool {
        self.turn.is_some() && self.run_up(lane) <= 0.0
    }
    /// The body hears of a turn that has become another one since it was told.
    fn tell_of_the_turn(&mut self, body: &mut dyn LaneBody) {
        if let Some(turn) = self.turn.as_ref().filter(|_| self.turn_is_news) {
            let run_up = self.run_up(body.lane());
            body.change_the_turn(turn.now(), run_up);
        }
        self.run_up_grew = 0.0;
        self.turn_is_news = false;
    }
    fn heading(&self, lane: &LaneNow) -> Vec2 {
        match &self.turn {
            Some(turn) if self.is_in_the_arc(lane) => turn.heading_at(turn.travelled()),
            _ => world(lane.runs_up, lane.direction, 0.0),
        }
    }
    fn velocity(&self, lane: &LaneNow, streets: &Streets<'_>) -> Vec2 {
        let pace = match &self.turn {
            Some(turn) if self.is_in_the_arc(lane) => turn.seen_pace_at(turn.travelled()),
            _ => 1.0,
        };
        let moving = self.heading(lane) * lane.speed * pace;
        self.paced_velocity(lane, streets, moving)
    }

    // ---- how fast it may go
    /// It brakes for whatever asks the least of it: a junction it is not let into, a boom, its turn, the end of its road,
    /// somebody of the crowd, a figure, the car in front, and her. One answer for all, since a brake for each would be a
    /// second answer to the same question.
    fn give_way(&mut self, body: &mut dyn LaneBody, streets: &Streets<'_>, delta: f64) {
        let junction = body.junction_ahead().0;
        let lane = body.lane();
        let (speed, cruise) = (lane.speed, lane.cruise);
        let mut wanted = to_stand_within(cruise, lane.junction_hold);
        wanted = to_stand_within(wanted, lane.gate_hold);
        if self.turn.is_some() {
            let at_the_arc = tuning::CAR_TURN_SPEED * tuning::CAR_TURN_SPEED;
            let coming_to_it = at_the_arc + 2.0 * CAR_ZEBRA_APPROACH_BRAKE * lane.run_up;
            wanted = minf(wanted, coming_to_it.sqrt());
        }
        wanted = to_stand_within(wanted, self.room_to_stop_in(lane, streets.moves));
        // Before the junction its hold there says so.
        let people = self.before_people;
        if !people.waits_before_the_junction {
            wanted = to_stand_within(wanted, people.room);
        }
        if self.stood_at != Some(junction) {
            self.stood_at = Some(junction);
            self.has_stood = 0.0;
        }
        let is_held = lane.junction_hold < f64::INFINITY && !self.is_at_red;
        if !VehicleTouch::moves(speed) && (people.room < f64::INFINITY || is_held) {
            self.has_stood += delta;
        }
        wanted = to_stand_within(wanted, self.room_to_turn_round_beside_her(lane));
        wanted = to_stand_within(wanted, self.distance_to_a_figure(lane, streets.moves));
        wanted = minf(wanted, self.following_speed(lane));
        // She may be on its way before it could stand: it goes no faster than it stands from in time, and for her on the
        // road before it, it stands short of where she walks. One that came too fast for that clears the crosswalk.
        let mut past_her = self.past_her.pace;
        let room = self.past_her.room;
        self.stopped_for_her = room < f64::INFINITY
            && (self.stopped_for_her || speed <= past_her + 1.0 || braking_distance(speed) <= room);
        if self.stopped_for_her {
            past_her = to_stand_within(past_her, room);
        }
        let stands_at_once = past_her < 1.0 && speed <= CRAWLS_AT + 1.0;
        wanted = minf(wanted, past_her);
        self.has_only_begun = speed < MOVES_FROM || (self.has_only_begun && speed < cruise - 1.0);
        // Its way touches her: it stays where it stands, one that has not come to its speed since stands again, and one that
        // drives goes no faster.
        if self.past_her.may_set_off {
            self.stood_for_her = 0.0;
        } else {
            let only_she = self.has_only_begun && wanted >= tuning::CAR_STRIKE_MIN_SPEED;
            self.stood_for_her = if only_she {
                self.stood_for_her + delta
            } else {
                0.0
            };
            let stands = self.has_only_begun || speed < tuning::CAR_STRIKE_MIN_SPEED;
            wanted = minf(wanted, if stands { 0.0 } else { speed });
        }
        self.speeding_up = wanted > speed;
        let by = if stands_at_once {
            CRAWLS_AT + 1.0
        } else if wanted < speed {
            tuning::CAR_BRAKE * delta
        } else {
            CAR_ACCELERATE * delta
        };
        body.ease_speed_toward(wanted, by);
    }
    /// The fastest it may go and still keep its headway behind the car in front. Its least gap is what is left at a stand.
    fn following_speed(&self, lane: &LaneNow) -> f64 {
        if lane.gap_ahead == f64::INFINITY {
            return lane.cruise;
        }
        let gap = lane.gap_ahead - self.sizes.least_gap.at(self.runs_up);
        maxf(0.0, gap / tuning::CAR_HEADWAY_TIME)
    }
    /// px to where it stands for an event's figure in its lane or coming into it, moving or standing.
    fn distance_to_a_figure(&self, lane: &LaneNow, moves: &Moves) -> f64 {
        let road = self.road_before_a_figure(lane, moves, tuning::CAR_ZEBRA_SIGHT);
        if road == f64::INFINITY {
            return road;
        }
        maxf(0.0, road - FIGURE_SETBACK)
    }
    /// px from its middle to the near edge of a figure in its lane, those that have parked alone where `lead` is `None`.
    fn edge_of_a_figure(
        &self,
        lane: &LaneNow,
        moves: &Moves,
        reach: f64,
        lead: Option<f64>,
    ) -> f64 {
        if !moves.keepers.has_keepers_for_cars() || self.is_in_the_arc(lane) {
            return f64::INFINITY;
        }
        let wide = self.sizes.streets.car.half_width(lane.runs_up);
        moves.keepers.edge_ahead(
            lane.place,
            self.heading(lane),
            wide,
            wide,
            reach,
            lead.unwrap_or(0.0),
            lead.is_none(),
        )
    }
    /// The clear road to a figure that has parked in its lane, as far as it looks: it turns round there as at a wall.
    fn road_before_a_parked_figure(&self, lane: &LaneNow, moves: &Moves) -> f64 {
        let edge = self.edge_of_a_figure(lane, moves, lane.lookahead, None);
        if edge == f64::INFINITY {
            return edge;
        }
        maxf(0.0, edge - self.nose())
    }
    /// px to the near edge of the first thing it cannot drive past, infinite for a clear road, and on an arc, whose ground
    /// was checked before it began.
    fn distance_to_the_blockage(&self, lane: &LaneNow, moves: &Moves) -> f64 {
        if self.is_in_the_arc(lane) {
            return f64::INFINITY;
        }
        let figure = self.road_before_a_parked_figure(lane, moves);
        let Some(tiles) = lane.blocked_in else {
            return figure;
        };
        let along = lane.along();
        let crossing = self.sizes.crossing(lane.runs_up);
        let here = crossing.coordinate_at(along);
        // The edge of that tile the car comes to: its low one going up the axis, its high one going down.
        let edge = if lane.direction >= 0.0 {
            crossing.px_of(here + i64::from(tiles))
        } else {
            crossing.px_of(here - i64::from(tiles) + 1)
        };
        let road = (edge - along) * lane.direction - self.nose();
        minf(figure, maxf(0.0, road))
    }
    /// px to where it comes to rest before what shuts its street: a half turn short of it. Not while it is committed to a
    /// turn, whose own brake aims at the same point and must not ease to nothing there.
    fn room_to_stop_in(&self, lane: &LaneNow, moves: &Moves) -> f64 {
        if self.turn.is_some() {
            return f64::INFINITY;
        }
        let blockage = self.distance_to_the_blockage(lane, moves);
        if blockage == f64::INFINITY {
            return blockage;
        }
        let half_turn = self.sizes.half_turn.at(lane.runs_up);
        maxf(0.0, blockage - half_turn - TURN_ROOM_MARGIN)
    }

    // ---- the ground
    /// Ground no car may be on today whatever lane it is in: never a street, closed, or on a street held for the day. The
    /// last is a car's warning: it turns at the last junction, since it cannot turn round against a barrier.
    fn is_shut_ground(&self, city: CityNow<'_>, lane: &LaneNow, runs_up: bool, tile: Cell) -> bool {
        never_a_street(city, lane, runs_up, tile)
            || !city.passable(tile, self.sizes.closed)
            || self.is_street_shut_at(city, tile)
    }
    fn is_on_the_main_road(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        city.map.is_main_road(lane.runs_up, lane.corridor)
    }
    fn is_road(city: CityNow<'_>, tile: Cell) -> bool {
        Tile::is_road(city.tile_at(tile))
    }
}

/// Ground a car could never travel, on any day: off the map but where the main road leaves it, no street, or a precinct.
fn never_a_street(city: CityNow<'_>, lane: &LaneNow, runs_up: bool, tile: Cell) -> bool {
    if !city.in_bounds(tile) {
        let leaves_by_the_main_road = city.map.is_main_road(runs_up, lane.corridor)
            && (tile.y < 0 || tile.y >= city.size_in_tiles().y);
        return !leaves_by_the_main_road;
    }
    !city.map.is_driveable_at(runs_up, tile) || !city.is_street(tile)
}

impl LaneKind for Car {
    fn mover(&self) -> Mover {
        self.sizes.along_the_street.at(self.runs_up)
    }
    fn shape(&self) -> GroundShape {
        self.sizes.shape.at(self.runs_up)
    }
    fn run_along(&mut self, runs_up: bool) {
        self.runs_up = runs_up;
    }
    fn nose(&self) -> f64 {
        self.sizes.nose.at(self.runs_up)
    }
    fn speeds(&self) -> (f64, f64) {
        let speeds = tuning::CAR_SPEED;
        (speeds.x(), speeds.y())
    }
    fn stride_length(&self) -> f64 {
        2.0 * self.nose()
    }
    fn picture_reach(&self, runs_up: bool) -> f64 {
        self.sizes.picture_reach.at(runs_up)
    }
    fn coats(&self) -> &[Color] {
        palette::CAR_PAINT
    }
    fn clear_ground_kind(&self, runs_up: bool) -> i64 {
        if runs_up {
            CAR_VERTICAL
        } else {
            CAR_HORIZONTAL
        }
    }
    /// Everything the look finds, however far it looks.
    fn acts_within_tiles(&self) -> u32 {
        u32::MAX
    }
    fn scans_from_its_lane(&self) -> bool {
        true
    }
    /// A car that comes in anew may be a taxi where it was none.
    fn come_in_anew(&mut self, seen: &mut CrowdSeen, roll: i64) {
        self.dress(seen, roll);
    }
    /// A stride is the wheels' own round, which is all a picture of them reads.
    fn go_on_in_its_picture(&mut self, seen: &mut CrowdSeen, covered: Vec2, _is_seen: bool) {
        let covered = covered.length();
        seen.travelled = wrapf(seen.travelled + covered, 0.0, rolling_wheels::CYCLE);
        seen.covered_last_step = covered;
    }
    fn face_in_its_picture(&mut self, seen: &mut CrowdSeen, _lane: &LaneNow, _is_seen: bool) {
        let way = eight_direction::update(i64::from(seen.way), seen.velocity, IDLE_SPEED);
        seen.way = u8::try_from(way).expect("one of eight ways");
    }
    fn lane_offsets(&self, _city: CityNow<'_>, lane: &LaneNow, _along: i64) -> Vec<i64> {
        self.sizes.street(lane.runs_up).road_lanes().to_vec()
    }
    fn placement_problem(&self, _city: CityNow<'_>, lane: &LaneNow) -> Option<&'static str> {
        let street = self.sizes.street(lane.runs_up);
        (lane.direction != CrowdLanes::road_direction(street, lane.lane))
            .then_some("car direction contradicts right-hand traffic")
    }
    fn may_stand_off_the_map(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool {
        self.is_on_the_main_road(city, lane) && (tile.y < 0 || tile.y >= city.size_in_tiles().y)
    }
    fn may_be_placed_on(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool {
        city.map.is_driveable_at(lane.runs_up, tile)
    }
    fn may_stand_on(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool {
        !self.cannot_go_on(city, lane, lane.runs_up, tile)
    }
    /// A body that shuts its own lane is a wall to a car, which has nowhere to step; the lane beside it is another tile's.
    fn cannot_go_on(&self, city: CityNow<'_>, lane: &LaneNow, runs_up: bool, tile: Cell) -> bool {
        self.is_shut_ground(city, lane, runs_up, tile)
            || !city.passable(tile, self.sizes.along_the_street.at(runs_up))
    }
    /// A junction with all its arms shut: legal ground it cannot leave, where it stands until nobody sees it go.
    fn is_in_a_pocket(&self, lane: &LaneNow, streets: &Streets<'_>) -> bool {
        streets.pockets.may_hold(lane.place)
            && streets
                .pockets
                .holds(streets.city.world_to_tile(lane.place))
    }
    fn choose_a_lane(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, _roll: f64) {
        self.choose_one(body, streets);
    }
    fn lane_center_here(&self, _city: CityNow<'_>, lane: &LaneNow) -> f64 {
        CrowdLanes::lane_center(self.sizes.street(lane.runs_up), lane.corridor, lane.lane)
    }
    fn enter_at_an_end(
        &mut self,
        body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _along: i64,
    ) -> bool {
        let (least, most) = self.speeds();
        let speed = body.draws().randf_range(least, most);
        let lane = body.lane();
        let onto = CrowdLanes::road_lane(self.sizes.street(lane.runs_up), lane.direction);
        body.enter_a_lane(onto, speed);
        true
    }
    fn entry_room(&self, city: CityNow<'_>, lane: &LaneNow, at_the_foot: bool) -> f64 {
        if !self.is_on_the_main_road(city, lane) {
            return 0.0;
        }
        self.main_road_room(city, at_the_foot)
    }
    fn hide_its_entry(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        if let Some(along) = self.hidden_entry(streets.city, body.lane()) {
            body.stand_along(along, streets);
        }
    }
    fn has_left_the_map(&self, city: CityNow<'_>, lane: &LaneNow, limit: f64) -> bool {
        self.is_past_the_edge(city, lane, limit)
    }
    fn has_room_here(&self, body: &dyn LaneBody, streets: &Streets<'_>) -> bool {
        let lane = body.lane();
        let least_gap = self.sizes.least_gap.at(self.runs_up);
        let traffic = &streets.traffic;
        traffic.has_room_at(lane_key(lane), queue_position(lane), least_gap)
            && self.is_clear_of_a_long_car(lane.place, self.heading(lane), streets.moves)
            && self.can_leave_the_box_it_holds(body, streets)
    }
    fn is_clear_of_crossing_traffic(&self, body: &dyn LaneBody, streets: &Streets<'_>) -> bool {
        body.box_held()
            .is_none_or(|(junction, arms, _)| !streets.traffic.is_held_across(junction, arms))
    }
    fn can_go_on_from_here(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        self.can_come_away_from_here(city, lane)
    }
    fn join_the_back_of_the_queue(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        self.go_behind_the_last(body, streets);
    }
    fn claim_the_road_here(&mut self, body: &dyn LaneBody, streets: &mut Streets<'_>) {
        let lane = body.lane();
        streets.traffic.claim(lane_key(lane), queue_position(lane));
    }
    fn hold_the_box_here(&mut self, body: &dyn LaneBody, streets: &mut Streets<'_>) {
        if let Some((junction, arms, _)) = body.box_held() {
            streets.traffic.hold_box(junction, arms);
        }
    }
    fn on_recycled(&mut self, _body: &mut dyn LaneBody, _streets: &mut Streets<'_>) {
        self.turn = None;
        self.run_up_grew = 0.0;
        self.turn_is_news = false;
        self.before_people = RoadBefore::EMPTY;
        self.has_stood = 0.0;
        self.is_free_but_for_people = false;
        self.speeding_up = false;
        self.her = None;
        self.past_her = PastHerAnswer::NOTHING;
        self.stopped_for_her = false;
        self.has_only_begun = false;
        self.stood_for_her = 0.0;
        self.over_for_her = 0.0;
    }
    /// A car in a turn follows a path that was checked before it began, so nothing of the lane applies to it. One a seal
    /// has caught stands where it is and leaves once nobody sees it.
    fn begin_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) -> bool {
        let rolled = self.velocity(body.lane(), streets) * delta;
        body.picture_goes_on(rolled);
        self.give_way(body, streets, delta);
        if !self.is_in_the_arc(body.lane()) {
            self.berth.keeps = self.over_for_her;
            // One on its line that keeps over for nobody stays there.
            if self.berth != Berth::default() {
                self.berth.drives(body.lane().speed * delta);
            }
            let side = self.curb_side(body.lane());
            body.keep_off_its_line(-side * self.berth.over);
        }
        if self.turn.is_some() {
            self.follow_the_turn(body, streets, delta);
            self.claim_the_turn(body.lane(), streets);
            return true;
        }
        if !self.is_in_a_pocket(body.lane(), streets) {
            return false;
        }
        if body.is_out_of_view(streets) {
            body.ask_to_be_set_down_anew();
        }
        true
    }
    fn paced_velocity(&self, lane: &LaneNow, streets: &Streets<'_>, moving: Vec2) -> Vec2 {
        if self.is_in_a_pocket(lane, streets) {
            return moving * 0.0;
        }
        moving
    }
    /// The brake aims at a point and arrives late, so the step itself is held short of a figure's body ahead, along its lane.
    /// Its speed falls to what the held step covers, so whoever reads it reads a car that stands.
    fn give_way_on_the_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) {
        let moves = &mut *streets.moves;
        if !moves.keepers.has_keepers_for_cars() {
            return;
        }
        let forward = self.heading(body.lane());
        let Some(its_move) = moves.proposed.the_move_mut(body.its_move()) else {
            return;
        };
        let (from, to) = (its_move.stands_at(), its_move.steps_to());
        let step = (to - from).dot(forward);
        if step <= 0.0 {
            return;
        }
        let half = self.sizes.streets.car.half_extents(forward);
        let room = moves.keepers.room_ahead(from, forward, half);
        if room >= step {
            return;
        }
        its_move.step_to(to - forward * (step - room));
        body.limit_speed_to(room / delta);
    }
    fn heading_in_the_arc(&self) -> Vec2 {
        let turn = self.turn.as_ref();
        turn.map_or(Vec2::ZERO, |turn| turn.heading_at(turn.travelled()))
    }
    fn pace_seen_in_the_arc(&self) -> f64 {
        let turn = self.turn.as_ref();
        turn.map_or(1.0, |turn| turn.seen_pace_at(turn.travelled()))
    }
    fn on_a_clear_road(&mut self) {
        self.nowhere_to_turn = false;
        self.waited_to_turn = 0.0;
    }
    fn is_blocked_by_a_figure(&self, lane: &LaneNow, moves: &Moves) -> bool {
        self.road_before_a_parked_figure(lane, moves) < f64::INFINITY
    }
    fn divert(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, delta: f64) {
        self.plan_a_turn(body, streets, delta);
    }
    fn has_nowhere_to_turn(&self) -> bool {
        self.nowhere_to_turn
    }
    /// It is in the other lane now: which side of the road a lane is on goes by the way it is driven.
    fn on_turned_round(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        let lane = body.lane();
        let street = self.sizes.street(lane.runs_up);
        let onto = CrowdLanes::road_lane(street, lane.direction);
        let center = CrowdLanes::lane_center(street, lane.corridor, onto);
        body.step_over_to(onto, center);
        self.claim_the_road_here(body, streets);
    }
    fn forget_the_detour(&mut self) {
        self.berth = Berth::begin_at(0.0);
    }
    fn go_past_her(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &Streets<'_>,
        her: &HerOnTheStreet,
    ) -> PastHerAnswer {
        let answer = self.way_past(body.lane(), streets, her);
        self.tell_of_the_turn(body);
        answer
    }
    fn be_told_of_her(&mut self, answer: PastHerAnswer) {
        self.past_her = answer;
    }
    fn past_her(&self) -> PastHerAnswer {
        self.past_her
    }
    fn be_told_of_the_people(&mut self, road: RoadBefore) {
        self.before_people = road;
    }
    fn be_told_of_the_junction(&mut self, is_free_but_for_people: bool, is_red: bool) {
        self.is_free_but_for_people = is_free_but_for_people;
        self.is_at_red = is_red;
    }
    fn is_kept(&self) -> KeptBy {
        KeptBy {
            for_her: self.stopped_for_her,
            ..KeptBy::default()
        }
    }
    fn waits_for_people(&self) -> bool {
        self.before_people.waits_before_the_junction
    }
    fn has_stood_its_time_already(&mut self, body: &dyn LaneBody) {
        self.stood_at = Some(body.junction_ahead().0);
        self.has_stood = f64::INFINITY;
    }
    fn has_its_turn(&self) -> bool {
        self.is_free_but_for_people && self.has_stood >= STANDS_FOR_PEOPLE
    }
    fn has_stood(&self) -> f64 {
        self.has_stood
    }
    fn road_before_a_figure(&self, lane: &LaneNow, moves: &Moves, reach: f64) -> f64 {
        let edge = self.edge_of_a_figure(lane, moves, reach, Some(FIGURE_LEAD_STEPS));
        if edge == f64::INFINITY {
            return edge;
        }
        edge - self.nose()
    }
    fn sounds_its_horn_at(&mut self, body: &dyn LaneBody, her: Vec2, seconds: f64) -> bool {
        self.sounds_it(body.lane(), her, seconds)
    }
}

#[cfg(test)]
mod tests;
