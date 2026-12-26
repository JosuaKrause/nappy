//! A body of the crowd: what it is in its lane, what sets a walker and a car apart, what its keeper does with one, and who
//! makes one.
//!
//! **Who does what.** `walkers` owns the body, which is the same for people and cars, and implements [`CrowdBody`] over
//! it. What differs stands in a [`LaneKind`], which `walkers` implements for people and `cars` for cars; the body holds
//! its kind in a box and lends itself to it as a [`LaneBody`]. The root's kit implements [`MakesBodies`]: it puts a body
//! and its kind together. `crowd-keeper` holds all boxes in one list, gives each its number, and is the only one that
//! steps them. Everybody else reads [`crate::Crowd`].
//!
//! **A body never calls its kind back from inside a call of its kind.** So whatever a kind has its body do, it does its
//! own share of itself: one that faces another way tells itself ([`LaneKind::run_along`]), one that changes its lane hands
//! the lane's line along. And the two things that need the kind again, turning round and being set down anew, are asked
//! for ([`LaneBody::ask_to_turn_round`], [`LaneBody::ask_to_be_set_down_anew`]) and done by the body as soon as the call
//! has returned; a kind that asks for one is through with its call.

use crate::{
    AllThatLands, BurstLeft, ClearRuns, CrowdField, CrowdId, CrowdSeen, CrowdView, CurbLines,
    Gives, HerOnTheStreet, HutLines, Landed, LaneBodyNow, PastHer, PastHerAnswer, Pockets,
    RoadBefore, StandsNow, Traffic, TurnNow, Turns, WayFinder,
};
use base::{Cell, Color, GroundShape, HerGround, Random, Rect, Vec2};
use facts::{
    CityNow, GateId, HeldFor, MoveId, MoveProposal, Mover, Moves, TrafficSignals, WorldMap,
};

/// Where a body is in its lane at this moment, and what is ahead of it. Unlike [`LaneBodyNow`], which is made at the end
/// of a step for others, this changes with every call that changes the body.
#[derive(Clone, Debug, PartialEq)]
pub struct LaneNow {
    pub place: Vec2,
    pub heading: Vec2,
    /// Its street runs up the picture; which street of those that do, and which of its lanes, by the tile across it.
    pub runs_up: bool,
    pub corridor: i64,
    pub lane: i64,
    /// 1 for one that goes the way the places along the street grow, else -1.
    pub direction: f64,
    /// The line of its lane, across the street.
    pub center: f64,
    /// px it keeps off that line.
    pub off_its_line: f64,
    /// px a second: now, and with nothing before it.
    pub speed: f64,
    pub cruise: f64,
    /// The crossing street whose box it stands in, or came round the corner in.
    pub junction: Option<i64>,
    /// The turn it has taken, and the straight that is left before its arc.
    pub turn: Option<TurnNow>,
    pub run_up: f64,
    /// It came round a corner and its tail is still in the box.
    pub has_just_turned_in: bool,
    /// How far it looks ahead, in px and in tiles, and how many tiles off the first is it cannot go on over.
    pub lookahead: f64,
    pub lookahead_tiles: u32,
    pub blocked_in: Option<u32>,
    /// The one ahead in its lane: how far, how fast.
    pub gap_ahead: f64,
    pub leader_speed: f64,
    /// px to where it has to stand for a junction and for a boom, infinite for neither.
    pub junction_hold: f64,
    pub gate_hold: f64,
    /// The hut it comes to, and how far that is.
    pub hut_ahead: Option<(GateId, f64)>,
}

impl LaneNow {
    /// How far along its street, and how far across it.
    pub fn along(&self) -> f64 {
        if self.runs_up {
            self.place.y()
        } else {
            self.place.x()
        }
    }
    pub fn across(&self) -> f64 {
        if self.runs_up {
            self.place.x()
        } else {
            self.place.y()
        }
    }
    /// It is on the arc of its turn, past the straight before it.
    pub fn is_in_the_arc(&self) -> bool {
        self.turn.is_some() && self.run_up <= 0.0
    }
}

/// What sets a walker and a car apart: the body asks this at the points where the two differ. The body is lent for the
/// call, so a kind keeps its own state and never the body. What a kind has nothing to say to has a body here that says
/// nothing.
pub trait LaneKind {
    // ---- what it is
    /// What stops it on the ground, bodies of today included, going the way it goes.
    fn mover(&self) -> Mover;
    fn shape(&self) -> GroundShape;
    /// It goes along streets that run so from now on: its sizes are those of one that does.
    fn run_along(&mut self, runs_up: bool);
    /// From its middle to its front.
    fn nose(&self) -> f64;
    /// The speeds it is given one of, px a second.
    fn speeds(&self) -> (f64, f64);
    /// The ground its body takes along its lane, front and back.
    fn stride_length(&self) -> f64;
    /// The room its picture takes to each side of its place along a street, so that none is set down half in the picture.
    fn picture_reach(&self, runs_up: bool) -> f64;
    /// The colors it is given one of, in the order a draw counts them.
    fn coats(&self) -> &[Color];
    /// As [`ClearRuns::clear_run`] wants it.
    fn clear_ground_kind(&self, runs_up: bool) -> i64;
    /// It does something about what is ahead from so many tiles off, and it looks from its lane's line and not from where
    /// it stands.
    fn acts_within_tiles(&self) -> u32 {
        1
    }
    fn scans_from_its_lane(&self) -> bool {
        false
    }

    // ---- its picture
    /// It is dressed anew from this roll, as it is set down: what its picture goes on from ([`CrowdSeen::dress`],
    /// [`CrowdSeen::way`], where its stride begins). Whatever moves in its picture it draws of generators of its own.
    fn dress(&mut self, seen: &mut CrowdSeen, roll: i64) {
        seen.dress = roll;
    }
    /// Its picture goes on by a step that covered so much: its stride, the way it is drawn in, whether it stands and how
    /// it holds itself then, whether it is shown. The body calls it at the end of every step, also of one nobody saw
    /// (`is_seen` false), whose way is made up for when it is seen again.
    fn go_on_in_its_picture(&mut self, _seen: &mut CrowdSeen, _covered: Vec2, _is_seen: bool) {}

    // ---- where it may be
    /// Where across a street its lanes lie at this tile along it, in tiles.
    fn lane_offsets(&self, city: CityNow<'_>, lane: &LaneNow, along: i64) -> Vec<i64>;
    /// Why it may not be placed as it is by a recipe, `None` where it may.
    fn placement_problem(&self, _city: CityNow<'_>, _lane: &LaneNow) -> Option<&'static str> {
        None
    }
    fn may_stand_off_the_map(&self, _city: CityNow<'_>, _lane: &LaneNow, _tile: Cell) -> bool {
        false
    }
    fn may_be_placed_on(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool;
    /// As above for a place that is rolled, where a tile it may stand on is still a bad one to begin on.
    fn may_be_rolled_onto(&self, _city: CityNow<'_>, _lane: &LaneNow, _tile: Cell) -> bool {
        true
    }
    fn may_stand_on(&self, city: CityNow<'_>, lane: &LaneNow, tile: Cell) -> bool;
    /// Whether one that goes so has to stop before `tile`.
    fn cannot_go_on(&self, city: CityNow<'_>, lane: &LaneNow, runs_up: bool, tile: Cell) -> bool;
    /// A street held for the day is shut to it, and so is the door of one whose people are turned back.
    fn is_shut_by_a_hold(&self) -> bool {
        true
    }
    fn is_shut_by_the_door(&self, _street: base::StreetId) -> bool {
        false
    }
    /// Whether the street at `tile` is shut to it today. The one reading of the day's holds.
    fn is_street_shut_at(&self, city: CityNow<'_>, tile: Cell) -> bool {
        if !city.is_held_at(tile) {
            return false;
        }
        let Some(street) = city.map.street_network().segment_containing(tile) else {
            return self.is_shut_by_a_hold();
        };
        let (holds, street) = (city.today.held_streets(), street.key());
        if !holds.is_crossable(street) {
            return self.is_shut_by_a_hold();
        }
        holds.is_for(street, HeldFor::Door) && self.is_shut_by_the_door(street)
    }
    /// Whether it may stand where it is. The one reading of what a body stands on.
    fn may_stand_here(&self, city: CityNow<'_>, lane: &LaneNow) -> bool {
        let tile = city.world_to_tile(lane.place);
        if self.is_street_shut_at(city, tile) || !city.passable(tile, self.mover()) {
            return false;
        }
        if !city.in_bounds(tile) {
            return self.may_stand_off_the_map(city, lane, tile);
        }
        self.may_be_placed_on(city, lane, tile) && city.is_street(tile)
    }
    fn is_in_a_pocket(&self, _lane: &LaneNow, _streets: &Streets<'_>) -> bool {
        false
    }

    // ---- being set down
    /// Its answer to a hut in its way is drawn, the first draw a body takes.
    fn draw_its_answer_to_a_hut(&mut self, _draws: &mut Random) {}
    /// It chooses a street and a lane of the field; `roll` says whether the street runs up, where that is not weighed. It
    /// says what it chose with [`LaneBody::start_in_a_lane`].
    fn choose_a_lane(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, roll: f64);
    /// It chooses a lane of this one street.
    fn choose_a_lane_of(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _runs_up: bool,
        _corridor: i64,
    ) {
    }
    /// The line of the lane it is in, across the street, where it is.
    fn lane_center_here(&self, city: CityNow<'_>, lane: &LaneNow) -> f64;
    /// It comes in at the open end of a cut-out piece of the city, at this tile along the street. False where it cannot.
    fn enter_at_an_end(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        along: i64,
    ) -> bool;
    /// How far beyond the map it may stand as it comes in, 0 for no farther than its edge; and it is moved there where it
    /// would be seen to appear.
    fn entry_room(&self, _city: CityNow<'_>, _lane: &LaneNow, _at_the_foot: bool) -> f64 {
        0.0
    }
    fn hide_its_entry(&mut self, _body: &mut dyn LaneBody, _city: CityNow<'_>) {}
    fn has_left_the_map(&self, city: CityNow<'_>, lane: &LaneNow, limit: f64) -> bool;
    /// Whether it has room where it was rolled: in its lane, from who crosses it, and ahead.
    fn has_room_here(&self, _body: &dyn LaneBody, _streets: &Streets<'_>) -> bool {
        true
    }
    fn is_clear_of_crossing_traffic(&self, _body: &dyn LaneBody, _streets: &Streets<'_>) -> bool {
        true
    }
    fn can_go_on_from_here(&self, _body: &dyn LaneBody, _streets: &Streets<'_>) -> bool {
        true
    }
    /// What it does once it is set down: it goes behind the last of its lane, and takes its place and the box it stands
    /// in.
    fn join_the_back_of_the_queue(&mut self, _: &mut dyn LaneBody, _: &mut Streets<'_>) {}
    fn claim_the_road_here(&mut self, _body: &dyn LaneBody, _streets: &mut Streets<'_>) {}
    fn hold_the_box_here(&mut self, _body: &dyn LaneBody, _streets: &mut Streets<'_>) {}
    /// It is about to be set down anew or taken out: whatever it holds is given back, a place at a curb, in a line, on a
    /// road, and what it knew of her and the road is forgotten.
    fn on_recycled(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>);

    // ---- its step
    /// Before its step. True where it has moved already, or stands, and there is no more of this step for it.
    fn begin_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) -> bool;
    /// How fast it goes in this step, and how it is seen to go.
    fn paced(&self, speed: f64) -> f64 {
        speed
    }
    fn paced_velocity(&self, _lane: &LaneNow, _streets: &Streets<'_>, moving: Vec2) -> Vec2 {
        moving
    }
    /// Its step, which stands in the list of moves, is kept clear of the figures of the events, or held short of them.
    fn give_way_on_the_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    );
    fn after_the_step(&mut self, _covered: Vec2) {}
    /// It looks ahead from a new tile; and nothing was found there.
    fn on_a_new_look(&mut self, _body: &mut dyn LaneBody, _streets: &mut Streets<'_>, _at: Cell) {}
    fn on_a_clear_road(&mut self) {}
    /// Whether somebody who keeps their place stands on the road before it.
    fn is_blocked_by_a_figure(&self, _lane: &LaneNow, _moves: &Moves) -> bool {
        false
    }
    /// What it does where it cannot go on: turns, turns round, goes round.
    fn divert(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, delta: f64);
    fn has_nowhere_to_turn(&self) -> bool {
        false
    }
    fn on_turned_round(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>);
    /// The body is on its lane's line again.
    fn forget_the_detour(&mut self) {}
    /// How many steps like the last one it is sure to take while nobody sees it, and how many of those need nothing of
    /// it. A walker far off goes on by that ([`CrowdBody::goes_on_quietly`]).
    fn steps_ahead(&mut self, _lane: &LaneNow, _streets: &Streets<'_>, _delta: f64) -> u32 {
        0
    }
    fn is_quiet_for(&self) -> u32 {
        0
    }
    fn let_steps_pass(&mut self, _steps: u32) {}

    // ---- what the keeper tells it, before the step
    /// How it goes past her. The answer is kept and given back as [`LaneKind::past_her`] until the next.
    fn go_past_her(
        &mut self,
        _body: &dyn LaneBody,
        _streets: &Streets<'_>,
        _her: &HerOnTheStreet,
    ) -> PastHerAnswer {
        PastHerAnswer::NOTHING
    }
    fn be_told_of_her(&mut self, _answer: PastHerAnswer) {}
    fn past_her(&self) -> PastHerAnswer {
        PastHerAnswer::NOTHING
    }
    fn be_told_of_the_people(&mut self, _road: RoadBefore) {}
    /// Whether the junction is free but for people, and whether its light is red.
    fn be_told_of_the_junction(&mut self, _is_free_but_for_people: bool, _is_red: bool) {}
    fn waits_for_people(&self) -> bool {
        false
    }
    /// Whether it has the turn over the people at the curb, and how long it has stood before the junction.
    fn has_its_turn(&self) -> bool {
        false
    }
    fn has_stood(&self) -> f64 {
        0.0
    }
    /// How far the road before it is free of the events' figures, looked at as far as `reach`, infinite for all of it.
    fn road_before_a_figure(&self, _lane: &LaneNow, _moves: &Moves, _reach: f64) -> f64 {
        f64::INFINITY
    }
    /// Whether it sounds its horn for her at `her`, on its way within this many seconds.
    fn sounds_its_horn_at(&mut self, _body: &dyn LaneBody, _her: Vec2, _seconds: f64) -> bool {
        false
    }
    /// It keeps out of the way of somebody at `at` who goes `going`; and it was pushed and goes on `away` for so long.
    fn make_way_for(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _at: Vec2,
        _going: Vec2,
    ) {
    }
    fn step_aside(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _away: Vec2,
        _distance: f64,
        _seconds: f64,
    ) {
    }
    /// It stands in the line of the hut ahead of it, goes in and comes out.
    fn keep_in_the_huts_line(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _delta: f64,
    ) {
    }
    fn is_held_at_a_hut(&self) -> bool {
        false
    }
}

/// A body as its kind may read and change it.
pub trait LaneBody {
    fn id(&self) -> CrowdId;
    fn lane(&self) -> &LaneNow;
    /// As others read it, of the last step's end.
    fn now(&self) -> &LaneBodyNow;
    /// Its place in the list of who means to step where.
    fn its_move(&self) -> MoveId;
    /// Its own draws, which nobody else takes from: whatever one body draws moves no other's.
    fn draws(&mut self) -> &mut Random;
    /// The junction it comes to and how far its box is; the box it holds, for which arms, and whether it stands in it.
    fn junction_ahead(&self) -> (Cell, f64);
    fn box_held(&self) -> Option<(Cell, u8, bool)>;
    /// How many steps of `covered` px it takes until it is over the ground it last looked from.
    fn steps_on_this_ground(&self, covered: f64) -> u32;
    fn is_out_of_view(&self, streets: &Streets<'_>) -> bool;

    // ---- where it stands
    /// It stands here at once, and its move with it.
    fn stand_at(&mut self, at: Vec2, streets: &mut Streets<'_>);
    /// It stands so far along its street, across it where it is; and on its lane's line.
    fn stand_along(&mut self, along: f64, streets: &mut Streets<'_>);
    fn stand_on_its_line(&mut self, along: f64, streets: &mut Streets<'_>);
    /// It goes `by` px along its lane.
    fn drive_on(&mut self, by: f64, streets: &mut Streets<'_>);
    /// It goes `travel` px of the straight before its turn, toward its line, and answers with what is left of `travel`
    /// for the arc.
    fn drive_the_run_up(&mut self, travel: f64, delta: f64, streets: &mut Streets<'_>) -> f64;
    /// The body rolled or walked on by so much, for its stride alone.
    fn picture_goes_on(&mut self, covered: Vec2);
    /// It is drawn where it stands from now on and slides there from nowhere: a walker comes out of a hut past it.
    /// [`LaneBody::stand_at`] does not say it by itself, since it moves the body in ordinary steps too.
    fn is_drawn_from_here(&mut self);

    // ---- its lane
    /// It is in this lane from now on, wherever it stands: its street, its lane, its direction and its speed.
    fn start_in_a_lane(&mut self, lane: InALane);
    fn enter_a_lane(&mut self, lane: i64, speed: f64);
    /// It is in this lane of its street, whose line lies at `center`.
    fn step_over_to(&mut self, lane: i64, center: f64);
    /// It has come round a corner into this lane, whose line lies at `center`, out of the street `from_corridor`.
    fn turn_into(&mut self, lane: InALane, center: f64, from_corridor: i64);
    /// Its tail is still in this junction's box.
    fn come_round_a_corner_in(&mut self, junction: Cell);
    /// It is in the box of this crossing street, or in none.
    fn be_in_junction(&mut self, corridor: Option<i64>);
    /// It keeps so far off its lane's line.
    fn keep_off_its_line(&mut self, by: f64);
    /// It looks ahead anew in this step, though its tile is the old one.
    fn look_ahead_afresh(&mut self);

    // ---- its speed and its turn
    fn ease_speed_toward(&mut self, wanted: f64, by: f64);
    fn limit_speed_to(&mut self, limit: f64);
    fn take_the_turn(&mut self, turn: TurnNow, run_up: f64);
    /// The same turn, gone on in or landed elsewhere, with `run_up` as it is now.
    fn change_the_turn(&mut self, turn: TurnNow, run_up: f64);
    fn drop_the_turn(&mut self);

    // ---- what the body does once the call has returned
    fn ask_to_turn_round(&mut self);
    /// It leaves for an edge of the field and comes in anew; while entries are held it stands held back instead.
    fn ask_to_be_set_down_anew(&mut self);
}

/// A lane to be in.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct InALane {
    pub runs_up: bool,
    pub corridor: i64,
    pub lane: i64,
    pub direction: f64,
    pub speed: f64,
}

/// What a body and its kind are lent of the street round them. The keeper puts it together for its step out of what it
/// holds and what the root lends it.
pub struct Streets<'a> {
    pub traffic: &'a mut dyn Traffic,
    pub curbs: &'a mut dyn CurbLines,
    pub huts: &'a mut dyn HutLines,
    pub past_her: &'a dyn PastHer,
    pub turns: &'a dyn Turns,
    pub ways: &'a dyn WayFinder,
    pub field: &'a dyn CrowdField,
    pub pockets: &'a dyn Pockets,
    pub clear: &'a dyn ClearRuns,
    /// The camera's as it stands when the crowd steps.
    pub view: &'a CrowdView,
    /// The city as it is now: whether a tile may be stood on, whether a street is held.
    pub city: CityNow<'a>,
    /// The traffic lights of this step.
    pub lights: &'a TrafficSignals,
    /// Who stands where and means to step where, the events' figures among them, and what a long car tells the crowd's.
    pub moves: &'a mut Moves,
}

/// One body of the crowd, from its making until the crowd lets it go.
///
/// Whatever changes it makes [`CrowdBody::now`] anew before it returns.
pub trait CrowdBody: Gives {
    fn now(&self) -> &LaneBodyNow;
    fn seen(&self) -> &CrowdSeen;
    fn lane(&self) -> &LaneNow;
    fn shape(&self) -> GroundShape;
    /// What its picture covers, for whether it is seen whole.
    fn picture_box(&self) -> Rect;
    fn landed(&self) -> Landed;
    fn past_her(&self) -> PastHerAnswer;
    fn road_before_a_figure(&self, moves: &Moves, reach: f64) -> f64;

    // ---- its step
    /// Goes on by the steps it is already sure of, where nobody sees it. False where it needs its full step after all, and
    /// then nothing was done. `inside` is where no edge of the field is near.
    fn goes_on_quietly(&mut self, streets: &mut Streets<'_>, delta: f64, inside: Rect) -> bool;
    /// Its step: it proposes its move in the list, gives way on it, takes it, and looks ahead.
    fn step(&mut self, streets: &mut Streets<'_>, delta: f64);
    /// It is no longer sure of any step ahead.
    fn end_the_plan(&mut self);
    /// The caret over it is worked out ([`CrowdSeen::caret`]), for a car: from whether its way strikes her and from
    /// [`crate::expected_impact`], both for where she stood in the last picture ([`AllThatLands::her`]). The keeper calls
    /// it after its step; a body no picture has met yet is handed `None` and has no caret.
    fn mark(&mut self, city: CityNow<'_>, lands: Option<&AllThatLands>);

    // ---- its place in the street, before the step
    /// As [`LaneBody::is_drawn_from_here`]. The keeper pulls the cars apart as a day begins and says it of every body after,
    /// or the day's first picture would show them slide.
    fn is_drawn_from_here(&mut self);
    /// It is moved back in its lane by so much, as far as the ground lets it.
    fn nudge_back(&mut self, streets: &mut Streets<'_>, by: f64);
    /// The one ahead of it in its lane, `None` for nobody.
    fn follow(&mut self, ahead: Option<Leader>);
    /// It has to stand after so many px, for a junction and for a boom; infinite for nothing.
    fn hold_at_a_junction(&mut self, after: f64);
    fn hold_at_a_gate(&mut self, after: f64);
    /// The hut before it, and how far that is; then its place in that hut's line.
    fn see_a_hut_ahead(&mut self, hut: Option<(GateId, f64)>);
    fn keep_in_the_huts_line(&mut self, streets: &mut Streets<'_>, delta: f64);
    /// It works out how it goes past her, `None` for one she is nothing to. True where that took working out.
    fn be_told_of_her(&mut self, streets: &Streets<'_>, her: Option<&HerOnTheStreet>) -> bool;
    fn be_told_of_the_people(&mut self, road: RoadBefore);
    fn be_told_of_the_junction(&mut self, is_free_but_for_people: bool, is_red: bool);

    // ---- she and it
    fn make_way_for(&mut self, streets: &mut Streets<'_>, her: Vec2, going: Vec2);
    /// It is moved by so much at once, as the ground lets it; and it goes on so far to the side in the next seconds.
    fn be_pushed(&mut self, streets: &mut Streets<'_>, by: Vec2);
    fn step_aside(&mut self, streets: &mut Streets<'_>, away: Vec2, distance: f64, seconds: f64);
    /// She touches it, or no longer does; one touched already is bumped only once.
    fn is_touched(&self) -> bool;
    fn be_touched(&mut self, is_touched: bool);
    /// It gives a burst of excitement: a bump, a horn, a crash. One under way is begun anew.
    fn startle(&mut self, burst: Burst);
    fn is_startled(&self) -> bool;
    fn sounds_its_horn_at(&mut self, her: Vec2, seconds: f64) -> bool;
    /// Another car ran into it: it stands, and its horn goes on for twice as long.
    fn be_crashed_into(&mut self);
    fn take_what_landed(&mut self, points: f64);

    // ---- where it is set down
    /// It is rolled a place of the field anew, as at a day's beginning; `axis_roll` as in [`SetDown::SomewhereInTheField`].
    fn be_placed_anew(&mut self, streets: &mut Streets<'_>, axis_roll: f64);
    /// It is set down on this stretch of a street, from where to where along it, unseen unless the picture is cut anyway.
    /// False where no roll of a few found it room; then it stands where it stood.
    fn be_seated_on(&mut self, streets: &mut Streets<'_>, on: Seat) -> bool;
    /// Where nobody sees it, it leaves for an edge of the field.
    fn leave_if_unseen(&mut self, streets: &mut Streets<'_>);
    /// Whoever took it is gone with it: it is set down at an edge as somebody else, in a new coat.
    fn be_given_up(&mut self, streets: &mut Streets<'_>);
    /// It goes off the street, out of the list of moves, and gives back whatever it held. It is dropped after, or kept
    /// aside to come in later ([`CrowdBody::come_in_again`]).
    fn go_off_the_street(&mut self, streets: &mut Streets<'_>);
    /// It is in the list of moves again and comes in at an edge.
    fn come_in_again(&mut self, streets: &mut Streets<'_>);
}

/// The one ahead in a lane.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Leader {
    pub gap: f64,
    pub speed: f64,
}

/// A burst of excitement: how much a second at its height, for how long, and how far it reaches at its full and at all.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Burst {
    pub intensity: f64,
    pub seconds: f64,
    pub inner: f64,
    pub outer: f64,
}

/// A stretch of one street to be set down on.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Seat {
    pub runs_up: bool,
    pub corridor: i64,
    pub along: (f64, f64),
    /// The picture is cut in this moment, so it may be set down in it.
    pub is_under_a_cut: bool,
}

/// Makes a body of the crowd. The root's kit implements it, the keeper is lent it.
///
/// **The number is the keeper's**: walkers and cars are counted apart, each from 0 in the order they are made in a day,
/// and a body keeps its number until the crowd lets it go. No number is given twice in a day.
///
/// **The order in which a day's crowd is made**: all walkers, then all cars, each joining the end of the list. For each
/// the keeper takes **one draw from the day's crowd stream, which is that body's `seed`**, and hands every second one the
/// roll 0 and the others the roll 1. From there on the body draws from its own generator alone, in this order: its answer
/// to a hut, its place (its lane, then where along it, again until one fits), its coat. So how many rolls one body needs
/// moves no other. A crowd spread evenly over the city takes two draws for each tile a walker could stand on, the way it
/// goes and then its seed, also for those that are not kept.
pub trait MakesBodies {
    /// The body, on the street and in the list of moves; or why it may not stand there, which only [`SetDown::Here`] can
    /// be told.
    fn make(
        &self,
        id: CrowdId,
        seed: i64,
        down: SetDown,
        streets: &mut Streets<'_>,
    ) -> Result<Box<dyn CrowdBody>, &'static str>;
}

/// Where a new body is set down.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum SetDown {
    /// Anywhere in the field, on a street that runs across the picture for a roll of 0 and up it for 1, where its kind
    /// does not weigh the streets itself.
    SomewhereInTheField { axis_roll: f64 },
    /// Here and nowhere else, at this speed or at one it draws.
    Here {
        place: Vec2,
        heading: Vec2,
        speed: Option<f64>,
    },
}

/// A body of a test: it goes straight on at its speed, and writes down what it is told.
#[derive(Clone, Debug)]
pub struct FakeLaneBody {
    pub now: LaneBodyNow,
    pub lane: LaneNow,
    pub seen: CrowdSeen,
    pub its_move: MoveId,
    pub draws: Random,
    pub steps: u32,
    /// What was called of it that a fake does nothing about, by the call's name, in order.
    pub asked: Vec<&'static str>,
    pub touched: bool,
    pub landed: Landed,
}

impl FakeLaneBody {
    /// A body that stands at `place` turned to `heading`, in the list of moves.
    pub fn standing(id: CrowdId, place: Vec2, heading: Vec2, moves: &mut Moves) -> Self {
        let now = LaneBodyNow::standing(id, place, heading);
        let lane = LaneNow {
            place,
            heading,
            runs_up: now.runs_up,
            corridor: 0,
            lane: 0,
            direction: if heading.x() + heading.y() < 0.0 {
                -1.0
            } else {
                1.0
            },
            center: if now.runs_up { place.x() } else { place.y() },
            off_its_line: 0.0,
            speed: 0.0,
            cruise: 0.0,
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
        };
        let seen = CrowdSeen {
            id,
            place,
            place_before: place,
            heading,
            velocity: Vec2::default(),
            way: 0,
            is_shown: true,
            dress: 0,
            coat: Color::WHITE,
            travelled: 0.0,
            covered_last_step: 0.0,
            is_standing: true,
            stands: StandsNow::default(),
            burst: BurstLeft::default(),
            caret: None,
        };
        Self {
            now,
            lane,
            seen,
            its_move: moves.proposed.join(MoveProposal::new(true), place),
            draws: Random::new(0),
            steps: 0,
            asked: Vec::new(),
            touched: false,
            landed: Landed::default(),
        }
    }

    /// It goes at this speed from now on.
    pub fn going_at(mut self, speed: f64) -> Self {
        self.lane.speed = speed;
        self.lane.cruise = speed;
        self.now.speed = speed;
        self.now.cruise = speed;
        self.now.velocity = self.now.heading * speed;
        self.seen.velocity = self.now.velocity;
        self
    }

    /// It is at `at`, in every value of it.
    pub fn is_at(&mut self, at: Vec2) {
        self.now.place = at;
        self.now.along = at.dot(self.now.heading);
        self.lane.place = at;
        self.seen.place = at;
    }
}

impl LaneBody for FakeLaneBody {
    fn id(&self) -> CrowdId {
        self.now.id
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
        self.now
            .junction_ahead
            .unwrap_or((Cell::default(), f64::INFINITY))
    }
    fn box_held(&self) -> Option<(Cell, u8, bool)> {
        self.now
            .box_held
            .map(|(junction, arms)| (junction, arms, true))
    }
    fn steps_on_this_ground(&self, _covered: f64) -> u32 {
        0
    }
    fn is_out_of_view(&self, streets: &Streets<'_>) -> bool {
        streets
            .view
            .is_beyond(self.now.place, 0.0, streets.field.looks_at())
    }
    fn stand_at(&mut self, at: Vec2, streets: &mut Streets<'_>) {
        self.is_at(at);
        if let Some(its_move) = streets.moves.proposed.the_move_mut(self.its_move) {
            its_move.place(at);
        }
    }
    fn stand_along(&mut self, along: f64, streets: &mut Streets<'_>) {
        let across = self.lane.across();
        let at = if self.lane.runs_up {
            Vec2::new(across, along)
        } else {
            Vec2::new(along, across)
        };
        self.stand_at(at, streets);
    }
    fn stand_on_its_line(&mut self, along: f64, streets: &mut Streets<'_>) {
        self.stand_along(along, streets);
    }
    fn drive_on(&mut self, by: f64, streets: &mut Streets<'_>) {
        self.stand_along(self.lane.along() + by * self.lane.direction, streets);
    }
    fn drive_the_run_up(&mut self, travel: f64, _delta: f64, streets: &mut Streets<'_>) -> f64 {
        let straight = travel.min(self.lane.run_up);
        self.drive_on(straight, streets);
        self.lane.run_up -= straight;
        travel - straight
    }
    fn picture_goes_on(&mut self, covered: Vec2) {
        self.seen.travelled += covered.length();
        self.seen.covered_last_step = covered.length();
    }
    fn is_drawn_from_here(&mut self) {
        self.seen.place_before = self.seen.place;
        self.seen.covered_last_step = 0.0;
    }
    fn start_in_a_lane(&mut self, lane: InALane) {
        self.lane.runs_up = lane.runs_up;
        self.lane.corridor = lane.corridor;
        self.lane.lane = lane.lane;
        self.lane.direction = lane.direction;
        self.lane.speed = lane.speed;
    }
    fn enter_a_lane(&mut self, lane: i64, speed: f64) {
        self.lane.lane = lane;
        self.lane.speed = speed;
    }
    fn step_over_to(&mut self, lane: i64, center: f64) {
        self.lane.lane = lane;
        self.lane.center = center;
    }
    fn turn_into(&mut self, lane: InALane, center: f64, from_corridor: i64) {
        self.start_in_a_lane(lane);
        self.lane.center = center;
        self.lane.junction = Some(from_corridor);
    }
    fn come_round_a_corner_in(&mut self, _junction: Cell) {
        self.lane.has_just_turned_in = true;
    }
    fn be_in_junction(&mut self, corridor: Option<i64>) {
        self.lane.junction = corridor;
    }
    fn keep_off_its_line(&mut self, by: f64) {
        self.lane.off_its_line = by;
    }
    fn look_ahead_afresh(&mut self) {
        self.asked.push("look_ahead_afresh");
    }
    fn ease_speed_toward(&mut self, wanted: f64, by: f64) {
        let off = wanted - self.lane.speed;
        self.lane.speed += off.clamp(-by, by);
    }
    fn limit_speed_to(&mut self, limit: f64) {
        self.lane.speed = self.lane.speed.min(limit);
    }
    fn take_the_turn(&mut self, turn: TurnNow, run_up: f64) {
        self.change_the_turn(turn, run_up);
    }
    fn change_the_turn(&mut self, turn: TurnNow, run_up: f64) {
        self.now.turn = Some(turn);
        self.lane.turn = Some(turn);
        self.lane.run_up = run_up;
    }
    fn drop_the_turn(&mut self) {
        self.now.turn = None;
        self.lane.turn = None;
        self.lane.run_up = 0.0;
    }
    fn ask_to_turn_round(&mut self) {
        self.asked.push("ask_to_turn_round");
    }
    fn ask_to_be_set_down_anew(&mut self) {
        self.asked.push("ask_to_be_set_down_anew");
    }
}

impl Gives for FakeLaneBody {
    fn gives_at(&self, _world: &dyn WorldMap, _at: Vec2, _after: f64) -> f64 {
        0.0
    }
    fn horizon(&self) -> f64 {
        0.0
    }
    fn strikes(&self, _world: &dyn WorldMap, _her: &HerGround) -> bool {
        false
    }
}

impl CrowdBody for FakeLaneBody {
    fn now(&self) -> &LaneBodyNow {
        &self.now
    }
    fn seen(&self) -> &CrowdSeen {
        &self.seen
    }
    fn lane(&self) -> &LaneNow {
        &self.lane
    }
    fn shape(&self) -> GroundShape {
        GroundShape::point(self.now.nose.max(1.0))
    }
    fn picture_box(&self) -> Rect {
        Rect::at(self.now.place, Vec2::default())
    }
    fn landed(&self) -> Landed {
        self.landed
    }
    fn past_her(&self) -> PastHerAnswer {
        PastHerAnswer::NOTHING
    }
    fn road_before_a_figure(&self, _moves: &Moves, _reach: f64) -> f64 {
        f64::INFINITY
    }
    fn goes_on_quietly(&mut self, _: &mut Streets<'_>, _delta: f64, _inside: Rect) -> bool {
        false
    }
    fn step(&mut self, streets: &mut Streets<'_>, delta: f64) {
        self.steps += 1;
        self.seen.place_before = self.now.place;
        self.drive_on(self.lane.speed * delta, streets);
    }
    fn end_the_plan(&mut self) {
        self.asked.push("end_the_plan");
    }
    fn mark(&mut self, _city: CityNow<'_>, lands: Option<&AllThatLands>) {
        self.asked
            .push(if lands.is_some() { "mark" } else { "unmark" });
    }
    fn is_drawn_from_here(&mut self) {
        LaneBody::is_drawn_from_here(self);
    }
    fn nudge_back(&mut self, streets: &mut Streets<'_>, by: f64) {
        self.drive_on(-by, streets);
    }
    fn follow(&mut self, ahead: Option<Leader>) {
        self.lane.gap_ahead = ahead.map_or(f64::INFINITY, |ahead| ahead.gap);
        self.lane.leader_speed = ahead.map_or(0.0, |ahead| ahead.speed);
        self.now.gap_ahead = self.lane.gap_ahead;
        self.now.leader_speed = self.lane.leader_speed;
    }
    fn hold_at_a_junction(&mut self, after: f64) {
        self.lane.junction_hold = after;
        self.now.junction_hold = after;
    }
    fn hold_at_a_gate(&mut self, after: f64) {
        self.lane.gate_hold = after;
        self.now.gate_hold = after;
    }
    fn see_a_hut_ahead(&mut self, hut: Option<(GateId, f64)>) {
        self.lane.hut_ahead = hut;
    }
    fn keep_in_the_huts_line(&mut self, _streets: &mut Streets<'_>, _delta: f64) {}
    fn be_told_of_her(&mut self, _streets: &Streets<'_>, _her: Option<&HerOnTheStreet>) -> bool {
        false
    }
    fn be_told_of_the_people(&mut self, road: RoadBefore) {
        self.now.waits_for_people = road.waits_before_the_junction;
    }
    fn be_told_of_the_junction(&mut self, _is_free_but_for_people: bool, _is_red: bool) {}
    fn make_way_for(&mut self, _streets: &mut Streets<'_>, _her: Vec2, _going: Vec2) {
        self.asked.push("make_way_for");
    }
    fn be_pushed(&mut self, streets: &mut Streets<'_>, by: Vec2) {
        self.stand_at(self.now.place + by, streets);
    }
    fn step_aside(&mut self, _: &mut Streets<'_>, _away: Vec2, _distance: f64, _seconds: f64) {
        self.asked.push("step_aside");
    }
    fn is_touched(&self) -> bool {
        self.touched
    }
    fn be_touched(&mut self, is_touched: bool) {
        self.touched = is_touched;
    }
    fn startle(&mut self, _burst: Burst) {
        self.asked.push("startle");
    }
    fn is_startled(&self) -> bool {
        self.asked.contains(&"startle")
    }
    fn sounds_its_horn_at(&mut self, _her: Vec2, _seconds: f64) -> bool {
        false
    }
    fn be_crashed_into(&mut self) {
        self.lane.speed = 0.0;
    }
    fn take_what_landed(&mut self, points: f64) {
        self.landed.ever += points;
        self.landed.lately += points;
    }
    fn be_placed_anew(&mut self, _streets: &mut Streets<'_>, _axis_roll: f64) {
        self.asked.push("be_placed_anew");
    }
    fn be_seated_on(&mut self, streets: &mut Streets<'_>, on: Seat) -> bool {
        self.stand_along(on.along.0, streets);
        true
    }
    fn leave_if_unseen(&mut self, streets: &mut Streets<'_>) {
        if self.is_out_of_view(streets) {
            self.asked.push("leave_if_unseen");
        }
    }
    fn be_given_up(&mut self, _streets: &mut Streets<'_>) {
        self.asked.push("be_given_up");
    }
    fn go_off_the_street(&mut self, streets: &mut Streets<'_>) {
        streets.moves.proposed.leave(self.its_move);
    }
    fn come_in_again(&mut self, streets: &mut Streets<'_>) {
        let its_move = MoveProposal::new(true);
        self.its_move = streets.moves.proposed.join(its_move, self.now.place);
    }
}

/// Makes a [`FakeLaneBody`] that goes at `speed`: where it is asked for, or in the middle of the field, across the picture
/// for a roll of 0 and down it for 1. It refuses no place but those named.
#[derive(Clone, Debug, Default)]
pub struct FakeMakesBodies {
    pub speed: f64,
    pub refused: Vec<Vec2>,
}

impl MakesBodies for FakeMakesBodies {
    fn make(
        &self,
        id: CrowdId,
        seed: i64,
        down: SetDown,
        streets: &mut Streets<'_>,
    ) -> Result<Box<dyn CrowdBody>, &'static str> {
        let (place, heading, speed) = match down {
            SetDown::SomewhereInTheField { axis_roll } => {
                let heading = Vec2::new(1.0 - axis_roll, axis_roll);
                (streets.field.center(), heading, None)
            }
            SetDown::Here { place, .. } if self.refused.contains(&place) => {
                return Err("refused by this fake");
            }
            SetDown::Here {
                place,
                heading,
                speed,
            } => (place, heading, speed),
        };
        let body = FakeLaneBody::standing(id, place, heading, streets.moves);
        let mut body = body.going_at(speed.unwrap_or(self.speed));
        body.draws = Random::new(seed);
        Ok(Box::new(body))
    }
}

/// A kind with one speed that goes the way it wants and gives way to nobody, for whoever steps bodies.
#[derive(Clone, Debug)]
pub struct FakeLaneKind {
    pub mover: Mover,
    pub speed: f64,
    pub past_her: Vec<PastHerAnswer>,
    pub diverted: u32,
}

impl LaneKind for FakeLaneKind {
    fn mover(&self) -> Mover {
        self.mover
    }
    fn shape(&self) -> GroundShape {
        GroundShape::point(1.0)
    }
    fn run_along(&mut self, _runs_up: bool) {}
    fn nose(&self) -> f64 {
        0.0
    }
    fn speeds(&self) -> (f64, f64) {
        (self.speed, self.speed)
    }
    fn stride_length(&self) -> f64 {
        0.0
    }
    fn picture_reach(&self, _runs_up: bool) -> f64 {
        0.0
    }
    fn coats(&self) -> &[Color] {
        &base::palette::COATS[..1]
    }
    fn clear_ground_kind(&self, _runs_up: bool) -> i64 {
        0
    }
    fn lane_offsets(&self, _city: CityNow<'_>, _lane: &LaneNow, _along: i64) -> Vec<i64> {
        vec![0]
    }
    fn may_be_placed_on(&self, _city: CityNow<'_>, _lane: &LaneNow, _tile: Cell) -> bool {
        true
    }
    fn may_stand_on(&self, _city: CityNow<'_>, _lane: &LaneNow, _tile: Cell) -> bool {
        true
    }
    fn cannot_go_on(&self, _: CityNow<'_>, _: &LaneNow, _runs_up: bool, _tile: Cell) -> bool {
        false
    }
    fn choose_a_lane(&mut self, body: &mut dyn LaneBody, _streets: &mut Streets<'_>, roll: f64) {
        body.start_in_a_lane(InALane {
            runs_up: roll >= 0.5,
            corridor: 0,
            lane: 0,
            direction: 1.0,
            speed: self.speed,
        });
    }
    fn lane_center_here(&self, _city: CityNow<'_>, lane: &LaneNow) -> f64 {
        lane.across()
    }
    fn enter_at_an_end(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _along: i64,
    ) -> bool {
        true
    }
    fn has_left_the_map(&self, _city: CityNow<'_>, lane: &LaneNow, limit: f64) -> bool {
        lane.along() < 0.0 || lane.along() > limit
    }
    fn on_recycled(&mut self, _body: &mut dyn LaneBody, _streets: &mut Streets<'_>) {}
    fn begin_step(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _delta: f64,
    ) -> bool {
        false
    }
    fn give_way_on_the_step(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _delta: f64,
    ) {
    }
    fn divert(&mut self, _body: &mut dyn LaneBody, _streets: &mut Streets<'_>, _delta: f64) {
        self.diverted += 1;
    }
    fn on_turned_round(&mut self, _body: &mut dyn LaneBody, _streets: &mut Streets<'_>) {}
    fn be_told_of_her(&mut self, answer: PastHerAnswer) {
        self.past_her.push(answer);
    }
    fn past_her(&self) -> PastHerAnswer {
        self.past_her
            .last()
            .copied()
            .unwrap_or(PastHerAnswer::NOTHING)
    }
}
