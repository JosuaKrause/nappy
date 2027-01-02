//! What makes a body a walker. Replaces `src/crowd/walker_strategy.gd` and, of `walker_look.gd`, what goes on from step to
//! step.
//!
//! He keeps to a lane of a sidewalk, turns at junctions by chance, goes round what stands on the sidewalk, steps aside for
//! her and for the figures of the events, stands at a curb, and is looked at in a checkpoint's hut.

use super::curb_ground::CurbGrounds;
use super::curb_wait::{WaitAtTheCurb, is_steering, keep_to_within, steers_by};
use crate::kind::LaneKind;
use crate::walkers::ClearGround;
use base::{
    Cell, Color, GroundShape, Random, StreetId, StreetSection, Vec2,
    crowd_numbers::{
        STEER_SPEED, WALKER_DOOR_COOLDOWN_RADIUS, WALKER_DOOR_HOLD_SECONDS,
        WALKER_DOOR_QUEUE_SPACING, WALKER_DOOR_STOP_DISTANCE, YIELD_HURRY,
    },
    eight_direction,
    floats::{clampf, maxf, signf},
    palette, tuning,
};
use facts::{CityNow, CrowdLanes, GateId, Mover, SeparationPass, Tile, WorldMap};
use ports::{
    CrowdSeen, InALane, InLine, KeptBy, LaneBody, LaneNow, StandingMotion, Streets, WalkerId,
};
use std::rc::Rc;

/// The ground two steps cover, by the pictures of his walk.
const STRIDE: f64 = std::f64::consts::PI / 0.09;
const CROWD_YIELD_LATERAL: f64 = 30.0;
const CROWD_YIELD_LEAD: f64 = 1.4;
const TURN_CHANCE: f64 = 0.35;
const DOOR_QUEUE_MAX: u32 = 2;
/// He goes round a body from so many tiles off; and comes round a corner only where so many are free.
const BODY_SIDESTEP_TILES: i64 = 4;
const BODY_TURN_CLEARANCE_TILES: i64 = 3;
/// The tiles that have to be free before him and behind him together where he is put down.
const ROOM_TO_WALK_TILES: i64 = 4;
const DOOR_PASS_FRACTION: f64 = 0.125;
const DOOR_TURN_BACK_FRACTION: f64 = 0.25;
const FIGURE_NOTICE_SQUARED: f64 = SeparationPass::NOTICE_REACH * SeparationPass::NOTICE_REACH;
/// Half his picture's width, and its height.
const HALF_WIDTH: f64 = 9.0;
const HEIGHT: f64 = 38.0;
/// Below this he is drawn standing; a step that covers less is none; and he waits so many steps with a foot in the air.
const IDLE_SPEED: f64 = 5.0;
const NO_STEP: f64 = 0.15;
const WAITS_IN_MID_STEP: u32 = 6;
/// More steps than any plan has: he himself has nothing to decide.
const AS_LONG_AS_THE_GROUND_LETS_HIM: u32 = 1 << 20;

/// His answer to a hut in his way, drawn as he is set down.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum DoorAnswer {
    Held,
    Passes,
    TurnsBack,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum DoorState {
    Walking,
    Waiting,
    Inspection,
    Emerging,
}

/// Whether a precinct's whole way ahead is shut, and for where he stood and which way he went that was worked out.
#[derive(Clone, Copy, Debug, PartialEq)]
struct WayShut {
    at: Cell,
    runs_up: bool,
    direction: f64,
    is_shut: bool,
}

/// What of his picture goes on from step to step.
#[derive(Clone, Debug)]
struct Look {
    motion: StandingMotion,
    walks: bool,
    held_for: u32,
    heading: Option<Vec2>,
    /// The step he took last while nobody saw him, which way he is made to face as he is seen again.
    unseen_step: Vec2,
    /// He was set down anew: his stride begins again.
    begins_anew: bool,
}

/// A walker: his answer at a hut and his place there, his sidestep, his yield, and the curb he comes to.
#[derive(Clone, Debug)]
pub struct Walker {
    who: WalkerId,
    answer: DoorAnswer,
    state: DoorState,
    hut: Option<GateId>,
    inspection_left: f64,
    refused: Option<GateId>,
    refused_street: Option<StreetId>,
    /// Kept since each tile of a look asks it, through a question that changes nothing: a value beside the answer, and
    /// never read but for where it was worked out.
    way_shut: std::cell::Cell<Option<WayShut>>,
    detour_left: f64,
    goes_round_a_body: bool,
    yields_by_hurrying: bool,
    yield_left: f64,
    curb: WaitAtTheCurb,
    look: Look,
    today: Mover,
    soft_seals: Mover,
    bodies: Mover,
    closed: Mover,
}

impl Walker {
    pub fn new(who: WalkerId, curbs: &Rc<CurbGrounds>, seed: i64) -> Self {
        Self {
            who,
            answer: DoorAnswer::Held,
            state: DoorState::Walking,
            hut: None,
            inspection_left: 0.0,
            refused: None,
            refused_street: None,
            way_shut: std::cell::Cell::new(None),
            detour_left: 0.0,
            goes_round_a_body: false,
            yields_by_hurrying: false,
            yield_left: 0.0,
            curb: WaitAtTheCurb::new(who, curbs, seed),
            look: Look {
                motion: StandingMotion::of(0),
                walks: false,
                held_for: 0,
                heading: None,
                unseen_step: Vec2::ZERO,
                begins_anew: true,
            },
            today: Mover::of(Mover::CLOSED | Mover::SOFT_SEALS | Mover::WALKER_GROUND),
            soft_seals: Mover::of(Mover::SOFT_SEALS),
            bodies: Mover::of(Mover::WALKER_GROUND),
            closed: Mover::of(Mover::CLOSED),
        }
    }

    // ---- his lanes
    fn offsets_at<'a>(city: CityNow<'a>, lane: &LaneNow, along: i64) -> Offsets<'a> {
        CrowdLanes::walkable_offsets(city.map, lane.runs_up, lane.corridor, along)
    }
    /// The lanes he may be on here: a sidewalk's, or in a precinct those it has a little further on.
    fn lanes_that_go_on<'a>(city: CityNow<'a>, lane: &LaneNow, along: i64) -> Offsets<'a> {
        let here = Self::offsets_at(city, lane, along);
        if here.len() == street_of(city, lane).sidewalk_lanes().len() {
            return here;
        }
        Self::offsets_at(
            city,
            lane,
            along + BODY_SIDESTEP_TILES * forward(lane.direction),
        )
    }
    fn band(street: &StreetSection, lane: &LaneNow, offsets: &[i64]) -> Vec2 {
        let footway = footway_of(street, offsets, lane.lane);
        let (Some(first), Some(last)) = (footway.first(), footway.last()) else {
            return Vec2::ONE * street.start_px(lane.corridor);
        };
        Vec2::ONE * street.start_px(lane.corridor)
            + Vec2::new(street.px_of(*first), street.px_of(last + 1))
    }
    fn band_to_step_aside_in(city: CityNow<'_>, lane: &LaneNow) -> Vec2 {
        let along = crossing_of(city, lane).coordinate_at(lane.along());
        Self::band(
            street_of(city, lane),
            lane,
            Self::lanes_that_go_on(city, lane, along),
        )
    }
    fn is_lane_open(&self, city: CityNow<'_>, tile: Cell) -> bool {
        city.passable(tile, self.today) && city.in_bounds(tile) && city.is_street(tile)
    }
    fn scans_tiles(lane: &LaneNow) -> i64 {
        BODY_SIDESTEP_TILES + i64::from(lane.lookahead_tiles)
    }
    /// How many tiles from `from` on, that one first, the lane at `across` is open.
    fn open_tiles_ahead(
        &self,
        streets: &Streets<'_>,
        lane: &LaneNow,
        across: i64,
        from: i64,
        runs_up: bool,
        direction: f64,
    ) -> i64 {
        let city = streets.city;
        let on = forward(direction);
        let scanned = Self::scans_tiles(lane);
        let (first, step) = (tile_of(runs_up, across, from), tile_of(runs_up, 0, on));
        let limit = u32::try_from(scanned + 1).expect("a look is short");
        let clear = streets
            .clear
            .clear_run(ClearGround::WALKER, first - step, step, limit);
        for tiles in i64::from(clear)..=scanned {
            if !self.is_lane_open(city, tile_of(runs_up, across, from + on * tiles)) {
                return tiles;
            }
        }
        scanned + 1
    }

    // ---- his hut
    fn is_inside_a_hut(&self) -> bool {
        self.state == DoorState::Inspection
    }
    fn stops_before_the_hut(&self, streets: &Streets<'_>) -> f64 {
        let place = self
            .hut
            .and_then(|hut| streets.huts.place_of(hut, InLine::Walker(self.who)))
            .unwrap_or(0);
        WALKER_DOOR_STOP_DISTANCE + f64::from(place) * WALKER_DOOR_QUEUE_SPACING
    }
    fn hold_factor(&self, lane: &LaneNow, streets: &Streets<'_>) -> f64 {
        let ahead = lane.hut_ahead.map_or(f64::INFINITY, |(_, ahead)| ahead);
        match self.state {
            DoorState::Inspection => 0.0,
            DoorState::Waiting if ahead <= self.stops_before_the_hut(streets) => 0.0,
            DoorState::Waiting | DoorState::Walking | DoorState::Emerging => 1.0,
        }
    }
    fn considers_the_hut_ahead(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        let ahead = body.lane().hut_ahead;
        let hut = ahead.map(|(hut, _)| hut);
        if self.refused.is_some() && self.refused != hut {
            self.forget_the_refusal(body);
        }
        let Some((hut, distance)) = ahead.filter(|_| self.answer == DoorAnswer::Held) else {
            if self.hut.is_some() {
                self.let_go_of_the_hut(streets);
            }
            return;
        };
        if self.refused == Some(hut) {
            return;
        }
        if self.hut != Some(hut) {
            self.let_go_of_the_hut(streets);
            if streets.huts.committed(hut) > DOOR_QUEUE_MAX {
                self.refuse_the_hut(body, streets, hut);
                return;
            }
            self.hut = Some(hut);
            streets.huts.join(hut, InLine::Walker(self.who));
        }
        if distance <= self.stops_before_the_hut(streets) {
            self.state = DoorState::Waiting;
        }
    }
    fn refuse_the_hut(&mut self, body: &mut dyn LaneBody, streets: &Streets<'_>, hut: GateId) {
        self.refused = Some(hut);
        let city = streets.city;
        let tile = city.world_to_tile(streets.huts.stands_at(hut));
        self.refused_street = city
            .map
            .street_network()
            .segment_containing(tile)
            .map(facts::Segment::key);
        body.look_ahead_afresh();
    }
    fn forget_the_refusal(&mut self, body: &mut dyn LaneBody) {
        self.refused = None;
        self.refused_street = None;
        body.look_ahead_afresh();
    }
    fn comes_out_of_the_hut(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        self.inspection_left = 0.0;
        let Some(hut) = self.hut else {
            self.state = DoorState::Walking;
            return;
        };
        self.state = DoorState::Emerging;
        streets.huts.leave(hut, InLine::Walker(self.who));
        let stands_at = streets.huts.stands_at(hut);
        let (runs_up, direction) = (body.lane().runs_up, body.lane().direction);
        let door = if runs_up {
            stands_at.y()
        } else {
            stands_at.x()
        };
        body.stand_on_its_line(door + WALKER_DOOR_STOP_DISTANCE * direction, streets);
        body.is_drawn_from_here();
        body.look_ahead_afresh();
    }
    fn let_go_of_the_hut(&mut self, streets: &mut Streets<'_>) {
        if let Some(hut) = self.hut.take() {
            streets.huts.leave(hut, InLine::Walker(self.who));
        }
        self.state = DoorState::Walking;
        self.inspection_left = 0.0;
    }

    // ---- out of somebody's way
    fn yield_factor(&self) -> f64 {
        if self.yield_left <= 0.0 {
            1.0
        } else if self.yields_by_hurrying {
            YIELD_HURRY
        } else {
            0.0
        }
    }
    /// The side of `forward` he steps to: the one he is pushed to, or the roomier one where he is pushed to none or his has
    /// no room.
    fn side_to_step_to(city: CityNow<'_>, lane: &LaneNow, away: Vec2) -> Vec2 {
        let forward = lane.heading;
        let mut side = Vec2::new(-forward.y(), forward.x());
        let band = Self::band_to_step_aside_in(city, lane);
        let across = lane.across();
        let is_toward_high = if lane.runs_up { side.x() } else { side.y() } > 0.0;
        let (mut room, mut room_other) = if is_toward_high {
            (band.y() - across, across - band.x())
        } else {
            (across - band.x(), band.y() - across)
        };
        let lean = away.dot(side);
        if lean.abs() < 0.01 {
            return if room >= room_other { side } else { -side };
        }
        if lean < 0.0 {
            side = -side;
            std::mem::swap(&mut room, &mut room_other);
        }
        let wide = street_of(city, lane).axis().size_of(lane.lane);
        if room < wide * 0.5 && room_other > room {
            return -side;
        }
        side
    }

    // ---- what stands on his sidewalk
    /// Out of a precinct he goes on by one of the street's sidewalks, chosen as he comes to its end.
    fn leaves_the_precinct_by_a_sidewalk(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &Streets<'_>,
        here: Cell,
    ) {
        let city = streets.city;
        let lane = body.lane();
        let along = along_of(lane.runs_up, here);
        let street = street_of(city, lane);
        let sidewalks = street.sidewalk_lanes();
        let is_on_a_sidewalk = sidewalks.contains(&lane.lane);
        if is_on_a_sidewalk && Self::offsets_at(city, lane, along).len() == sidewalks.len() {
            return;
        }
        if Self::lanes_that_go_on(city, lane, along).len() != sidewalks.len() {
            return;
        }
        let aims = lane.center + lane.off_its_line;
        let goes_aside = lane.off_its_line != 0.0;
        let keeps_to = if !is_on_a_sidewalk || self.goes_round_a_body {
            self.sidewalk_to_leave_by(streets, lane, along, aims)
        } else {
            lane.lane
        };
        let line = CrowdLanes::walker_lane_center(street, lane.corridor, keeps_to, sidewalks);
        body.step_over_to(keeps_to, line);
        if goes_aside {
            let band = Self::band_to_step_aside_in(city, body.lane());
            keep_to_within(body, aims, band);
        }
    }
    fn sidewalk_to_leave_by(
        &self,
        streets: &Streets<'_>,
        lane: &LaneNow,
        along: i64,
        aims: f64,
    ) -> i64 {
        let city = streets.city;
        let street = street_of(city, lane);
        let nearest = CrowdLanes::nearest_sidewalk(street, lane.corridor, aims);
        if !has_solid_bodies(city) {
            return nearest;
        }
        let mut best = None;
        let mut best_distance = f64::INFINITY;
        for offset in street.sidewalk_lanes() {
            let line = CrowdLanes::lane_center(street, lane.corridor, *offset);
            let distance = (line - aims).abs();
            let across = street.start_of(lane.corridor) + offset;
            if distance < best_distance
                && self.open_tiles_ahead(streets, lane, across, along, lane.runs_up, lane.direction)
                    > BODY_SIDESTEP_TILES
            {
                best = Some(*offset);
                best_distance = distance;
            }
        }
        best.unwrap_or(nearest)
    }
    /// He goes over to the lane of his sidewalk that is free the furthest, while his own is not.
    fn steps_around_a_body(&mut self, body: &mut dyn LaneBody, streets: &Streets<'_>, here: Cell) {
        if self.curb.keeps_his_line() {
            return;
        }
        let city = streets.city;
        if !has_solid_bodies(city) {
            self.stops_going_round_a_body(body);
            return;
        }
        let lane = body.lane();
        let along = along_of(lane.runs_up, here);
        let street = street_of(city, lane);
        let base = street.start_of(lane.corridor);
        let open = |offset: i64| {
            let (runs_up, direction) = (lane.runs_up, lane.direction);
            self.open_tiles_ahead(streets, lane, base + offset, along, runs_up, direction)
        };
        let mut best = lane.lane;
        let mut best_clear = open(lane.lane);
        if best_clear > BODY_SIDESTEP_TILES {
            self.stops_going_round_a_body(body);
            return;
        }
        let offsets = Self::offsets_at(city, lane, along);
        for offset in footway_of(street, offsets, lane.lane) {
            if *offset == lane.lane {
                continue;
            }
            let clear = open(*offset);
            if clear > best_clear {
                best = *offset;
                best_clear = clear;
            }
        }
        if best == lane.lane {
            self.stops_going_round_a_body(body);
            return;
        }
        let band = Self::band(street, lane, offsets);
        let line = CrowdLanes::walker_lane_center(street, lane.corridor, best, offsets);
        keep_to_within(body, line, band);
        self.goes_round_a_body = true;
    }
    fn stops_going_round_a_body(&mut self, body: &mut dyn LaneBody) {
        if self.goes_round_a_body {
            self.goes_round_a_body = false;
            body.keep_off_its_line(0.0);
            self.detour_left = 0.0;
        }
    }
    /// Whether every lane of the sidewalk at `tile` is shut, or in a precinct the whole way ahead.
    fn is_footway_shut(
        &self,
        city: CityNow<'_>,
        lane: &LaneNow,
        runs_up: bool,
        tile: Cell,
    ) -> bool {
        if city.passable(tile, self.bodies) {
            return false;
        }
        let across = i64::from(if runs_up { tile.x } else { tile.y });
        let street = city.map.lattice().streets(runs_up);
        let offset = street.offset_at(across);
        if offset < 0 {
            return false;
        }
        let along = along_of(runs_up, tile);
        let corridor = street.index_at(across);
        let offsets = CrowdLanes::walkable_offsets(city.map, runs_up, corridor, along);
        if !offsets.contains(&offset) {
            return false;
        }
        if offsets.len() != street.sidewalk_lanes().len()
            && runs_up == lane.runs_up
            && corridor == lane.corridor
        {
            return self.is_the_precincts_way_shut(city, lane);
        }
        let base = street.start_of(corridor);
        !footway_of(street, offsets, offset)
            .iter()
            .any(|offset| self.is_lane_open(city, tile_of(runs_up, base + offset, along)))
    }
    fn is_the_precincts_way_shut(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        let at = city.world_to_tile(lane.place);
        let known = self.way_shut.get().filter(|known| {
            known.at == at && known.runs_up == lane.runs_up && known.direction == lane.direction
        });
        if let Some(known) = known {
            return known.is_shut;
        }
        let is_shut = self.finds_no_way_through(city, lane, at);
        self.way_shut.set(Some(WayShut {
            at,
            runs_up: lane.runs_up,
            direction: lane.direction,
            is_shut,
        }));
        is_shut
    }
    /// Row by row from where he stands: which lanes can be come to, spreading sideways through the open ones. Each set of
    /// lanes is a bit for a lane.
    fn finds_no_way_through(&self, city: CityNow<'_>, lane: &LaneNow, at: Cell) -> bool {
        let on = forward(lane.direction);
        let from = along_of(lane.runs_up, at);
        let across = i64::from(if lane.runs_up { at.x } else { at.y });
        let street = street_of(city, lane);
        let base = street.start_of(lane.corridor);
        let wide = street.width();
        let open_in = |row: i64| {
            (0..wide)
                .filter(|l| self.is_lane_open(city, tile_of(lane.runs_up, base + l, row)))
                .fold(0_u64, |open, l| open | 1 << l)
        };
        let spread = |mut reached: u64, open: u64| loop {
            let grown = reached | (reached << 1 | reached >> 1) & open;
            if grown == reached {
                return reached;
            }
            reached = grown;
        };
        let mut his = across - base;
        if his < 0 || his >= wide {
            his = lane.lane;
        }
        let all = (1_u64 << wide) - 1;
        let open = open_in(from);
        if open & 1 << his == 0 {
            return false;
        }
        let mut reached = spread(1 << his, open);
        let mut has_met_a_body = false;
        for tiles in 1..=Self::scans_tiles(lane) {
            let row = from + on * tiles;
            if Self::offsets_at(city, lane, row).len() == street.sidewalk_lanes().len() {
                return false;
            }
            let open = open_in(row);
            let is_any_blocked = open != all;
            if !is_any_blocked && has_met_a_body {
                return false;
            }
            has_met_a_body |= is_any_blocked;
            if reached & open == 0 {
                return true;
            }
            reached = spread(reached & open, open);
        }
        false
    }

    // ---- round the corner
    fn is_never_a_street(city: CityNow<'_>, tile: Cell) -> bool {
        !city.in_bounds(tile) || !city.is_street(tile)
    }
    /// Whether the street that crosses his goes on `direction` ways.
    fn has_an_arm(city: CityNow<'_>, lane: &LaneNow, direction: f64) -> bool {
        let on = direction * lane.lookahead;
        let off = if lane.runs_up {
            Vec2::new(on, 0.0)
        } else {
            Vec2::new(0.0, on)
        };
        !Self::is_never_a_street(city, city.world_to_tile(lane.place + off))
    }
    fn considers_turning(&mut self, body: &mut dyn LaneBody, streets: &Streets<'_>) {
        let city = streets.city;
        let lane = body.lane();
        let crossing = CrowdLanes::corridor_at(crossing_of(city, lane), lane.along());
        if crossing < 0 {
            if lane.junction.is_some() {
                body.be_in_junction(None);
            }
            return;
        }
        if lane.junction == Some(crossing) {
            return;
        }
        body.be_in_junction(Some(crossing));
        if body.draws().randf() >= TURN_CHANCE {
            return;
        }
        let mut turning = toss(body.draws());
        if !Self::has_an_arm(city, body.lane(), turning) {
            turning = -turning;
            if !Self::has_an_arm(city, body.lane(), turning) {
                return;
            }
        }
        if let Some(sidewalk) = self.sidewalk_after_a_turn(streets, body.lane(), crossing, turning)
        {
            self.turns_into(body, city, crossing, turning, sidewalk);
        }
    }
    /// The lane he comes round the corner into, `None` where there is no room to come round.
    fn sidewalk_after_a_turn(
        &self,
        streets: &Streets<'_>,
        lane: &LaneNow,
        corridor: i64,
        direction: f64,
    ) -> Option<i64> {
        let city = streets.city;
        let runs_up = !lane.runs_up;
        let (across, along) = (lane.along(), lane.across());
        let street = city.map.lattice().streets(runs_up);
        let nearest = CrowdLanes::nearest_sidewalk(street, corridor, across);
        if !has_solid_bodies(city) {
            return Some(nearest);
        }
        let along = city
            .map
            .lattice()
            .cross_streets(runs_up)
            .coordinate_at(along);
        let offsets = CrowdLanes::walkable_offsets(city.map, runs_up, corridor, along);
        if !offsets.contains(&nearest) {
            return Some(nearest);
        }
        let base = street.start_of(corridor);
        let open = |offset: i64| {
            self.open_tiles_ahead(streets, lane, base + offset, along, runs_up, direction)
        };
        let mut best = nearest;
        let mut best_clear = open(nearest);
        if best_clear > BODY_SIDESTEP_TILES {
            return Some(nearest);
        }
        if best_clear < BODY_TURN_CLEARANCE_TILES {
            return None;
        }
        for offset in footway_of(street, offsets, nearest) {
            let clear = open(*offset);
            if clear > best_clear {
                best = *offset;
                best_clear = clear;
            }
        }
        Some(best)
    }
    fn turns_into(
        &mut self,
        body: &mut dyn LaneBody,
        city: CityNow<'_>,
        corridor: i64,
        direction: f64,
        sidewalk: i64,
    ) {
        let lane = body.lane();
        let from = lane.corridor;
        let into = LaneNow {
            runs_up: !lane.runs_up,
            corridor,
            lane: sidewalk,
            direction,
            ..lane.clone()
        };
        let center = self.lane_center_here(city, &into);
        body.turn_into(in_a_lane(&into), center, from);
        self.forget_the_detour();
    }
}

type Offsets<'a> = &'a [i64];

fn street_of<'a>(city: CityNow<'a>, lane: &LaneNow) -> &'a StreetSection {
    city.map.lattice().streets(lane.runs_up)
}
fn crossing_of<'a>(city: CityNow<'a>, lane: &LaneNow) -> &'a StreetSection {
    city.map.lattice().cross_streets(lane.runs_up)
}
fn in_a_lane(lane: &LaneNow) -> InALane {
    InALane {
        runs_up: lane.runs_up,
        corridor: lane.corridor,
        lane: lane.lane,
        direction: lane.direction,
        speed: lane.speed,
    }
}
/// The old `signi(int(direction))`.
fn forward(direction: f64) -> i64 {
    (direction as i64).signum()
}
fn tile_of(runs_up: bool, across: i64, along: i64) -> Cell {
    let (across, along) = (
        i32::try_from(across).expect("a city's tiles are few"),
        i32::try_from(along).expect("a city's tiles are few"),
    );
    if runs_up {
        Cell::new(across, along)
    } else {
        Cell::new(along, across)
    }
}
fn along_of(runs_up: bool, tile: Cell) -> i64 {
    i64::from(if runs_up { tile.y } else { tile.x })
}
/// The lanes of the one sidewalk `offset` is on; in a precinct all there are.
fn footway_of<'a>(street: &StreetSection, offsets: &'a [i64], offset: i64) -> &'a [i64] {
    if offsets.len() != street.sidewalk_lanes().len() {
        return offsets;
    }
    let near = usize::try_from(street.road_start())
        .unwrap_or(0)
        .min(offsets.len());
    if offset < street.road_start() {
        &offsets[..near]
    } else {
        &offsets[near..]
    }
}
fn has_solid_bodies(city: CityNow<'_>) -> bool {
    !city.obstructed_tiles().is_empty()
}
fn toss(draws: &mut Random) -> f64 {
    if draws.randf() < 0.5 { 1.0 } else { -1.0 }
}
/// One of these, drawn; nothing is drawn less where there is none.
fn one_of(draws: &mut Random, offsets: &[i64]) -> i64 {
    let last = i64::try_from(offsets.len()).expect("a few lanes") - 1;
    let which = draws.randi_range(0, last);
    usize::try_from(which)
        .ok()
        .and_then(|which| offsets.get(which))
        .copied()
        .unwrap_or(0)
}

impl LaneKind for Walker {
    fn mover(&self) -> Mover {
        self.today
    }
    fn shape(&self) -> GroundShape {
        GroundShape::point(7.0)
    }
    fn run_along(&mut self, _runs_up: bool) {}
    fn nose(&self) -> f64 {
        0.0
    }
    fn speeds(&self) -> (f64, f64) {
        let speeds = tuning::PEDESTRIAN_SPEED;
        (speeds.x(), speeds.y())
    }
    fn stride_length(&self) -> f64 {
        STRIDE
    }
    fn picture_reach(&self, runs_up: bool) -> f64 {
        if runs_up { HEIGHT } else { HALF_WIDTH }
    }
    fn coats(&self) -> &[Color] {
        palette::COATS
    }
    fn clear_ground_kind(&self, _runs_up: bool) -> i64 {
        ClearGround::WALKER
    }

    fn dress(&mut self, seen: &mut CrowdSeen, roll: i64) {
        // Whoever is dressed as he is put down begins his picture first and is given his waits after it: begun once more, his
        // first stand would be another.
        self.begin_its_picture_anew(seen);
        seen.dress = roll;
        self.look.motion = StandingMotion::of(roll);
        seen.stands = self.look.motion.now();
    }
    fn begin_its_picture_anew(&mut self, seen: &mut CrowdSeen) {
        if std::mem::take(&mut self.look.begins_anew) {
            seen.travelled = 0.0;
            seen.covered_last_step = 0.0;
            self.look.motion.begin();
            self.look.held_for = 0;
            self.look.unseen_step = Vec2::ZERO;
            seen.stands = self.look.motion.now();
        }
    }
    fn go_on_in_its_picture(&mut self, seen: &mut CrowdSeen, covered: Vec2, is_seen: bool) {
        self.begin_its_picture_anew(seen);
        if is_seen {
            let ground = covered.dot(eight_direction::way(i64::from(seen.way)));
            seen.travelled += ground;
            seen.covered_last_step = ground;
            self.look.held_for = if ground.abs() > NO_STEP {
                0
            } else {
                self.look.held_for + 1
            };
            if !self.look.walks {
                self.look.motion.run_on(1.0 / f64::from(TICKS_PER_SECOND));
            }
        } else if covered.length_squared() <= NO_STEP * NO_STEP {
            self.look.held_for += 1;
        } else {
            self.look.held_for = 0;
            self.look.walks = true;
            self.look.unseen_step = covered;
        }
    }
    fn face_in_its_picture(&mut self, seen: &mut CrowdSeen, lane: &LaneNow, is_seen: bool) {
        if is_seen || self.look.held_for > 0 {
            self.look.face(seen, heads(lane, seen.velocity));
        }
        seen.is_standing = !self.look.walks;
        seen.stands = self.look.motion.now();
    }

    fn lane_offsets(&self, city: CityNow<'_>, lane: &LaneNow, along: i64) -> Vec<i64> {
        Self::offsets_at(city, lane, along).to_vec()
    }
    fn may_be_placed_on(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool {
        city.tile_at(tile) != base::TileType::Road
            && Self::lanes_that_go_on(city, lane, along_of(lane.runs_up, tile)).contains(&lane.lane)
    }
    fn may_be_rolled_onto(&self, city: CityNow<'_>, _lane: &LaneNow, tile: Cell) -> bool {
        !Tile::is_road(city.tile_at(tile))
    }
    /// Between two things nearer together than `ROOM_TO_WALK_TILES` he would go to and fro on a tile or two for as long as
    /// he is there. A way that leaves the cut-out piece of the city is free.
    fn can_go_on_from_here(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        let here = city.world_to_tile(lane.place);
        let across = i64::from(if lane.runs_up { here.x } else { here.y });
        let along = along_of(lane.runs_up, here);
        let free = |direction: f64| {
            let going = LaneNow {
                direction,
                ..lane.clone()
            };
            let tiles = (1..=ROOM_TO_WALK_TILES).take_while(|tiles| {
                let tile = tile_of(lane.runs_up, across, along + forward(direction) * tiles);
                city.is_cut_off(tile) || !self.cannot_go_on(city, &going, lane.runs_up, tile)
            });
            tiles.count()
        };
        i64::try_from(free(1.0) + free(-1.0)).expect("a few tiles") >= ROOM_TO_WALK_TILES
    }
    fn may_stand_on(&self, city: CityNow<'_>, _lane: &LaneNow, tile: Cell) -> bool {
        self.is_lane_open(city, tile) && !self.is_street_shut_at(city, tile)
    }
    fn cannot_go_on(&self, city: CityNow<'_>, lane: &LaneNow, runs_up: bool, tile: Cell) -> bool {
        Self::is_never_a_street(city, tile)
            || !city.passable(tile, self.closed)
            || self.is_street_shut_at(city, tile)
            || !city.passable(tile, self.soft_seals)
            || self.is_footway_shut(city, lane, runs_up, tile)
    }
    fn is_shut_by_a_hold(&self) -> bool {
        false
    }
    fn is_shut_by_the_door(&self, street: StreetId) -> bool {
        self.answer == DoorAnswer::TurnsBack || self.refused_street == Some(street)
    }

    fn draw_its_answer_to_a_hut(&mut self, draws: &mut Random) {
        let roll = draws.randf();
        self.answer = if roll < DOOR_PASS_FRACTION {
            DoorAnswer::Passes
        } else if roll < DOOR_PASS_FRACTION + DOOR_TURN_BACK_FRACTION {
            DoorAnswer::TurnsBack
        } else {
            DoorAnswer::Held
        };
    }
    fn choose_a_lane(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, roll: f64) {
        let runs_up = roll < 0.5;
        let corridors = streets.field.corridors(runs_up, None);
        let corridor = if streets.field.weighs_walkers_uniformly() {
            body.draws().randi_range(corridors.0, corridors.1)
        } else {
            CrowdLanes::pick_corridor_in_range(
                body.draws(),
                streets.city.map,
                runs_up,
                Cell::new(
                    i32::try_from(corridors.0).expect("a city has few streets"),
                    i32::try_from(corridors.1).expect("a city has few streets"),
                ),
                false,
            )
        };
        self.choose_a_lane_of(body, streets, runs_up, corridor);
    }
    fn choose_a_lane_of(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        runs_up: bool,
        corridor: i64,
    ) {
        let place = body.lane().place;
        let along = if runs_up { place.y() } else { place.x() };
        let map = streets.city.map;
        let along = map.lattice().cross_streets(runs_up).coordinate_at(along);
        let offsets = CrowdLanes::walkable_offsets(map, runs_up, corridor, along);
        let lane = one_of(body.draws(), offsets);
        let direction = toss(body.draws());
        let speeds = tuning::PEDESTRIAN_SPEED;
        let speed = body.draws().randf_range(speeds.x(), speeds.y());
        body.start_in_a_lane(InALane {
            runs_up,
            corridor,
            lane,
            direction,
            speed,
        });
    }
    fn lane_center_here(&self, city: CityNow<'_>, lane: &LaneNow) -> f64 {
        let along = crossing_of(city, lane).coordinate_at(lane.along());
        CrowdLanes::walker_lane_center(
            street_of(city, lane),
            lane.corridor,
            lane.lane,
            Self::offsets_at(city, lane, along),
        )
    }
    fn enter_at_an_end(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        along: i64,
    ) -> bool {
        let offsets = Self::offsets_at(streets.city, body.lane(), along);
        if offsets.is_empty() {
            return false;
        }
        let lane = one_of(body.draws(), offsets);
        let speeds = tuning::PEDESTRIAN_SPEED;
        let speed = body.draws().randf_range(speeds.x(), speeds.y());
        body.enter_a_lane(lane, speed);
        true
    }
    fn has_left_the_map(&self, _city: CityNow<'_>, lane: &LaneNow, limit: f64) -> bool {
        let room = tuning::TILE_SIZE as f64;
        let along = lane.along();
        along < -room || along > limit + room
    }
    fn on_recycled(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        self.look.begins_anew = true;
        self.let_go_of_the_hut(streets);
        self.forget_the_refusal(body);
        self.curb.let_go(body, streets);
        self.draw_its_answer_to_a_hut(body.draws());
    }

    fn begin_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) -> bool {
        if self.detour_left > 0.0 {
            self.detour_left = maxf(0.0, self.detour_left - delta);
            if self.detour_left <= 0.0 && !self.goes_round_a_body {
                body.keep_off_its_line(0.0);
            }
        }
        self.yield_left = maxf(0.0, self.yield_left - delta);
        self.curb.hear_of_the_cars(streets);
        let may_steer = self.detour_left <= 0.0 && !self.goes_round_a_body;
        self.curb
            .advance(body, streets, delta, may_steer, self.yield_left <= 0.0);
        if self.detour_left <= 0.0 && self.yield_left <= 0.0 && self.curb.rests() {
            return true;
        }
        self.is_inside_a_hut()
    }
    fn is_kept(&self) -> KeptBy {
        KeptBy {
            at_a_hut: self.state != DoorState::Walking,
            inside_a_hut: self.is_inside_a_hut(),
            at_a_curb: self.curb.holds(),
            for_her: false,
        }
    }
    fn hear_of_the_cars(&mut self, streets: &Streets<'_>) {
        self.curb.hear_of_the_cars(streets);
    }
    fn paced(&self, lane: &LaneNow, streets: &Streets<'_>, speed: f64) -> f64 {
        if self.curb.holds() {
            return speed * self.curb.goes();
        }
        speed * self.yield_factor() * self.hold_factor(lane, streets)
    }
    fn paced_velocity(&self, lane: &LaneNow, streets: &Streets<'_>, moving: Vec2) -> Vec2 {
        if self.curb.holds() {
            return if self.curb.turns_to_the_road() {
                moving
            } else {
                moving * self.curb.goes()
            };
        }
        moving * self.yield_factor() * self.hold_factor(lane, streets)
    }
    fn give_way_on_the_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) {
        let at = body.lane().place;
        let its_move = body.its_move();
        let mut is_near = false;
        for which in 0..streets.moves.keepers.walker_keepers_near(at).len() {
            let keeper = &streets.moves.keepers.walker_keepers_near(at)[which];
            let (there, step) = (keeper.at(), keeper.step());
            if there.distance_squared_to(at) > FIGURE_NOTICE_SQUARED {
                continue;
            }
            is_near = true;
            self.make_way_for(body, streets, there, step / delta);
        }
        if !is_near {
            return;
        }
        let (keepers, moves) = (&streets.moves.keepers, &streets.moves.proposed);
        if !keepers.touches_one_of(moves, keepers.walker_keepers_near(at), its_move) {
            return;
        }
        let Some(steps_to) = moves.the_move(its_move).map(facts::MoveProposal::steps_to) else {
            return;
        };
        let city = streets.city;
        let forward = body.lane().heading;
        let side = Self::side_to_step_to(city, body.lane(), Vec2::ZERO);
        let mut cleared = keepers.clear_of_the_keepers(moves, its_move, side);
        if cleared == steps_to {
            return;
        }
        let mut away = (cleared - steps_to).normalized();
        if self.may_stand_on(city, body.lane(), city.world_to_tile(cleared)) {
            if away.dot(forward).abs() > 0.5 {
                away = Self::side_to_step_to(city, body.lane(), away);
            }
        } else {
            cleared = keepers.clear_along(moves, its_move, forward);
            away = (cleared - steps_to).normalized();
            if away.dot(forward) <= 0.0 && !keepers.overlaps_one_standing(moves, its_move) {
                return;
            }
        }
        if let Some(its_move) = streets.moves.proposed.the_move_mut(its_move) {
            its_move.step_to(cleared);
        }
        // Whatever is said of its lane ends the plan, the lane it is in too.
        let (lane, center) = (body.lane().lane, body.lane().center);
        body.step_over_to(lane, center);
        if away != Vec2::ZERO {
            self.step_aside(
                body,
                streets,
                away,
                tuning::BUMP_STEP_ASIDE,
                tuning::BUMP_STEP_ASIDE_TIME,
            );
        }
    }
    fn after_the_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        covered: Vec2,
    ) {
        self.considers_turning(body, streets);
        body.picture_goes_on(covered);
    }
    fn on_a_new_look(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, at: Cell) {
        self.way_shut.set(None);
        self.leaves_the_precinct_by_a_sidewalk(body, streets, at);
        self.steps_around_a_body(body, streets, at);
    }
    /// He turns round before what he cannot pass, or off where he stands on a corner.
    fn divert(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, _delta: f64) {
        let city = streets.city;
        let lane = body.lane();
        let section = crossing_of(city, lane);
        let crossing = CrowdLanes::corridor_at(section, lane.along());
        if crossing < 0 {
            body.ask_to_turn_round();
            return;
        }
        let offset = section.offset_at(section.coordinate_at(lane.along()));
        if offset < 0 || section.is_road(offset) {
            if lane.blocked_in.is_some_and(|tiles| tiles <= 1) {
                body.ask_to_turn_round();
            }
            return;
        }
        let first = toss(body.draws());
        let turning = [first, -first]
            .into_iter()
            .find(|turning| Self::has_an_arm(city, body.lane(), *turning));
        let Some(turning) = turning else {
            body.ask_to_turn_round();
            return;
        };
        let sidewalk = self
            .sidewalk_after_a_turn(streets, body.lane(), crossing, turning)
            .unwrap_or_else(|| {
                let street = city.map.lattice().streets(!body.lane().runs_up);
                CrowdLanes::nearest_sidewalk(street, crossing, body.lane().along())
            });
        self.turns_into(body, city, crossing, turning, sidewalk);
    }
    fn on_turned_round(&mut self, _body: &mut dyn LaneBody, _streets: &mut Streets<'_>) {}
    fn forget_the_detour(&mut self) {
        self.detour_left = 0.0;
        self.yield_left = 0.0;
        self.goes_round_a_body = false;
        self.curb.look_at_once();
    }
    fn steps_ahead(&mut self, lane: &LaneNow, streets: &Streets<'_>) -> u32 {
        let crossing = CrowdLanes::corridor_at(crossing_of(streets.city, lane), lane.along());
        let is_busy = self.detour_left > 0.0
            || self.yield_left > 0.0
            || self.state != DoorState::Walking
            || self.hut.is_some()
            || self.refused.is_some()
            || lane.hut_ahead.is_some()
            || (crossing >= 0).then_some(crossing) != lane.junction
            || is_steering(lane);
        if is_busy {
            0
        } else {
            AS_LONG_AS_THE_GROUND_LETS_HIM
        }
    }
    fn is_quiet_for(&self, lane: &LaneNow, streets: &Streets<'_>) -> u32 {
        self.curb.is_quiet_for(lane, streets)
    }
    fn let_steps_pass(&mut self, steps: u32) {
        self.curb.let_steps_pass(steps);
    }

    fn make_way_for(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        at: Vec2,
        going: Vec2,
    ) {
        if going == Vec2::ZERO {
            return;
        }
        self.curb.hear_of_the_cars(streets);
        let lane = body.lane();
        let offset = lane.place - at;
        let way = going.normalized();
        if offset.dot(way) <= 0.0 || offset.length() > tuning::CROWD_YIELD_DISTANCE {
            return;
        }
        let relative = self.paced_velocity(lane, streets, lane.heading * lane.speed) - going;
        let speed_squared = relative.length_squared();
        if speed_squared < 1.0 {
            return;
        }
        let closest = clampf(-offset.dot(relative) / speed_squared, 0.0, CROWD_YIELD_LEAD);
        if (offset + relative * closest).length() > CROWD_YIELD_LATERAL {
            return;
        }
        if (way.y().abs() >= way.x().abs()) != lane.runs_up {
            let comes_by = if lane.runs_up {
                at.y() + going.y() * closest
            } else {
                at.x() + going.x() * closest
            };
            if self.curb.makes_room(lane, streets.curbs, comes_by) {
                return;
            }
        }
        let side = Vec2::new(-way.y(), way.x());
        let lateral = offset.dot(side);
        let away = if lateral.abs() < tuning::BUMP_CLEAR_RADIUS {
            lane.heading
        } else if lateral >= 0.0 {
            side
        } else {
            -side
        };
        self.step_aside(
            body,
            streets,
            away,
            tuning::BUMP_STEP_ASIDE,
            tuning::BUMP_STEP_ASIDE_TIME,
        );
    }
    fn step_aside(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        away: Vec2,
        distance: f64,
        seconds: f64,
    ) {
        self.curb.hear_of_the_cars(streets);
        let runs_up = body.lane().runs_up;
        let of = |away: Vec2| {
            if runs_up {
                (away.x(), away.y())
            } else {
                (away.y(), away.x())
            }
        };
        let (mut across, mut along) = of(away);
        let is_over = self.curb.is_over() && !self.curb.thinks_again(body, streets);
        let city = streets.city;
        if across.abs() < along.abs() && self.curb.holds() {
            across = of(Self::side_to_step_to(city, body.lane(), away)).0;
            along = 0.0;
        }
        if across.abs() >= along.abs() {
            let lane = body.lane();
            let band = Self::band_to_step_aside_in(city, lane);
            let line = lane.center + lane.off_its_line + signf(across) * distance;
            keep_to_within(body, line, band);
            self.detour_left = maxf(self.detour_left, seconds);
            self.curb.look_at_once();
            return;
        }
        if is_over {
            return;
        }
        self.yields_by_hurrying = signf(along) == signf(body.lane().direction);
        self.yield_left = maxf(self.yield_left, seconds);
    }
    fn keep_in_the_huts_line(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) {
        match self.state {
            DoorState::Inspection => {
                self.inspection_left -= delta;
                if self.inspection_left <= 0.0 {
                    self.comes_out_of_the_hut(body, streets);
                }
            }
            DoorState::Emerging => {
                let is_away = self.hut.is_none_or(|hut| {
                    body.lane().place.distance_to(streets.huts.stands_at(hut))
                        > WALKER_DOOR_COOLDOWN_RADIUS
                });
                if is_away {
                    self.hut = None;
                    self.state = DoorState::Walking;
                }
            }
            DoorState::Waiting => match self.hut {
                Some(hut) if body.lane().hut_ahead.map(|(ahead, _)| ahead) == Some(hut) => {
                    if streets.huts.admit(hut, InLine::Walker(self.who)) {
                        self.state = DoorState::Inspection;
                        self.inspection_left = WALKER_DOOR_HOLD_SECONDS;
                        body.stand_at(streets.huts.stands_at(hut), streets);
                    }
                }
                _ => self.let_go_of_the_hut(streets),
            },
            DoorState::Walking => self.considers_the_hut_ahead(body, streets),
        }
    }
    fn is_held_at_a_hut(&self) -> bool {
        self.is_inside_a_hut()
    }
}

const TICKS_PER_SECOND: u32 = 30;

/// Where he heads on the picture: as he goes, and across to his line.
fn heads(lane: &LaneNow, velocity: Vec2) -> Vec2 {
    let off = steers_by(lane);
    if off == 0.0 {
        return velocity;
    }
    let across = signf(off) * STEER_SPEED;
    velocity
        + if lane.runs_up {
            Vec2::new(across, 0.0)
        } else {
            Vec2::new(0.0, across)
        }
}

impl Look {
    fn face(&mut self, seen: &mut CrowdSeen, heading: Vec2) {
        let turned = |way: u8, heading: Vec2| {
            u8::try_from(eight_direction::update(i64::from(way), heading, IDLE_SPEED))
                .expect("one of eight ways")
        };
        if self.unseen_step != Vec2::ZERO {
            seen.way = turned(seen.way, self.unseen_step * f64::from(TICKS_PER_SECOND));
            self.unseen_step = Vec2::ZERO;
            self.heading = None;
        }
        if self.heading != Some(heading) {
            self.heading = Some(heading);
            seen.way = turned(seen.way, heading);
        }
        let stands = heading.length() <= IDLE_SPEED || self.held_for > WAITS_IN_MID_STEP;
        if stands && self.walks {
            self.motion.begin();
        }
        self.walks = !stands;
    }
}

#[cfg(test)]
mod tests;
