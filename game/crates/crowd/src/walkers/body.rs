//! A body of the crowd, on foot or a car: its lane, its look ahead, its held step, its placements and its plan. Replaces
//! `src/crowd/lane_mover.gd` and what of `crowd_agent.gd` is no picture.

use super::lane_plan::LanePlan;
use crate::keeper::Excitement;
use crate::kind::LaneKind;
use base::{
    Cell, Color, GroundShape, HerGround, Random, Rect, StreetLattice, StreetSection, Vec2,
    crowd_numbers::{self, STEER_SPEED},
    floats::{clampf, maxf, minf, move_toward, signf},
    tuning,
};
use facts::{
    CityNow, CrowdLanes, GateId, LaneRun, MoveId, MoveProposal, Mover, Moves, RoadShare, WorldMap,
};
use ports::{
    AllThatLands, Burst, BurstLeft, CrowdBody, CrowdField, CrowdId, CrowdSeen, CrowdView, Gives,
    HerOnTheStreet, InALane, KeptBy, Landed, LaneBody, LaneBodyNow, LaneKey, LaneNow, Leader,
    PastHerAnswer, RoadBefore, Seat, SetDown, StandsNow, Streets, TurnNow,
};
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// How far outside the field one may come in. A band and no point, or all who come into a lane stand on one place.
const ENTRY_SPREAD: f64 = 420.0;
/// The rolls for a place to come in at, and the most where none of those would do.
const ENTRY_ROLLS: u32 = 6;
const ENTRY_ROLLS_AT_MOST: u32 = 24;
/// The rolls for a place on a stretch of street, and the streets and places tried as a day begins.
const SEAT_ROLLS: u32 = 6;
const STREETS_TRIED: u32 = 4;
const PLACES_TRIED: u32 = 24;
const STRETCH_ROLLS: u32 = 8;
/// How far past its middle a body's picture may reach, for whether it is beyond every view.
const ENTRY_PICTURE_ROOM: f64 = 2.0 * tuning::TILE_SIZE as f64;
/// All that is ever drawn of one round its place: its picture, its shadow and the caret over it.
const DRAWN_ABOVE: f64 = 58.0 + 10.0 + 15.0 * 1.65 + 4.0;
/// What stops a walker whom she pushes: all that stops his own step, but no post.
const PUSHED: i64 = Mover::GROUND | Mover::CLOSED | Mover::SOFT_SEALS | Mover::WALKER_GROUND;
/// More tiles, and more steps, than any look or plan reaches.
const NOTHING_AHEAD: u32 = 1 << 20;

/// Whether nobody sees one who stands at `at` with its nose so far before it. Asked where it is needed and never kept, since
/// the field and the view move while a body stands.
pub fn is_out_of_view(at: Vec2, nose: f64, field: &dyn CrowdField, view: &CrowdView) -> bool {
    if field.has_stretch() {
        return view.is_beyond(at, ENTRY_PICTURE_ROOM, field.looks_at());
    }
    at.distance_to(field.looks_at()) > tuning::OUT_OF_SIGHT + nose
}

/// How far a body looks ahead, in tiles and in px: the widest street and a tile of the block beyond it, so that a look from
/// anywhere in a junction reaches the street behind it.
pub fn tiles_looked_ahead(lattice: &StreetLattice) -> u32 {
    u32::try_from(lattice.widest_street() + 1).expect("a street has a width")
}
pub fn looks_ahead(lattice: &StreetLattice) -> f64 {
    lattice.up().width_px().max(lattice.across().width_px()) + tuning::TILE_SIZE as f64
}

/// A lane that is nowhere, to be filled.
pub fn nowhere() -> LaneNow {
    LaneNow {
        place: Vec2::ZERO,
        heading: Vec2::RIGHT,
        runs_up: false,
        corridor: 0,
        lane: 0,
        direction: 1.0,
        center: 0.0,
        off_its_line: 0.0,
        speed: 60.0,
        cruise: 60.0,
        junction: None,
        turn: None,
        run_up: 0.0,
        has_just_turned_in: false,
        lookahead: 0.0,
        lookahead_tiles: 0,
        blocked_in: None,
        gap_ahead: f64::INFINITY,
        leader_speed: 0.0,
        junction_hold: f64::INFINITY,
        gate_hold: f64::INFINITY,
        hut_ahead: None,
    }
}

/// The body with its kind, which is lent the core and never this.
pub struct Body {
    core: Core,
    kind: Box<dyn LaneKind>,
}

/// All of a body but its kind: `ports::LaneBody`.
///
/// **What hangs on the kind is brought up to date once the kind's call has returned** ([`Body::settle`]): its nose, its
/// shape, the way it is turned on an arc. A kind that turns its body in a call reckons with its own until then.
#[derive(Clone, Debug)]
struct Core {
    id: CrowdId,
    lattice: Rc<StreetLattice>,
    its_move: MoveId,
    draws: Random,
    lane: LaneNow,
    now: LaneBodyNow,
    seen: CrowdSeen,
    /// The color it was given, before what its dress makes of it.
    coat: Color,
    nose: f64,
    /// It runs the other way since its kind was asked for its sizes.
    is_faced_anew: bool,
    /// The tile it asked its map about last and that tile's ground, so that a place still in it is one look at a box.
    tile: Cell,
    tile_ground: Rect,
    next_box: std::cell::Cell<Option<NextBox>>,
    /// What its look ahead was worked out for, `None` where it has to look anew.
    looked: Option<Looked>,
    is_held_by_a_body: bool,
    /// The junction it turned in, for as long as some of it is still inside.
    turned_in: Option<Cell>,
    /// What it still owes its last turning round, in seconds.
    turn_back_hold: f64,
    plan: LanePlan,
    /// What its picture is to go on by, said by the kind in its call.
    rolled: Option<Vec2>,
    asks_to_turn_round: bool,
    asks_to_be_set_down_anew: bool,
    is_held_back: bool,
    /// Where the last step left it, for one that was moved since, a car back in its queue or a walker out of her way: its
    /// picture glides on from there and does not jump.
    was_moved_from: Option<Vec2>,
    /// The last picture did not have it.
    is_unseen: bool,
    is_touched: bool,
    excitement: Excitement,
}

/// The junction box ahead and its near edge, for as long as it stands on the same tile and goes the same way.
#[derive(Clone, Copy, Debug, PartialEq)]
struct NextBox {
    index: i64,
    near_edge: f64,
    from: f64,
    to: f64,
    direction: f64,
}

/// The tile, the way and the bodies of today a look was taken for.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Looked {
    at: Cell,
    runs_up: bool,
    direction: f64,
    bodies: i64,
}

/// The lane and the place one roll settled on, kept so that a worse roll after it can be given up for it. A roll cannot be
/// made again: it moves the draws on.
#[derive(Clone, Copy, Debug)]
struct Placement {
    lane: InALane,
    center: f64,
    place: Vec2,
}

impl Core {
    fn crossing(&self) -> &StreetSection {
        self.lattice.cross_streets(self.lane.runs_up)
    }
    fn street(&self) -> &StreetSection {
        self.lattice.streets(self.lane.runs_up)
    }
    fn at(&self, along: f64, across: f64) -> Vec2 {
        crowd_numbers::world(self.lane.runs_up, along, across)
    }
    fn straight_on(&self) -> Vec2 {
        self.at(self.lane.direction, 0.0)
    }

    fn end_the_plan(&mut self) {
        self.plan.end();
    }
    /// Something outside its step is about to move it, for the first time since its last one or again.
    fn is_moved_from_here(&mut self) {
        self.was_moved_from.get_or_insert(self.lane.place);
    }
    /// It stands here, outside its step, and so does its move.
    fn put(&mut self, at: Vec2, moves: &mut Moves) {
        self.lane.place = at;
        if let Some(its_move) = moves.proposed.the_move_mut(self.its_move) {
            its_move.place(at);
        }
        self.end_the_plan();
    }
    fn set_along(&mut self, along: f64, moves: &mut Moves) {
        let place = self.lane.place;
        let at = if self.lane.runs_up {
            Vec2::new(place.x(), along)
        } else {
            Vec2::new(along, place.y())
        };
        self.put(at, moves);
    }
    fn set_across(&mut self, across: f64, moves: &mut Moves) {
        let place = self.lane.place;
        let at = if self.lane.runs_up {
            Vec2::new(across, place.y())
        } else {
            Vec2::new(place.x(), across)
        };
        self.put(at, moves);
    }
    fn face(&mut self, runs_up: bool) {
        self.lane.runs_up = runs_up;
        self.is_faced_anew = true;
        self.next_box.set(None);
        self.end_the_plan();
    }

    fn work_out_the_box(&self) -> NextBox {
        let (crossing, along, direction) =
            (self.crossing(), self.lane.along(), self.lane.direction);
        let tile = crossing.coordinate_at(along);
        let index = crowd_numbers::box_index(crossing, along, direction);
        NextBox {
            index,
            near_edge: crowd_numbers::box_near_edge(crossing, index, direction),
            from: crossing.px_of(tile),
            to: crossing.px_of(tile + 1),
            direction,
        }
    }
    fn box_ahead(&self) -> NextBox {
        let along = self.lane.along();
        if let Some(kept) = self.next_box.get()
            && along > kept.from
            && along < kept.to
            && self.lane.direction == kept.direction
        {
            return kept;
        }
        let next = self.work_out_the_box();
        self.next_box.set(Some(next));
        next
    }
    /// The junction some of its body is in, its end nearer the map's corner asked first.
    fn junction_occupied(&self) -> Option<Cell> {
        let (crossing, along) = (self.crossing(), self.lane.along());
        [along - self.nose, along + self.nose]
            .into_iter()
            .map(|end| crossing.coordinate_at(end))
            .find(|tile| crossing.offset_at(*tile) >= 0)
            .map(|tile| {
                crowd_numbers::junction_at(
                    crossing.index_at(tile),
                    self.lane.corridor,
                    self.lane.runs_up,
                )
            })
    }
    fn travels_up(&self) -> bool {
        if self.lane.is_in_the_arc() {
            let heading = self.lane.heading;
            return heading.y().abs() >= heading.x().abs();
        }
        self.lane.runs_up
    }
    fn lane_key(&self) -> LaneKey {
        LaneKey::of(LaneRun {
            vertical: self.lane.runs_up,
            corridor: self.lane.corridor,
            offset: self.lane.lane,
            direction: self.lane.direction,
        })
    }

    fn placement(&self) -> Placement {
        Placement {
            lane: InALane {
                runs_up: self.lane.runs_up,
                corridor: self.lane.corridor,
                lane: self.lane.lane,
                direction: self.lane.direction,
                speed: self.lane.speed,
            },
            center: self.lane.center,
            place: self.lane.place,
        }
    }
    fn is_beyond_every_view(&self, at: Vec2, streets: &Streets<'_>) -> bool {
        streets
            .view
            .is_beyond(at, ENTRY_PICTURE_ROOM, streets.field.looks_at())
    }
    fn hold_the_tile_of(&mut self, place: Vec2, city: CityNow<'_>) {
        self.tile = city.world_to_tile(place);
        self.tile_ground = city.tile_rect_to_world(base::CellRect::at(self.tile, Cell::ONE));
    }
    /// One axis of the step it means to take is pulled back into the tile it began on, a px short of the far edge.
    fn held_inside_the_tile(&self, to: Vec2, along_its_street: bool) -> Vec2 {
        let (from, end) = (self.tile_ground.position, self.tile_ground.end());
        if self.lane.runs_up == along_its_street {
            Vec2::new(to.x(), clampf(to.y(), from.y(), end.y() - 1.0))
        } else {
            Vec2::new(clampf(to.x(), from.x(), end.x() - 1.0), to.y())
        }
    }
}

impl LaneBody for Core {
    fn id(&self) -> CrowdId {
        self.id
    }
    fn lane(&self) -> &LaneNow {
        &self.lane
    }
    fn now(&self) -> &LaneBodyNow {
        &self.now
    }
    fn its_move(&self) -> MoveId {
        self.its_move
    }
    fn draws(&mut self) -> &mut Random {
        &mut self.draws
    }
    fn junction_ahead(&self) -> (Cell, f64) {
        let next = self.box_ahead();
        let lane = &self.lane;
        (
            crowd_numbers::junction_at(next.index, lane.corridor, lane.runs_up),
            (next.near_edge - lane.along()) * lane.direction - self.nose,
        )
    }
    fn box_held(&self) -> Option<(Cell, u8, bool)> {
        const UP: u8 = RoadShare::HELD_UP as u8;
        const ACROSS: u8 = RoadShare::HELD_ACROSS as u8;
        if self.lane.is_in_the_arc()
            && let Some(turn) = &self.lane.turn
            && turn.junction.x >= 0
        {
            return Some((turn.junction, UP | ACROSS, true));
        }
        let arm = if self.travels_up() { UP } else { ACROSS };
        if let Some(inside) = self.junction_occupied() {
            return Some((inside, arm, true));
        }
        let (ahead, distance) = self.junction_ahead();
        let is_past_stopping = distance <= tuning::CAR_JUNCTION_SIGHT
            && distance < crowd_numbers::braking_distance(self.lane.speed);
        is_past_stopping.then_some((ahead, arm, false))
    }
    fn steps_on_this_ground(&self, covered: f64) -> u32 {
        let lane = &self.lane;
        let is_what_it_looked_from = self.looked.is_some_and(|looked| {
            looked.at == self.tile
                && looked.runs_up == lane.runs_up
                && looked.direction == lane.direction
        });
        if !self.tile_ground.has_point(lane.place) || !is_what_it_looked_from {
            return 0;
        }
        let along = lane.along();
        let crossing = self.crossing();
        let index = crossing.index_at_px(along);
        let (from, to) = if along < crossing.end_px(index) {
            (crossing.start_px(index), crossing.end_px(index))
        } else {
            (crossing.end_px(index), crossing.start_px(index + 1))
        };
        let (begins, ends) = (self.tile_ground.position, self.tile_ground.end());
        let room = if lane.direction > 0.0 {
            minf(if lane.runs_up { ends.y() } else { ends.x() }, to) - along
        } else {
            along - maxf(if lane.runs_up { begins.y() } else { begins.x() }, from)
        };
        let steps = ((room - facts::SeparationPass::A_HAIR) / covered).floor();
        if steps > 0.0 {
            steps.min(f64::from(NOTHING_AHEAD)) as u32
        } else {
            0
        }
    }
    fn is_out_of_view(&self, streets: &Streets<'_>) -> bool {
        is_out_of_view(self.lane.place, self.nose, streets.field, streets.view)
    }

    fn stand_at(&mut self, at: Vec2, streets: &mut Streets<'_>) {
        self.put(at, streets.moves);
    }
    fn stand_along(&mut self, along: f64, streets: &mut Streets<'_>) {
        self.set_along(along, streets.moves);
    }
    fn stand_on_its_line(&mut self, along: f64, streets: &mut Streets<'_>) {
        self.set_along(along, streets.moves);
        self.set_across(self.lane.center, streets.moves);
    }
    fn drive_on(&mut self, by: f64, streets: &mut Streets<'_>) {
        self.set_along(self.lane.along() + by * self.lane.direction, streets.moves);
    }
    fn drive_the_run_up(&mut self, travel: f64, delta: f64, streets: &mut Streets<'_>) -> f64 {
        let straight = minf(travel, self.lane.run_up);
        self.drive_on(straight, streets);
        let line = self.lane.center + self.lane.off_its_line;
        let across = move_toward(self.lane.across(), line, STEER_SPEED * delta);
        self.set_across(across, streets.moves);
        self.lane.run_up -= straight;
        travel - straight
    }
    fn picture_goes_on(&mut self, covered: Vec2) {
        self.rolled = Some(covered);
    }
    fn is_drawn_from_here(&mut self) {
        self.was_moved_from = None;
        self.seen.place_before = self.lane.place;
        self.seen.covered_last_step = 0.0;
    }

    fn start_in_a_lane(&mut self, lane: InALane) {
        self.face(lane.runs_up);
        self.lane.corridor = lane.corridor;
        self.lane.lane = lane.lane;
        self.lane.direction = lane.direction;
        self.lane.speed = lane.speed;
    }
    fn enter_a_lane(&mut self, lane: i64, speed: f64) {
        self.lane.lane = lane;
        self.lane.speed = speed;
        self.end_the_plan();
    }
    fn step_over_to(&mut self, lane: i64, center: f64) {
        self.lane.lane = lane;
        self.lane.center = center;
        self.end_the_plan();
    }
    fn turn_into(&mut self, lane: InALane, center: f64, from_corridor: i64) {
        self.start_in_a_lane(lane);
        self.lane.center = center;
        self.lane.off_its_line = 0.0;
        self.lane.junction = Some(from_corridor);
    }
    fn come_round_a_corner_in(&mut self, junction: Cell) {
        self.turned_in = Some(junction);
        self.lane.has_just_turned_in = true;
    }
    fn be_in_junction(&mut self, corridor: Option<i64>) {
        self.lane.junction = corridor;
    }
    fn keep_off_its_line(&mut self, by: f64) {
        if by != self.lane.off_its_line {
            self.lane.off_its_line = by;
            self.end_the_plan();
        }
    }
    fn look_ahead_afresh(&mut self) {
        self.looked = None;
        self.end_the_plan();
    }

    fn ease_speed_toward(&mut self, wanted: f64, by: f64) {
        self.lane.speed = move_toward(self.lane.speed, wanted, by);
    }
    fn limit_speed_to(&mut self, limit: f64) {
        self.lane.speed = minf(self.lane.speed, limit);
    }
    fn take_the_turn(&mut self, turn: TurnNow, run_up: f64) {
        self.change_the_turn(turn, run_up);
        self.end_the_plan();
    }
    fn change_the_turn(&mut self, turn: TurnNow, run_up: f64) {
        self.lane.turn = Some(turn);
        self.lane.run_up = run_up;
    }
    fn drop_the_turn(&mut self) {
        self.lane.turn = None;
        self.lane.run_up = 0.0;
        self.end_the_plan();
    }

    fn ask_to_turn_round(&mut self) {
        self.asks_to_turn_round = true;
    }
    fn ask_to_be_set_down_anew(&mut self) {
        self.asks_to_be_set_down_anew = true;
    }
}

impl Body {
    /// A body of this kind, set down; or why it may not stand there. Its place in the list of moves is given back then.
    pub fn new(
        id: CrowdId,
        kind: Box<dyn LaneKind>,
        lattice: &Rc<StreetLattice>,
        seed: i64,
        down: SetDown,
        streets: &mut Streets<'_>,
    ) -> Result<Self, &'static str> {
        let its_move = streets
            .moves
            .proposed
            .join(MoveProposal::new(true), Vec2::ZERO);
        let mut lane = nowhere();
        lane.lookahead = looks_ahead(lattice);
        lane.lookahead_tiles = tiles_looked_ahead(lattice);
        let core = Core {
            id,
            lattice: Rc::clone(lattice),
            its_move,
            draws: Random::new(seed),
            lane,
            now: LaneBodyNow::standing(id, Vec2::ZERO, Vec2::RIGHT),
            seen: CrowdSeen {
                id,
                place: Vec2::ZERO,
                place_before: Vec2::ZERO,
                heading: Vec2::RIGHT,
                velocity: Vec2::ZERO,
                way: 2,
                is_shown: true,
                dress: 0,
                coat: Color::WHITE,
                travelled: 0.0,
                covered_last_step: 0.0,
                is_standing: true,
                stands: StandsNow::default(),
                burst: BurstLeft::default(),
                caret: None,
            },
            coat: Color::WHITE,
            nose: 0.0,
            is_faced_anew: true,
            tile: Cell::ZERO,
            tile_ground: Rect::default(),
            next_box: std::cell::Cell::new(None),
            looked: None,
            is_held_by_a_body: false,
            turned_in: None,
            turn_back_hold: 0.0,
            plan: LanePlan::default(),
            rolled: None,
            asks_to_turn_round: false,
            asks_to_be_set_down_anew: false,
            is_held_back: false,
            was_moved_from: None,
            is_unseen: false,
            is_touched: false,
            excitement: Excitement::new(matches!(id, CrowdId::Car(_))),
        };
        let mut body = Self { core, kind };
        body.settle(streets);
        body.kind.draw_its_answer_to_a_hut(&mut body.core.draws);
        let refused = match down {
            SetDown::SomewhereInTheField { axis_roll } => {
                body.roll_a_place(streets, axis_roll);
                None
            }
            SetDown::Here {
                place,
                heading,
                speed,
            } => body.set_down_here(streets, place, heading, speed),
        };
        if let Some(why) = refused {
            streets.moves.proposed.leave(body.core.its_move);
            return Err(why);
        }
        body.dress();
        LaneBody::is_drawn_from_here(&mut body.core);
        body.made_anew(streets);
        // Its picture is made as it joins the crowd, seen or not: its first step is counted along the way it is drawn in.
        body.kind
            .face_in_its_picture(&mut body.core.seen, &body.core.lane, true);
        Ok(body)
    }

    fn is_a_car(&self) -> bool {
        matches!(self.core.id, CrowdId::Car(_))
    }
    /// Its coat is drawn, and the roll of its dress is where its draws stand then.
    fn dress(&mut self) {
        let coats = self.kind.coats();
        let last = i64::try_from(coats.len()).expect("a few coats") - 1;
        let which = usize::try_from(self.core.draws.randi_range(0, last)).unwrap_or(0);
        self.core.coat = self.kind.coats()[which];
        self.core.seen.coat = self.core.coat;
        self.kind
            .dress(&mut self.core.seen, self.core.draws.state());
    }

    // ---- what follows a call of the kind
    /// The body takes up what a call of its kind changed that hangs on the kind.
    fn settle(&mut self, streets: &mut Streets<'_>) {
        let core = &mut self.core;
        if core.is_faced_anew {
            core.is_faced_anew = false;
            self.kind.run_along(core.lane.runs_up);
            core.nose = self.kind.nose();
            let reach = self.kind.shape().reach();
            if let Some(its_move) = streets.moves.proposed.the_move_mut(core.its_move) {
                its_move.use_body_radius(reach);
            }
        }
        core.lane.heading = if core.lane.is_in_the_arc() {
            self.kind.heading_in_the_arc()
        } else {
            core.straight_on()
        };
        if let Some(rolled) = core.rolled.take() {
            self.kind
                .go_on_in_its_picture(&mut core.seen, rolled, !core.is_unseen);
        }
    }
    /// As [`Body::settle`], and then what the kind asked for is done.
    fn follow_up(&mut self, streets: &mut Streets<'_>) {
        self.settle(streets);
        if std::mem::take(&mut self.core.asks_to_be_set_down_anew) {
            self.recycle(streets);
        }
        if std::mem::take(&mut self.core.asks_to_turn_round) {
            self.turn_round(streets);
        }
    }
    fn velocity(&self, streets: &Streets<'_>) -> Vec2 {
        let lane = &self.core.lane;
        let pace = if lane.is_in_the_arc() {
            self.kind.pace_seen_in_the_arc()
        } else {
            1.0
        };
        self.kind
            .paced_velocity(lane, streets, lane.heading * lane.speed * pace)
    }
    fn takes_its_velocity(&mut self, streets: &Streets<'_>) {
        let velocity = self.velocity(streets);
        self.core.now.velocity = velocity;
        self.core.seen.velocity = velocity;
    }
    /// What others read of it, made anew.
    fn made_anew(&mut self, streets: &Streets<'_>) {
        self.takes_its_velocity(streets);
        let is_a_car = self.is_a_car();
        self.kind.begin_its_picture_anew(&mut self.core.seen);
        let core = &mut self.core;
        core.now.lane = core.lane_key();
        core.now.runs_up = core.travels_up();
        let lane = &core.lane;
        let now = &mut core.now;
        now.place = lane.place;
        now.heading = lane.heading;
        now.speed = lane.speed;
        now.street_runs_up = lane.runs_up;
        now.corridor = lane.corridor;
        now.direction = lane.direction;
        now.along = lane.along() * lane.direction;
        now.nose = core.nose;
        now.is_held_back = core.is_held_back;
        now.is_held_at_a_hut = self.kind.is_held_at_a_hut();
        now.cruise = lane.cruise;
        core.seen.place = lane.place;
        core.seen.heading = lane.heading;
        core.seen.is_shown = !now.is_held_at_a_hut;
        if is_a_car {
            self.made_anew_for_the_cars();
        }
    }
    /// What only a car has: the junction before it, its turn, its place in the queue and whom it waits for. Of a walker it
    /// stays as [`LaneBodyNow::standing`] has it.
    fn made_anew_for_the_cars(&mut self) {
        let core = &mut self.core;
        core.now.junction_ahead = Some(core.junction_ahead());
        core.now.box_held = core.box_held().map(|(junction, arms, _)| (junction, arms));
        let (lane, now) = (&core.lane, &mut core.now);
        now.turn = lane.turn;
        now.run_up = lane.run_up;
        now.gap_ahead = lane.gap_ahead;
        now.leader_speed = lane.leader_speed;
        now.junction_hold = lane.junction_hold;
        now.gate_hold = lane.gate_hold;
        now.is_in_the_arc = lane.is_in_the_arc();
        now.holds_for_her = self.kind.past_her().holds_before_the_junction;
        now.waits_for_people = self.kind.waits_for_people();
        now.has_its_turn = self.kind.has_its_turn();
        now.has_stood = self.kind.has_stood();
    }

    // ---- its step
    /// Tells its kind of the steps that went by unasked, and its picture, which took the same step on each of them.
    fn catch_up(&mut self) {
        let gone = self.core.plan.take_the_quiet_steps();
        if gone > 0 {
            self.kind.let_steps_pass(gone);
            let step = self.core.plan.step();
            self.kind
                .go_on_in_its_picture(&mut self.core.seen, step, !self.core.is_unseen);
        }
    }
    /// After a call that may have given its kind something to do that runs down, a sidestep or a yield: such a kind lays no
    /// plan, and one that was laid is over. Its kind is told then of the steps that went by.
    fn end_the_plan_where_its_kind_has_to_be_asked(&mut self, streets: &Streets<'_>) {
        if self.core.plan.is_laid() && self.kind.steps_ahead(&self.core.lane, streets) > 0 {
            return;
        }
        self.stop_the_plan();
    }
    fn stop_the_plan(&mut self) {
        self.catch_up();
        self.core.end_the_plan();
    }

    fn propose_the_step(&mut self, moves: &mut Moves, covered: f64, delta: f64) {
        let lane = &self.core.lane;
        let along = lane.along() + covered * lane.direction;
        let line = lane.center + lane.off_its_line;
        let across = move_toward(lane.across(), line, STEER_SPEED * delta);
        let to = self.core.at(along, across);
        if let Some(its_move) = moves.proposed.the_move_mut(self.core.its_move) {
            its_move.propose_to(lane.place, to);
        }
    }
    fn steps_to(&self, moves: &Moves) -> Vec2 {
        moves
            .proposed
            .the_move(self.core.its_move)
            .map_or(self.core.lane.place, MoveProposal::steps_to)
    }
    /// The step as it stands in the list is taken; the ground it covered.
    fn commit(&mut self, moves: &mut Moves) -> Vec2 {
        let stood_at = self.core.lane.place;
        if let Some(its_move) = moves.proposed.the_move_mut(self.core.its_move) {
            self.core.lane.place = its_move.commit();
        }
        self.core.lane.place - stood_at
    }

    fn take_the_step(&mut self, streets: &mut Streets<'_>) {
        if !self.core.tile_ground.has_point(self.core.lane.place) {
            let place = self.core.lane.place;
            self.core.hold_the_tile_of(place, streets.city);
        }
        self.core.is_held_by_a_body = false;
        let to = self.steps_to(streets.moves);
        if !self.core.tile_ground.has_point(to) {
            self.keep_out_of_a_body(streets, to);
        }
        let covered = self.commit(streets.moves);
        self.kind.after_the_step(&mut self.core, streets, covered);
        self.follow_up(streets);
        if self.core.turned_in.is_some() && self.core.junction_occupied() != self.core.turned_in {
            self.core.turned_in = None;
            self.core.lane.has_just_turned_in = false;
        }
    }

    /// Its middle stays out of a tile it may not stand on. What goes across its street is given up first, or one beside a
    /// body is wedged there for good; and one that stands where it may not is left alone.
    fn keep_out_of_a_body(&mut self, streets: &mut Streets<'_>, to: Vec2) {
        let city = streets.city;
        let may_stand_on =
            |body: &Self, tile: Cell| body.kind.may_stand_on(city, &body.core.lane, tile);
        if may_stand_on(self, city.world_to_tile(to)) || !may_stand_on(self, self.core.tile) {
            return;
        }
        let mut held = self.core.held_inside_the_tile(to, false);
        if !may_stand_on(self, city.world_to_tile(held)) {
            held = self.core.held_inside_the_tile(held, true);
            self.core.is_held_by_a_body = true;
        }
        if let Some(its_move) = streets.moves.proposed.the_move_mut(self.core.its_move) {
            its_move.step_to(held);
        }
    }

    /// How far the way ahead is clear, worked out once a tile, and once more for one held by a body put down since.
    fn look_ahead(&mut self, streets: &mut Streets<'_>) {
        let city = streets.city;
        let lane = &self.core.lane;
        let from = if self.kind.scans_from_its_lane() {
            self.core.at(lane.along(), lane.center)
        } else {
            lane.place
        };
        if !self.core.tile_ground.has_point(from) {
            self.core.hold_the_tile_of(from, city);
        }
        let here = self.core.tile;
        let looks = Looked {
            at: here,
            runs_up: self.core.lane.runs_up,
            direction: self.core.lane.direction,
            bodies: city.obstruction_version(),
        };
        let is_known = self.core.looked.is_some_and(|looked| {
            looked.at == here
                && looked.runs_up == looks.runs_up
                && looked.direction == looks.direction
                && !(self.core.is_held_by_a_body && looked.bodies != looks.bodies)
        });
        if is_known {
            return;
        }
        self.core.looked = Some(looks);
        self.kind.on_a_new_look(&mut self.core, streets, here);
        self.settle(streets);
        self.core.lane.blocked_in = None;
        let reach = self.core.lane.lookahead_tiles;
        let along = if looks.runs_up {
            Cell::DOWN
        } else {
            Cell::RIGHT
        };
        let step = along * signf(looks.direction) as i32;
        let clear = streets.clear.clear_run(
            self.kind.clear_ground_kind(looks.runs_up),
            here,
            step,
            reach,
        );
        for tiles in clear + 1..=reach {
            let ahead = here + step * i32::try_from(tiles).expect("a look is short");
            if city.is_cut_off(ahead)
                && self
                    .core
                    .is_beyond_every_view(city.tile_to_world(ahead), streets)
            {
                break;
            }
            if self
                .kind
                .cannot_go_on(city, &self.core.lane, looks.runs_up, ahead)
            {
                self.core.lane.blocked_in = Some(tiles);
                return;
            }
        }
        self.kind.on_a_clear_road();
    }

    fn is_blocked_within_reach(&self) -> bool {
        self.core
            .lane
            .blocked_in
            .is_some_and(|tiles| tiles <= self.kind.acts_within_tiles())
    }

    fn meet_what_is_ahead(&mut self, streets: &mut Streets<'_>, delta: f64) {
        if streets.field.has_stretch()
            && self.walks_off_the_stretch(streets.city)
            && self.core.is_out_of_view(streets)
        {
            self.recycle(streets);
            return;
        }
        if self.is_blocked_within_reach()
            || self.is_a_car()
                && self
                    .kind
                    .is_blocked_by_a_figure(&self.core.lane, streets.moves)
        {
            self.kind.divert(&mut self.core, streets, delta);
            self.follow_up(streets);
        }
        let has_left = !streets.field.well_inside().has_point(self.core.lane.place)
            && self.has_left_the_field(streets);
        if has_left
            || self.is_a_car()
                && self.kind.has_nowhere_to_turn()
                && self.core.is_out_of_view(streets)
        {
            self.recycle(streets);
        }
    }

    /// The rest of a step gone by the plan, once it stands in the list.
    fn go_on_by_the_plan(&mut self, streets: &mut Streets<'_>, delta: f64) {
        let covered = self.commit(streets.moves);
        self.kind
            .go_on_in_its_picture(&mut self.core.seen, covered, !self.core.is_unseen);
        self.core.plan.pass_a_step();
        let quiet = self.kind.is_quiet_for(&self.core.lane, streets);
        self.core.plan.be_quiet_for(quiet);
        if !streets.field.well_inside().has_point(self.core.lane.place)
            && self.has_left_the_field(streets)
        {
            self.recycle(streets);
        }
        self.end_the_step(streets, delta);
    }

    /// A plan where nobody sees it and it holds itself back for nothing.
    fn lay_a_plan(&mut self, streets: &mut Streets<'_>, delta: f64) {
        if !self.core.is_unseen
            || self.core.is_held_by_a_body
            || self.is_blocked_within_reach()
            || streets.field.has_stretch()
        {
            return;
        }
        let its_own = self.kind.steps_ahead(&self.core.lane, streets);
        if its_own == 0 {
            return;
        }
        let pace = self
            .kind
            .paced(&self.core.lane, streets, self.core.lane.speed);
        if pace < 0.0 {
            return;
        }
        let covered = pace * delta;
        let ground = if covered == 0.0 {
            Self::STANDS_BY_A_PLAN_FOR
        } else {
            self.core.steps_on_this_ground(covered)
        };
        let steps = self.steps_before_a_touch(streets.moves, covered, ground.min(its_own));
        self.core.plan.lay(covered, self.core.lane.heading, steps);
        let quiet = self.kind.is_quiet_for(&self.core.lane, streets);
        self.core.plan.be_quiet_for(quiet);
    }
    /// A walker that stands is looked at again after so many steps.
    const STANDS_BY_A_PLAN_FOR: u32 = 90;

    fn steps_before_a_touch(&self, moves: &Moves, covered: f64, most: u32) -> u32 {
        if most == 0 {
            return 0;
        }
        let radius = moves
            .proposed
            .the_move(self.core.its_move)
            .map_or(0.0, MoveProposal::body_radius);
        let lane = &self.core.lane;
        let steps = moves.keepers.steps_before_a_touch(
            lane.place,
            lane.heading * covered,
            radius,
            i64::from(most),
        );
        u32::try_from(steps.max(0)).unwrap_or(most)
    }

    fn end_the_step(&mut self, streets: &mut Streets<'_>, delta: f64) {
        self.core.excitement.advance(delta);
        self.made_anew(streets);
        let is_seen = !streets.view.drawn.has_area()
            || streets
                .view
                .drawn
                .intersects(drawn_round(self.core.lane.place));
        if is_seen {
            self.stop_the_plan();
        }
        self.kind
            .face_in_its_picture(&mut self.core.seen, &self.core.lane, is_seen);
        self.core.is_unseen = !is_seen;
        self.note_the_burst();
    }
    fn note_the_burst(&mut self) {
        self.core.seen.burst = if self.core.excitement.is_startled() {
            self.core.excitement.burst_left()
        } else {
            BurstLeft::default()
        };
    }

    fn turn_round(&mut self, streets: &mut Streets<'_>) {
        if self.core.turn_back_hold > 0.0 {
            return;
        }
        self.stop_the_plan();
        self.core.turn_back_hold = self.kind.stride_length() / maxf(self.core.lane.cruise, 1.0);
        self.core.lane.direction = -self.core.lane.direction;
        self.forget_the_detour();
        self.kind.on_turned_round(&mut self.core, streets);
        self.settle(streets);
    }
    fn forget_the_detour(&mut self) {
        self.core.lane.off_its_line = 0.0;
        self.kind.forget_the_detour();
    }
    fn walks_off_the_stretch(&self, city: CityNow<'_>) -> bool {
        let lane = &self.core.lane;
        let half_a_tile = 0.5 * tuning::TILE_SIZE as f64;
        let along = if lane.runs_up {
            Vec2::DOWN
        } else {
            Vec2::RIGHT
        };
        let ahead =
            self.core.at(lane.along(), lane.center) + along * signf(lane.direction) * half_a_tile;
        city.is_cut_off(city.world_to_tile(ahead))
    }

    // ---- where it is set down
    fn extent(&self, city: CityNow<'_>) -> f64 {
        let size = city.world_size();
        if self.core.lane.runs_up {
            size.y()
        } else {
            size.x()
        }
    }
    fn stands_on_a_street(&self, city: CityNow<'_>) -> bool {
        let lane = &self.core.lane;
        self.kind.may_stand_here(city, lane)
            && self
                .kind
                .may_be_rolled_onto(city, lane, city.world_to_tile(lane.place))
    }
    fn has_room_for_its_picture(&self, city: CityNow<'_>) -> bool {
        let reach = self.kind.picture_reach(self.core.lane.runs_up);
        let along = self.core.lane.along();
        let room = Vec2::new(reach, self.extent(city) - reach);
        along >= room.x() && along <= room.y()
    }
    fn is_clear_of_crossing_traffic(&self, streets: &Streets<'_>) -> bool {
        self.kind.is_clear_of_crossing_traffic(&self.core, streets)
    }
    fn can_go_on_from_here(&self, city: CityNow<'_>) -> bool {
        self.kind.can_go_on_from_here(city, &self.core.lane)
    }

    fn choose_a_lane(&mut self, streets: &mut Streets<'_>, roll: f64) {
        self.kind.choose_a_lane(&mut self.core, streets, roll);
        self.settle_in_the_lane(streets);
    }
    fn settle_in_the_lane(&mut self, streets: &mut Streets<'_>) {
        self.settle(streets);
        self.core.lane.cruise = self.core.lane.speed;
        self.core.lane.center = self.kind.lane_center_here(streets.city, &self.core.lane);
        self.leave_everything_behind();
        self.settle(streets);
    }
    /// The junction, the turn, the stride and the sidestep were of the street it was on.
    fn leave_everything_behind(&mut self) {
        self.core.lane.junction = None;
        LaneBody::drop_the_turn(&mut self.core);
        self.core.turned_in = None;
        self.core.lane.has_just_turned_in = false;
        self.core.turn_back_hold = 0.0;
        self.forget_the_detour();
    }
    /// It stands in the junction it stands in, so that it rolls no turn there on its first step.
    fn settle_in_the_junction(&mut self) {
        let index = CrowdLanes::corridor_at(self.core.crossing(), self.core.lane.along());
        self.core.lane.junction = (index >= 0).then_some(index);
    }
    fn take_the_placement(&mut self, taken: Placement, streets: &mut Streets<'_>) {
        LaneBody::start_in_a_lane(&mut self.core, taken.lane);
        self.core.lane.cruise = taken.lane.speed;
        self.core.lane.center = taken.center;
        self.core.put(taken.place, streets.moves);
        self.settle(streets);
    }

    /// Somewhere in the field, as a morning places it. What was refused only for having no way out, or for a junction
    /// somebody crosses, is taken where nothing better is found.
    fn roll_a_place(&mut self, streets: &mut Streets<'_>, mut axis_roll: f64) {
        let (mut pocketed, mut boxed) = (None, None);
        let mut is_placed = false;
        for _ in 0..STREETS_TRIED {
            self.choose_a_lane(streets, axis_roll);
            // The old game keeps both ends in 32 bits, here and below.
            let bounds = streets.field.along_bounds(self.core.lane.runs_up);
            let bounds = Vec2::new(bounds.0, bounds.1);
            for _ in 0..PLACES_TRIED {
                let along = self.core.draws.randf_range(bounds.x(), bounds.y());
                self.core.stand_on_its_line(along, streets);
                if !self.stands_on_a_street(streets.city)
                    || !self.has_room_for_its_picture(streets.city)
                {
                    continue;
                }
                let is_in_a_pocket = self.kind.is_in_a_pocket(&self.core.lane, streets);
                if !is_in_a_pocket
                    && self.is_clear_of_crossing_traffic(streets)
                    && self.can_go_on_from_here(streets.city)
                {
                    is_placed = true;
                    break;
                }
                let kept = if is_in_a_pocket {
                    &mut pocketed
                } else {
                    &mut boxed
                };
                if kept.is_none() {
                    *kept = Some(self.core.placement());
                }
            }
            if is_placed {
                break;
            }
            axis_roll = self.core.draws.randf();
        }
        if !is_placed && let Some(taken) = boxed.or(pocketed) {
            self.take_the_placement(taken, streets);
        }
        self.settle_in_the_junction();
        self.kind.hold_the_box_here(&self.core, streets);
    }

    /// Here and nowhere else, on its lane's line; or why it may not stand there.
    fn set_down_here(
        &mut self,
        streets: &mut Streets<'_>,
        place: Vec2,
        heading: Vec2,
        speed: Option<f64>,
    ) -> Option<&'static str> {
        let city = streets.city;
        let runs_up = heading.x() == 0.0;
        self.core.face(runs_up);
        self.core.lane.direction = if runs_up { heading.y() } else { heading.x() };
        self.core.put(place, streets.moves);
        self.settle(streets);
        let street = self.core.street();
        let across = self.core.lane.across();
        let corridor = CrowdLanes::corridor_at(street, across);
        if corridor < 0 {
            return Some("it is outside a street");
        }
        let lane = street.offset_at(street.coordinate_at(across));
        let along = self.core.crossing().coordinate_at(self.core.lane.along());
        self.core.lane.corridor = corridor;
        self.core.lane.lane = lane;
        if !self
            .kind
            .lane_offsets(city, &self.core.lane, along)
            .contains(&lane)
        {
            return Some("its kind has no such lane there");
        }
        if let Some(problem) = self.kind.placement_problem(city, &self.core.lane) {
            return Some(problem);
        }
        self.core.lane.center = self.kind.lane_center_here(city, &self.core.lane);
        if !base::floats::is_equal_approx(across, self.core.lane.center) {
            return Some("it has to begin on its lane's line");
        }
        let (least, most) = self.kind.speeds();
        let speed = speed.unwrap_or_else(|| self.core.draws.randf_range(least, most));
        if speed < least || speed > most {
            return Some("its speed is none its kind is given");
        }
        self.core.lane.speed = speed;
        self.core.lane.cruise = speed;
        if !self.kind.may_stand_here(city, &self.core.lane) || !self.has_room_for_its_picture(city)
        {
            return Some("something stands there, or the map ends beside it");
        }
        if self.kind.is_in_a_pocket(&self.core.lane, streets) {
            return Some("nobody gets out of there today");
        }
        self.settle_in_the_junction();
        None
    }

    fn has_left_the_field(&self, streets: &Streets<'_>) -> bool {
        let lane = &self.core.lane;
        let limit = self.extent(streets.city);
        let along = lane.along();
        if self.kind.has_left_the_map(streets.city, lane, limit) {
            return true;
        }
        let (center, half) = (streets.field.center(), streets.field.half_extent());
        let (beside, here) = if lane.runs_up {
            (center.x(), center.y())
        } else {
            (center.y(), center.x())
        };
        if (lane.across() - beside).abs() > half + self.core.street().width_px() {
            return true;
        }
        if along < 0.0 || along > limit {
            return false;
        }
        // The old game keeps both ends in 32 bits.
        let bounds = Vec2::new(maxf(0.0, here - half), minf(limit, here + half));
        if lane.direction > 0.0 {
            along > bounds.y() || along < bounds.x() - ENTRY_SPREAD
        } else {
            along < bounds.x() || along > bounds.y() + ENTRY_SPREAD
        }
    }

    /// Out of the field at one edge and in again at the other.
    fn recycle(&mut self, streets: &mut Streets<'_>) {
        let has_stretch = streets.field.has_stretch();
        if !self.is_a_car()
            && streets.field.outruns_its_walkers()
            && self.has_left_the_field(streets)
        {
            return;
        }
        if self.is_a_car() && streets.traffic.holds_every_entry() && !has_stretch {
            self.core.is_held_back = true;
            return;
        }
        self.stop_the_plan();
        self.core.looked = None;
        self.kind.on_recycled(&mut self.core, streets);
        self.settle(streets);
        if has_stretch {
            if !self.core.is_out_of_view(streets) {
                self.turn_round(streets);
                return;
            }
            self.enter_at_a_stretch_end(streets);
            LaneBody::is_drawn_from_here(&mut self.core);
            return;
        }
        let mut kept: Option<Placement> = None;
        let mut is_clear = false;
        for attempt in 0..ENTRY_ROLLS_AT_MOST {
            if attempt >= ENTRY_ROLLS && is_clear {
                break;
            }
            let roll = self.core.draws.randf();
            self.choose_a_lane(streets, roll);
            self.roll_an_entry(streets);
            if !self.is_inside_its_room(streets.city) || !self.stands_on_a_street(streets.city) {
                continue;
            }
            if !self.kind.is_in_a_pocket(&self.core.lane, streets)
                && self.kind.has_room_here(&self.core, streets)
                && self.is_clear_of_crossing_traffic(streets)
                && self.can_go_on_from_here(streets.city)
            {
                kept = None;
                break;
            }
            if !is_clear {
                is_clear = self.is_clear_of_crossing_traffic(streets);
                if kept.is_none() || is_clear {
                    kept = Some(self.core.placement());
                }
            }
        }
        if let Some(kept) = kept {
            self.take_the_placement(kept, streets);
        }
        self.kind
            .join_the_back_of_the_queue(&mut self.core, streets);
        self.settle(streets);
        self.settle_in_the_junction();
        self.kind.claim_the_road_here(&self.core, streets);
        self.kind.hold_the_box_here(&self.core, streets);
        self.nothing_is_ahead();
        self.keep_within_its_room(streets);
        if !self.stands_on_a_street(streets.city) {
            let last = self.extent(streets.city) - 1.0;
            let along = clampf(self.core.lane.along(), 0.0, last);
            self.core.set_along(along, streets.moves);
        }
        self.come_in_anew();
        LaneBody::is_drawn_from_here(&mut self.core);
    }
    fn nothing_is_ahead(&mut self) {
        let lane = &mut self.core.lane;
        lane.gap_ahead = f64::INFINITY;
        lane.junction_hold = f64::INFINITY;
        lane.gate_hold = f64::INFINITY;
    }
    fn come_in_anew(&mut self) {
        self.core.seen.coat = self.core.coat;
        self.kind
            .come_in_anew(&mut self.core.seen, self.core.draws.state());
    }
    /// A place in the band outside the edge it comes in at, no farther beyond the map than its kind may stand.
    fn roll_an_entry(&mut self, streets: &mut Streets<'_>) {
        let bounds = streets.field.along_bounds(self.core.lane.runs_up);
        // As above: in 32 bits.
        let bounds = Vec2::new(bounds.0, bounds.1);
        let goes_up_the_places = self.core.lane.direction > 0.0;
        let beyond = self.kind.entry_room(
            streets.city,
            &self.core.lane,
            self.core.lane.direction < 0.0,
        );
        let reach = if goes_up_the_places {
            minf(ENTRY_SPREAD, bounds.x() + beyond)
        } else {
            minf(
                ENTRY_SPREAD,
                self.extent(streets.city) + beyond - bounds.y(),
            )
        };
        let back = self.core.draws.randf() * maxf(reach, 0.0);
        let along = if goes_up_the_places {
            bounds.x() - back
        } else {
            bounds.y() + back
        };
        self.core.set_along(along, streets.moves);
        self.kind.hide_its_entry(&mut self.core, streets);
        let center = self.core.lane.center;
        self.core.set_across(center, streets.moves);
        self.settle(streets);
    }
    fn is_inside_its_room(&self, city: CityNow<'_>) -> bool {
        let before = self.kind.entry_room(city, &self.core.lane, false);
        if before <= 0.0 {
            return self.has_room_for_its_picture(city);
        }
        let along = self.core.lane.along();
        let after = self.kind.entry_room(city, &self.core.lane, true);
        along >= -before && along <= self.extent(city) + after
    }
    fn keep_within_its_room(&mut self, streets: &mut Streets<'_>) {
        let city = streets.city;
        let limit = self.extent(city);
        let before = self.kind.entry_room(city, &self.core.lane, false);
        let along = self.core.lane.along();
        let along = if before <= 0.0 {
            let reach = self.kind.picture_reach(self.core.lane.runs_up);
            clampf(along, reach, limit - reach)
        } else {
            let after = self.kind.entry_room(city, &self.core.lane, true);
            clampf(along, -before, limit + after)
        };
        self.core.set_along(along, streets.moves);
    }

    /// In at an end of the cut-out piece of the city that no view has; where none takes it, it turns round where it is.
    fn enter_at_a_stretch_end(&mut self, streets: &mut Streets<'_>) {
        let before = self.core.placement();
        let lattice = Rc::clone(&self.core.lattice);
        let mut ends = Vec::new();
        for end in streets.field.ends_of_the_stretch() {
            let along = lattice
                .cross_streets(end.runs_up)
                .axis()
                .middle_of(end.along);
            let across = lattice.streets(end.runs_up).middle_px(end.corridor);
            let at = crowd_numbers::world(end.runs_up, along, across);
            if self.core.is_beyond_every_view(at, streets) {
                ends.push(*end);
            }
        }
        if ends.is_empty() {
            self.turn_round(streets);
            return;
        }
        let last = i64::try_from(ends.len()).expect("a few ends") - 1;
        for _ in 0..STRETCH_ROLLS {
            let which = self.core.draws.randi_range(0, last);
            let end = ends[usize::try_from(which).unwrap_or(0)];
            self.core.face(end.runs_up);
            self.core.lane.corridor = end.corridor;
            self.core.lane.direction = end.inward;
            self.settle(streets);
            let is_in = self
                .kind
                .enter_at_an_end(&mut self.core, streets, end.along);
            self.settle(streets);
            if !is_in {
                continue;
            }
            self.core.lane.cruise = self.core.lane.speed;
            let along = lattice
                .cross_streets(end.runs_up)
                .axis()
                .middle_of(end.along);
            self.core.set_along(along, streets.moves);
            self.core.lane.center = self.kind.lane_center_here(streets.city, &self.core.lane);
            let center = self.core.lane.center;
            self.core.set_across(center, streets.moves);
            self.leave_everything_behind();
            if !self.stands_on_a_street(streets.city)
                || self.kind.is_in_a_pocket(&self.core.lane, streets)
                || !self.kind.has_room_here(&self.core, streets)
            {
                continue;
            }
            self.kind
                .join_the_back_of_the_queue(&mut self.core, streets);
            self.settle(streets);
            self.settle_in_the_junction();
            if !self
                .core
                .is_beyond_every_view(self.core.lane.place, streets)
                || !self.stands_on_a_street(streets.city)
            {
                continue;
            }
            self.kind.claim_the_road_here(&self.core, streets);
            self.nothing_is_ahead();
            self.come_in_anew();
            return;
        }
        self.take_the_placement(before, streets);
        self.turn_round(streets);
        self.kind.claim_the_road_here(&self.core, streets);
    }

    /// How far back in its lane toward `target` it may go: as far as the ground lets it, a px short of what does not.
    fn furthest_back_towards(&self, city: CityNow<'_>, target: f64) -> f64 {
        let lane = &self.core.lane;
        let stops = |tile: Cell| self.kind.cannot_go_on(city, lane, lane.runs_up, tile);
        let mut tile = city.world_to_tile(lane.place);
        if stops(tile) {
            return lane.along();
        }
        let goal = city.world_to_tile(self.core.at(target, lane.across()));
        let back = -(signf(lane.direction) as i32);
        let step = if lane.runs_up {
            Cell::new(0, back)
        } else {
            Cell::new(back, 0)
        };
        while tile != goal {
            let next = tile + step;
            if stops(next) {
                let band = i64::from(if lane.runs_up { tile.y } else { tile.x });
                let crossing = self.core.crossing();
                return if lane.direction > 0.0 {
                    crossing.px_of(band)
                } else {
                    crossing.px_of(band + 1) - 1.0
                };
            }
            tile = next;
        }
        target
    }
}

/// All that is drawn of one that stands at `place`.
fn drawn_round(place: Vec2) -> Rect {
    let reach = Rect::at(
        Vec2::new(-ENTRY_PICTURE_ROOM, -DRAWN_ABOVE),
        Vec2::new(ENTRY_PICTURE_ROOM * 2.0, DRAWN_ABOVE + ENTRY_PICTURE_ROOM),
    );
    Rect::at(place + reach.position, reach.size)
}

impl Gives for Body {
    fn gives_at(&self, world: &dyn WorldMap, at: Vec2, after: f64) -> f64 {
        self.core
            .excitement
            .gives_at(&self.core.now, &self.kind.shape(), world, at, after)
    }
    fn horizon(&self) -> f64 {
        self.core.excitement.horizon()
    }
    fn strikes(&self, _world: &dyn WorldMap, her: &HerGround) -> bool {
        self.core.excitement.strikes(&self.core.now, her)
    }
    fn goes_at(&self) -> Vec2 {
        self.core.now.velocity
    }
    fn is_out_of_reach(&self, at: Vec2, velocity: Vec2) -> bool {
        self.core
            .excitement
            .is_out_of_reach(&self.core.now, at, velocity)
    }
}

impl CrowdBody for Body {
    fn now(&self) -> &LaneBodyNow {
        &self.core.now
    }
    fn seen(&self) -> &CrowdSeen {
        &self.core.seen
    }
    fn lane(&self) -> &LaneNow {
        &self.core.lane
    }
    fn shape(&self) -> GroundShape {
        self.kind.shape()
    }
    fn picture_box(&self) -> Rect {
        let half_wide = self.kind.picture_reach(false);
        let high = self.kind.picture_reach(true);
        Rect::at(
            self.core.lane.place - Vec2::new(half_wide, high),
            Vec2::new(half_wide * 2.0, high),
        )
    }
    fn landed(&self) -> Landed {
        self.core.excitement.landed()
    }
    fn burst(&self) -> Option<Burst> {
        self.core.excitement.burst()
    }
    fn past_her(&self) -> PastHerAnswer {
        self.kind.past_her()
    }
    fn road_before_a_figure(&self, moves: &Moves, reach: f64) -> f64 {
        self.kind
            .road_before_a_figure(&self.core.lane, moves, reach)
    }

    fn goes_on_quietly(&mut self, streets: &mut Streets<'_>, delta: f64, inside: Rect) -> bool {
        let before = self.core.lane.place;
        let Some(to) = self.core.plan.go_quietly(before) else {
            return false;
        };
        if streets.moves.keepers.has_a_changed_one_near(before) {
            self.core.plan.give_the_step_back();
            return false;
        }
        let core = &mut self.core;
        if core.turn_back_hold > 0.0 {
            core.turn_back_hold = maxf(0.0, core.turn_back_hold - delta);
        }
        core.lane.place = to;
        if let Some(its_move) = streets.moves.proposed.the_move_mut(core.its_move) {
            its_move.place(to);
        }
        core.seen.place_before = before;
        core.seen.place = to;
        core.now.place = to;
        core.now.along = core.lane.along() * core.lane.direction;
        if !inside.has_point(to) && self.has_left_the_field(streets) {
            self.recycle(streets);
            self.end_the_step(streets, delta);
            return true;
        }
        self.core.excitement.advance(delta);
        if streets.view.drawn.intersects(drawn_round(to)) {
            self.end_the_step(streets, 0.0);
        } else {
            self.note_the_burst();
        }
        true
    }

    fn step(&mut self, streets: &mut Streets<'_>, delta: f64) {
        self.catch_up();
        let was_at = self.core.was_moved_from.take();
        self.core.seen.place_before = was_at.unwrap_or(self.core.lane.place);
        self.core.turn_back_hold = maxf(0.0, self.core.turn_back_hold - delta);
        let is_over = self.kind.begin_step(&mut self.core, streets, delta);
        self.follow_up(streets);
        if is_over {
            // Somebody inside a hut whom the field left behind.
            if self.kind.is_held_at_a_hut() && self.has_left_the_field(streets) {
                self.recycle(streets);
            }
            self.end_the_step(streets, delta);
            return;
        }
        let covered = self
            .kind
            .paced(&self.core.lane, streets, self.core.lane.speed)
            * delta;
        self.propose_the_step(streets.moves, covered, delta);
        if self.core.plan.is_laid() && !self.core.plan.is_for(covered) {
            self.stop_the_plan();
        }
        let place = self.core.lane.place;
        if self.core.plan.is_laid() && !streets.moves.keepers.has_a_changed_one_near(place) {
            self.go_on_by_the_plan(streets, delta);
            return;
        }
        if streets.moves.keepers.has_any() {
            self.kind
                .give_way_on_the_step(&mut self.core, streets, delta);
            self.end_the_plan_where_its_kind_has_to_be_asked(streets);
            self.follow_up(streets);
        }
        if self.core.plan.is_laid() {
            self.go_on_by_the_plan(streets, delta);
            let steps = self.steps_before_a_touch(streets.moves, covered, NOTHING_AHEAD);
            self.core.plan.cut_to(steps);
            return;
        }
        self.take_the_step(streets);
        self.look_ahead(streets);
        self.meet_what_is_ahead(streets, delta);
        self.end_the_step(streets, delta);
        self.lay_a_plan(streets, delta);
    }
    fn end_the_plan(&mut self) {
        self.stop_the_plan();
    }
    fn hear_of_the_cars(&mut self, streets: &Streets<'_>) {
        self.kind.hear_of_the_cars(streets);
        self.takes_its_velocity(streets);
    }
    fn hear_of_the_line(&mut self, streets: &Streets<'_>) {
        let kept = self.kind.is_kept();
        if kept.at_a_hut && !kept.inside_a_hut {
            self.takes_its_velocity(streets);
        }
    }
    fn mark(&mut self, city: CityNow<'_>, lands: Option<&AllThatLands>) {
        let shape = self.kind.shape();
        self.core.seen.caret = if self.is_a_car() {
            self.core
                .excitement
                .caret(&self.core.now, &shape, city, lands)
        } else {
            None
        };
    }

    fn is_drawn_from_here(&mut self) {
        LaneBody::is_drawn_from_here(&mut self.core);
    }
    fn nudge_back(&mut self, streets: &mut Streets<'_>, by: f64) {
        if self.core.lane.turn.is_some() || by <= 0.0 {
            return;
        }
        let target = self.core.lane.along() - by * self.core.lane.direction;
        let along = self.furthest_back_towards(streets.city, target);
        self.stop_the_plan();
        self.core.is_moved_from_here();
        self.core.set_along(along, streets.moves);
        self.made_anew(streets);
    }
    fn follow(&mut self, ahead: Option<Leader>) {
        let gap = ahead.map_or(f64::INFINITY, |ahead| ahead.gap);
        let speed = ahead.map_or(0.0, |ahead| ahead.speed);
        self.core.lane.gap_ahead = gap;
        self.core.lane.leader_speed = speed;
        self.core.now.gap_ahead = gap;
        self.core.now.leader_speed = speed;
    }
    fn hold_at_a_junction(&mut self, after: f64) {
        self.core.lane.junction_hold = after;
        self.core.now.junction_hold = after;
    }
    fn hold_at_a_gate(&mut self, after: f64) {
        self.core.lane.gate_hold = after;
        self.core.now.gate_hold = after;
    }
    fn see_a_hut_ahead(&mut self, hut: Option<(GateId, f64)>) {
        if hut.is_some() {
            self.stop_the_plan();
        }
        self.core.lane.hut_ahead = hut;
    }
    fn keep_in_the_huts_line(&mut self, streets: &mut Streets<'_>, delta: f64) {
        self.kind
            .keep_in_the_huts_line(&mut self.core, streets, delta);
        self.end_the_plan_where_its_kind_has_to_be_asked(streets);
        self.follow_up(streets);
        self.core.now.is_held_at_a_hut = self.kind.is_held_at_a_hut();
        self.core.seen.is_shown = !self.core.now.is_held_at_a_hut;
        self.core.now.place = self.core.lane.place;
        self.takes_its_velocity(streets);
    }
    fn be_told_of_her(&mut self, streets: &Streets<'_>, her: Option<&HerOnTheStreet>) -> bool {
        let answer = match her {
            Some(her) => self.kind.go_past_her(&mut self.core, streets, her),
            None => PastHerAnswer::NOTHING,
        };
        self.kind.be_told_of_her(answer);
        self.core.now.holds_for_her = answer.holds_before_the_junction;
        self.core.now.turn = self.core.lane.turn;
        self.core.now.run_up = self.core.lane.run_up;
        answer.is_worked_out
    }
    fn be_told_of_the_people(&mut self, road: RoadBefore) {
        self.kind.be_told_of_the_people(road);
        self.core.now.waits_for_people = self.kind.waits_for_people();
    }
    fn be_told_of_the_junction(&mut self, is_free_but_for_people: bool, is_red: bool) {
        self.kind
            .be_told_of_the_junction(is_free_but_for_people, is_red);
        self.core.now.has_its_turn = self.kind.has_its_turn();
    }
    fn has_stood_its_time_already(&mut self) {
        self.kind.has_stood_its_time_already(&self.core);
        self.core.now.has_its_turn = self.kind.has_its_turn();
        self.core.now.has_stood = self.kind.has_stood();
    }

    fn make_way_for(&mut self, streets: &mut Streets<'_>, her: Vec2, going: Vec2) {
        self.kind.make_way_for(&mut self.core, streets, her, going);
        self.end_the_plan_where_its_kind_has_to_be_asked(streets);
        self.follow_up(streets);
        self.made_anew(streets);
    }
    fn be_pushed(&mut self, streets: &mut Streets<'_>, by: Vec2) {
        self.stop_the_plan();
        // Against a wall, a barrier or a body he slides along it or stays.
        let from = self.core.lane.place;
        let to = streets
            .ways
            .step(&streets.city, from, by, Mover::of(PUSHED));
        self.core.is_moved_from_here();
        self.core.put(to, streets.moves);
        self.made_anew(streets);
    }
    fn step_aside(&mut self, streets: &mut Streets<'_>, away: Vec2, distance: f64, seconds: f64) {
        self.kind
            .step_aside(&mut self.core, streets, away, distance, seconds);
        self.end_the_plan_where_its_kind_has_to_be_asked(streets);
        self.follow_up(streets);
        self.made_anew(streets);
    }
    fn is_touched(&self) -> bool {
        self.core.is_touched
    }
    fn be_touched(&mut self, is_touched: bool) {
        self.core.is_touched = is_touched;
    }
    fn startle(&mut self, burst: Burst) {
        self.core.excitement.startle(burst);
        self.note_the_burst();
    }
    fn is_startled(&self) -> bool {
        self.core.excitement.is_startled()
    }
    fn is_kept(&self) -> KeptBy {
        self.kind.is_kept()
    }
    fn sounds_its_horn_at(&mut self, her: Vec2, seconds: f64) -> bool {
        self.kind.sounds_its_horn_at(&self.core, her, seconds)
    }
    fn be_crashed_into(&mut self) {
        if self.core.excitement.is_startled() {
            return;
        }
        self.core.lane.speed = 0.0;
        self.core.now.speed = 0.0;
        self.startle(Burst {
            intensity: tuning::CAR_HORN_INTENSITY,
            seconds: tuning::CAR_HORN_DURATION * 2.0,
            inner: tuning::CAR_HORN_INNER_RADIUS,
            outer: tuning::CAR_HORN_OUTER_RADIUS,
        });
    }
    fn take_what_landed(&mut self, points: f64) {
        self.core.excitement.take_what_landed(points);
    }

    fn be_placed_anew(&mut self, streets: &mut Streets<'_>, axis_roll: f64) {
        self.stop_the_plan();
        self.core.looked = None;
        self.kind.on_recycled(&mut self.core, streets);
        self.settle(streets);
        self.roll_a_place(streets, axis_roll);
        self.core.lane.gap_ahead = f64::INFINITY;
        LaneBody::is_drawn_from_here(&mut self.core);
        self.made_anew(streets);
    }
    fn be_seated_on(&mut self, streets: &mut Streets<'_>, on: Seat) -> bool {
        self.stop_the_plan();
        let stood = self.core.placement();
        // The old game hands the two ends over in 32 bits.
        let along = Vec2::new(on.along.0, on.along.1);
        // Where nothing better is rolled, a place with no way out is taken, as a morning and a recycle do.
        let (mut is_seated, mut penned) = (false, None);
        for _ in 0..SEAT_ROLLS {
            self.core.face(on.runs_up);
            self.settle(streets);
            let place = self.core.draws.randf_range(along.x(), along.y());
            self.core.set_along(place, streets.moves);
            self.kind
                .choose_a_lane_of(&mut self.core, streets, on.runs_up, on.corridor);
            self.settle_in_the_lane(streets);
            let center = self.core.lane.center;
            self.core.set_across(center, streets.moves);
            if !self.stands_on_a_street(streets.city)
                || !self.has_room_for_its_picture(streets.city)
                || !(on.is_under_a_cut || self.core.is_out_of_view(streets))
            {
                continue;
            }
            if !self.can_go_on_from_here(streets.city) {
                penned.get_or_insert_with(|| self.core.placement());
                continue;
            }
            is_seated = true;
            break;
        }
        if !is_seated && let Some(taken) = penned {
            self.take_the_placement(taken, streets);
            is_seated = true;
        }
        if is_seated {
            self.core.looked = None;
            self.kind.on_recycled(&mut self.core, streets);
            self.settle(streets);
            LaneBody::is_drawn_from_here(&mut self.core);
        } else {
            self.take_the_placement(stood, streets);
        }
        self.settle_in_the_junction();
        self.made_anew(streets);
        is_seated
    }
    fn leave_if_unseen(&mut self, streets: &mut Streets<'_>) {
        if self.core.is_out_of_view(streets) {
            self.recycle(streets);
            self.made_anew(streets);
        }
    }
    fn be_given_up(&mut self, streets: &mut Streets<'_>) {
        self.recycle(streets);
        self.dress();
        self.made_anew(streets);
    }
    fn go_off_the_street(&mut self, streets: &mut Streets<'_>) {
        self.stop_the_plan();
        self.kind.on_recycled(&mut self.core, streets);
        self.settle(streets);
        streets.moves.proposed.leave(self.core.its_move);
    }
    fn come_in_again(&mut self, streets: &mut Streets<'_>) {
        let its_move = MoveProposal::new(true);
        self.core.its_move = streets.moves.proposed.join(its_move, self.core.lane.place);
        self.core.is_faced_anew = true;
        self.settle(streets);
        self.core.is_held_back = false;
        self.recycle(streets);
        self.made_anew(streets);
    }
}
