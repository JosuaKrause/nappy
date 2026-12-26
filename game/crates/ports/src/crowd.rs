//! **The seam "the crowd's seams"**, and what the crowd's three parts ask of each other.
//!
//! An event reaches the crowd through [`PassersBy`], [`HutLines`] and [`CarsMakeWay`] and through nothing else, and in
//! each the crowd chooses and moves while the event only asks. Below them stand the traits between `walkers`, `cars`
//! and `crowd-keeper`; no other part names those.

use crate::{CarId, CrowdId, HerOnTheStreet, WalkerId};
use base::{Cell, Color, HerGround, Random, Rect, StreetLane, Vec2, VehicleFootprint};
use facts::{CityNow, DrivenWay, GateId, Mover, Moves};

/// Who walks near an event. `crowd-keeper` implements it.
pub trait PassersBy {
    /// The nearest walker to `at` within `reach` whom the picture shows whole and who is on a sidewalk or a crosswalk:
    /// whom a van may stop for.
    fn walker_near(&self, at: Vec2, reach: f64) -> Option<(WalkerId, Vec2)>;
    /// Where this walker is now, seen or not, `None` once it was set down anew or is farther from `at` than `reach`.
    fn walker_still_near(&self, walker: WalkerId, at: Vec2, reach: f64) -> Option<Vec2>;
    /// The crowd gives this walker up to whoever reached it, and sets it down at the field's edge in a new coat, so that
    /// the crowd's number is the day's. Answers where it was and its coat, `None` where it is no longer there to take.
    fn give_up_the_walker(&mut self, walker: WalkerId) -> Option<(Vec2, Color)>;
}

/// The line at a checkpoint's hut, where one body at a time goes in. Walkers of the crowd and a neighbor of an event
/// stand in the same line. `walkers` implements it. A place in it is given back by [`HutLines::leave`] on every way
/// out, or the hut is shut for the day.
pub trait HutLines {
    fn huts(&self) -> &[GateId];
    /// Where one goes in at.
    fn stands_at(&self, hut: GateId) -> Vec2;
    /// How far off somebody sees the line and joins it.
    fn seen_from(&self, hut: GateId) -> f64;
    /// How far somebody at `at`, going `way`, is from the hut's near side; `None` for one it is not ahead of.
    fn in_front_of(&self, hut: GateId, at: Vec2, way: Vec2, reach: f64) -> Option<f64>;
    fn join(&mut self, hut: GateId, who: InLine);
    /// Its place in the line, 0 for the next; `None` where it is not in it.
    fn place_of(&self, hut: GateId, who: InLine) -> Option<u32>;
    /// Whether it may go in now, and if so it is in.
    fn admit(&mut self, hut: GateId, who: InLine) -> bool;
    fn leave(&mut self, hut: GateId, who: InLine);
}

/// Who may stand in a hut's line.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum InLine {
    Walker(WalkerId),
    Event(facts::EventId),
}

/// The road is made free for a body laid on it after dawn, and at a day's beginning. `crowd-keeper` implements it.
pub trait CarsMakeWay {
    /// Takes every car on `ground` off to an edge of the field.
    fn recycle_cars_on(&mut self, ground: Rect);
    /// No new car comes in until [`CarsMakeWay::let_cars_in`]; with a patch, none comes in on it.
    fn hold_new_cars(&mut self, on: Option<Vec<Rect>>);
    fn let_cars_in(&mut self);
}

/// The crowd as those who are not of it read it.
pub trait Crowd: PassersBy + CarsMakeWay {
    /// Every body, in the crowd's own order.
    fn bodies(&self) -> &[LaneBodyNow];
    /// The car that hit her today.
    fn car_that_struck_her(&self) -> Option<CarId>;
}

/// One body of the crowd as the others read it: made at the end of its own step.
#[derive(Clone, Debug, PartialEq)]
pub struct LaneBodyNow {
    pub id: CrowdId,
    pub place: Vec2,
    pub heading: Vec2,
    /// px a second on the picture.
    pub velocity: Vec2,
    /// px a second along its lane.
    pub speed: f64,
    /// Its lane's number, the same for all who go one way in it.
    pub lane: LaneKey,
    /// How far along its lane it is, growing the way it goes; the queue is sorted by it.
    pub along: f64,
    /// From its middle to its front.
    pub nose: f64,
    /// The junction it comes to, and how far its box is.
    pub junction_ahead: Option<(Cell, f64)>,
    /// The junction whose box it holds, and for which arms.
    pub box_held: Option<(Cell, u8)>,
    /// The turn it has taken or is committed to.
    pub turn: Option<TurnNow>,
    pub is_held_back: bool,
    pub is_out_of_sight: bool,
    pub is_held_at_a_hut: bool,
}

/// A lane's number.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct LaneKey(pub i32);

/// What the picture of a body of the crowd is made from, once a step. `figures` makes the picture.
#[derive(Clone, Debug, PartialEq)]
pub struct CrowdSeen {
    pub id: CrowdId,
    pub place: Vec2,
    pub place_before: Vec2,
    pub heading: Vec2,
    /// The roll its coat, its walk and its make come from.
    pub dress: u32,
    pub coat: Color,
    /// px it covered since it was set down, which its stride is read from.
    pub travelled: f64,
    pub is_standing: bool,
    /// The caret over a car that comes for her.
    pub caret: Option<crate::Caret>,
}

/// What sets a walker and a car apart. `walkers` steps every body and asks this at the points where the two differ;
/// `walkers` implements it for people and `cars` for cars. The body is lent for the call, so a kind keeps its own state
/// and never the body.
pub trait LaneKind {
    fn mover(&self) -> Mover;
    /// The speeds it is given one of, px a second.
    fn speeds(&self) -> (f64, f64);
    /// Where across a corridor its lanes lie, in tiles.
    fn lane_offsets(&self, along: i32) -> Vec<i32>;
    fn may_be_placed_on(&self, city: CityNow<'_>, tile: Cell) -> bool;
    fn may_stand_on(&self, city: CityNow<'_>, tile: Cell) -> bool;
    /// Before its step: whether it moves at all in this one.
    fn begin_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    ) -> bool;
    /// How it goes in this step, of the way it wants.
    fn paced(&mut self, body: &dyn LaneBody, streets: &mut Streets<'_>, wanted: Vec2) -> Vec2;
    /// Its step is kept clear of the figures of the events, or held short of them.
    fn give_way_on_the_step(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
    );
    /// What it does where it cannot go on: turns, turns round, goes round.
    fn divert(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>, delta: f64);
    /// It was set down anew.
    fn on_recycled(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>);
    /// The ground its body takes along its lane, front and back.
    fn stride_length(&self) -> f64;
    /// Told by the keeper before the step what she means to it; a walker does nothing with it.
    fn be_told_of_her(&mut self, body: &dyn LaneBody, her: PastHerAnswer);
    /// Told who is on the road before it, and whether the junction is free but for them.
    fn be_told_of_the_road(&mut self, body: &dyn LaneBody, road: RoadBefore);
    /// Whether it has the turn over the people at the curb.
    fn has_its_turn(&self) -> bool;
    /// Whether the box ahead of its nose covers `her`, at this many times its own width: 1 strikes, 2 sounds the horn.
    /// The box behind its middle is nobody's danger. A walker's covers nobody.
    fn covers_ahead(&self, body: &dyn LaneBody, her: Vec2, widths: f64) -> bool;
    /// Whether it sounds its horn for somebody it reaches in this many seconds.
    fn sounds_its_horn_at(&mut self, body: &dyn LaneBody, her: Vec2, seconds: f64) -> bool;
}

/// A body as its kind may read and change it.
pub trait LaneBody {
    fn now(&self) -> &LaneBodyNow;
    /// Its place in the list of who means to step where.
    fn its_move(&self) -> facts::MoveId;
    /// It comes to stand here in this step.
    fn move_to(&mut self, at: Vec2);
    fn take_the_turn(&mut self, turn: TurnNow, run_up: f64);
    fn drop_the_turn(&mut self);
    /// Moved sideways inside its lane, or back in the queue.
    fn nudge(&mut self, by: Vec2);
    /// It stands on the map anew at an edge, as if it had left.
    fn re_enter(&mut self);
}

/// What a kind is lent of the street round it.
pub struct Streets<'a> {
    pub traffic: &'a mut dyn Traffic,
    pub curbs: &'a mut dyn CurbLines,
    pub huts: &'a mut dyn HutLines,
    pub past_her: &'a dyn PastHer,
    pub turns: &'a dyn Turns,
    pub ways: &'a dyn crate::WayFinder,
    /// The city as it is now: whether a tile may be stood on, whether a street is held.
    pub city: CityNow<'a>,
    /// Who stands where and means to step where, the events' figures among them, and what a long car tells the crowd's.
    pub moves: &'a mut Moves,
    pub draws: &'a mut Random,
}

/// Who is on the road, whose junction is whose, and where a gap is. `cars` implements it; `walkers` and `crowd-keeper`
/// ask. Rebuilt by the keeper once a step, and written to by whoever takes a place in it.
pub trait Traffic {
    /// The day's order of a lane, rebuilt from where every body is.
    fn rebuild(&mut self, bodies: &[LaneBodyNow]);
    /// How far the next one ahead of `along` in the lane is.
    fn room_ahead(&self, lane: LaneKey, along: f64) -> Option<f64>;
    /// Takes the junction's box for these arms; one that holds it gives it back when its tail is out.
    fn hold_box(&mut self, junction: Cell, arms: u8);
    /// Takes a place in a lane for this step, so that nobody else is set down there.
    fn claim(&mut self, lane: LaneKey, along: f64);
    /// Whether somebody who goes `over` a road finds a gap to go now.
    fn has_a_gap(&self, over: &WalkOver) -> bool;
    /// Somebody sets out over the road; every car that comes reckons with them until they leave it.
    fn sets_out(&mut self, over: &WalkOver);
    fn leaves(&mut self, who: WalkerId);
    /// What the road before this car is, of the people on it.
    fn road_before(&self, car: CarId) -> RoadBefore;
    /// Whether nobody new may be set down at `at`, since the day began or a road was cut.
    fn is_held(&self, at: Vec2) -> bool;
}

/// Somebody on foot and the road they go over: what the walkers and the cars both reckon with, so that never both go or
/// both stand. A value, since a second reckoning of either sum would let the two disagree.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct WalkOver {
    pub who: WalkerId,
    /// The junction whose crosswalk it is, and which road of it.
    pub junction: Cell,
    pub road: i32,
    pub road_runs_up: bool,
    /// Where across the road they go, and where they are.
    pub line: f64,
    pub place: Vec2,
    pub going: Vec2,
    /// px a second.
    pub pace: f64,
    pub has_waited: f64,
}

/// The people on the road before a car.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct RoadBefore {
    /// px to where it has to stand for them, infinite for nobody.
    pub room: f64,
    pub waits_before_the_junction: bool,
    /// The junction is free but for people, and whether the light is red.
    pub is_free_but_for_people: bool,
    pub is_red: bool,
}

/// The places at a curb where people wait. `walkers` implements it, the keeper empties it at a day's end.
pub trait CurbLines {
    /// A place to wait at, taken; the same one while it waits.
    fn take(&mut self, who: WalkerId, over: &WalkOver) -> Vec2;
    /// Every way out gives it back through this.
    fn give_back(&mut self, who: WalkerId);
    fn is_red(&self, junction: Cell, road_runs_up: bool) -> bool;
    fn empty(&mut self);
}

/// The arcs a vehicle takes round a corner. `cars` implements it; walkers, the event cars and the legs ask.
pub trait Turns {
    /// The turn from a lane into an arm for this vehicle, `None` where there is no room for it.
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow>;
    /// Where the body is after this many px of the turn, and its heading.
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2);
}

/// A turn to lay.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct TurnAsk {
    pub vehicle: VehicleFootprint,
    pub at: Vec2,
    pub heading: Vec2,
    pub junction: Cell,
    /// The way it leaves by, one of the four.
    pub out: Cell,
}

/// A turn laid down: enough to go along it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct TurnNow {
    pub junction: Cell,
    pub entry: Vec2,
    pub entry_heading: Vec2,
    pub exit: Vec2,
    pub exit_heading: Vec2,
    pub exit_lane: LaneKey,
    /// Its whole length, and what is covered, in px.
    pub length: f64,
    pub covered: f64,
    /// The room it needs behind where it lands.
    pub room_behind: f64,
}

/// What she means to a car, worked out in one place for the crowd's cars and the events'. `finding-the-way` implements
/// it. Replaces `src/world/way_past_her.gd`.
pub trait PastHer {
    /// How a car that drives goes on, on a road this many px wide.
    fn of(
        &self,
        way: &DrivenWay,
        brakes: Brakes,
        her: &HerOnTheStreet,
        road_px: f64,
    ) -> PastHerAnswer;
    /// Whether one that stands may set off: neither where she is nor where she walks does its way touch her.
    fn may_set_off(&self, way: &DrivenWay, her: &HerOnTheStreet, road_px: f64) -> bool;
    /// How far over toward the middle a vehicle keeps for her inside its lane, in px.
    fn berth_beside(&self, asked: &BerthAsk) -> f64;
}

/// How a car can brake.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Brakes {
    pub speed: f64,
    /// px a second a second, calmly and at its hardest.
    pub calm: f64,
    pub hard: f64,
}

/// What a car does for her.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct PastHerAnswer {
    /// px it may go; infinite where she is nothing to it.
    pub room: f64,
    /// The fastest it may go.
    pub pace: f64,
    pub holds_before_the_junction: bool,
    pub may_set_off: bool,
}

impl PastHerAnswer {
    /// She is nothing to it.
    pub const NOTHING: Self = Self {
        room: f64::INFINITY,
        pace: f64::INFINITY,
        holds_before_the_junction: false,
        may_set_off: true,
    };
}

/// Who keeps over for her, and where.
#[derive(Clone, Debug, PartialEq)]
pub struct BerthAsk {
    pub her: HerGround,
    pub vehicle: VehicleFootprint,
    pub lane: StreetLane,
    pub at: Vec2,
    pub heading: Vec2,
    pub speed: f64,
}

/// The field round her the crowd lives in. `walkers` implements it, the keeper moves it.
pub trait CrowdField {
    fn center_on(&mut self, at: Vec2);
    /// The whole city is the field, behind the title.
    fn use_city_view(&mut self, is_on: bool);
    fn has_left(&self, at: Vec2) -> bool;
    /// Where nobody is set down in sight of an edge.
    fn well_inside(&self) -> Rect;
    /// From where to where along the corridors that run up, or across.
    fn along_bounds(&self, runs_up: bool) -> (f64, f64);
    /// The first and the last corridor of the field that runs so, round `here` where one is given.
    fn corridors(&self, runs_up: bool, here: Option<f64>) -> (i32, i32);
}

/// Where in the lanes a body may be set down. `walkers` implements it. The rooftop camera of the title asks it too.
pub trait LanePlaces {
    /// The stretches of `lane` inside `bounds` a body may stand on.
    fn stretches_within(&self, lane: LaneKey, bounds: (f64, f64)) -> Vec<(f64, f64)>;
    /// The place at `roll` (0 to 1) of all of them together, `None` where there is none.
    fn place_within(&self, lane: LaneKey, bounds: (f64, f64), roll: f64) -> Option<f64>;
}

/// The city seen from above behind the title: where the camera goes. `figures` implements it, the keeper asks, so that
/// nobody comes into its picture from nowhere.
pub trait PanOverTheCity {
    fn picture_at(&self, moment: f64) -> Rect;
    fn is_unseen(&self, at: Vec2, moment: f64) -> bool;
    /// The next body that comes in after `now`: its lane, where along it, and when.
    fn next(&mut self, now: f64) -> Option<(LaneKey, f64, f64)>;
}

/// A body that does what its kind tells it, each thing written down.
#[derive(Clone, Debug)]
pub struct FakeLaneBody {
    pub now: LaneBodyNow,
    pub its_move: facts::MoveId,
    pub nudged: Vec<Vec2>,
    pub entered_anew: u32,
}

impl LaneBody for FakeLaneBody {
    fn now(&self) -> &LaneBodyNow {
        &self.now
    }
    fn its_move(&self) -> facts::MoveId {
        self.its_move
    }
    fn move_to(&mut self, at: Vec2) {
        self.now.place = at;
    }
    fn take_the_turn(&mut self, turn: TurnNow, _run_up: f64) {
        self.now.turn = Some(turn);
    }
    fn drop_the_turn(&mut self) {
        self.now.turn = None;
    }
    fn nudge(&mut self, by: Vec2) {
        self.nudged.push(by);
        self.now.place += by;
    }
    fn re_enter(&mut self) {
        self.entered_anew += 1;
    }
}

/// A kind with one speed that goes the way it wants and gives way to nobody, for whoever steps bodies.
#[derive(Clone, Debug)]
pub struct FakeLaneKind {
    pub mover: Mover,
    pub speed: f64,
    pub told_of_her: Vec<PastHerAnswer>,
    pub diverted: u32,
}

impl LaneKind for FakeLaneKind {
    fn mover(&self) -> Mover {
        self.mover
    }
    fn speeds(&self) -> (f64, f64) {
        (self.speed, self.speed)
    }
    fn lane_offsets(&self, _along: i32) -> Vec<i32> {
        vec![0]
    }
    fn may_be_placed_on(&self, _city: CityNow<'_>, _tile: Cell) -> bool {
        true
    }
    fn may_stand_on(&self, _city: CityNow<'_>, _tile: Cell) -> bool {
        true
    }
    fn begin_step(
        &mut self,
        _body: &mut dyn LaneBody,
        _streets: &mut Streets<'_>,
        _delta: f64,
    ) -> bool {
        true
    }
    fn paced(&mut self, _body: &dyn LaneBody, _streets: &mut Streets<'_>, wanted: Vec2) -> Vec2 {
        wanted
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
    fn on_recycled(&mut self, _body: &mut dyn LaneBody, _streets: &mut Streets<'_>) {}
    fn stride_length(&self) -> f64 {
        0.0
    }
    fn be_told_of_her(&mut self, _body: &dyn LaneBody, her: PastHerAnswer) {
        self.told_of_her.push(her);
    }
    fn be_told_of_the_road(&mut self, _body: &dyn LaneBody, _road: RoadBefore) {}
    fn has_its_turn(&self) -> bool {
        false
    }
    fn covers_ahead(&self, _body: &dyn LaneBody, _her: Vec2, _widths: f64) -> bool {
        false
    }
    fn sounds_its_horn_at(&mut self, _body: &dyn LaneBody, _her: Vec2, _seconds: f64) -> bool {
        false
    }
}

/// A field, places and a pan over a still square.
#[derive(Clone, Copy, Debug)]
pub struct FakeField(pub Rect);

impl CrowdField for FakeField {
    fn center_on(&mut self, at: Vec2) {
        self.0 = Rect::at(at - self.0.size / 2.0, self.0.size);
    }
    fn use_city_view(&mut self, _is_on: bool) {}
    fn has_left(&self, at: Vec2) -> bool {
        !self.0.has_point(at)
    }
    fn well_inside(&self) -> Rect {
        self.0
    }
    fn along_bounds(&self, runs_up: bool) -> (f64, f64) {
        let (from, to) = (self.0.position, self.0.end());
        if runs_up {
            (from.y(), to.y())
        } else {
            (from.x(), to.x())
        }
    }
    fn corridors(&self, _runs_up: bool, _here: Option<f64>) -> (i32, i32) {
        (0, 0)
    }
}

impl LanePlaces for FakeField {
    fn stretches_within(&self, _lane: LaneKey, bounds: (f64, f64)) -> Vec<(f64, f64)> {
        vec![bounds]
    }
    fn place_within(&self, _lane: LaneKey, bounds: (f64, f64), roll: f64) -> Option<f64> {
        Some(bounds.0 + (bounds.1 - bounds.0) * roll)
    }
}

impl PanOverTheCity for FakeField {
    fn picture_at(&self, _moment: f64) -> Rect {
        self.0
    }
    fn is_unseen(&self, at: Vec2, _moment: f64) -> bool {
        !self.0.has_point(at)
    }
    fn next(&mut self, _now: f64) -> Option<(LaneKey, f64, f64)> {
        None
    }
}

/// A crowd of a test: its bodies, its walkers to take, and a line at each hut that really is one.
#[derive(Clone, Debug, Default)]
pub struct FakeCrowd {
    pub bodies: Vec<LaneBodyNow>,
    /// Those an event may choose: number, place, coat.
    pub walkers: Vec<(WalkerId, Vec2, Color)>,
    pub huts: Vec<GateId>,
    /// Where one goes in at each of them, in the same order; (0, 0) for one past its end.
    pub huts_stand_at: Vec<Vec2>,
    pub huts_seen_from: f64,
    pub lines: Vec<(GateId, InLine)>,
    pub inside: Vec<(GateId, InLine)>,
    pub freed: Vec<Rect>,
    pub cars_are_held: bool,
}

impl PassersBy for FakeCrowd {
    fn walker_near(&self, at: Vec2, reach: f64) -> Option<(WalkerId, Vec2)> {
        let far = |walker: &&(WalkerId, Vec2, Color)| walker.1.distance_to(at);
        let near = self.walkers.iter().filter(|walker| far(walker) <= reach);
        near.min_by(|one, two| far(one).total_cmp(&far(two)))
            .map(|walker| (walker.0, walker.1))
    }
    fn walker_still_near(&self, walker: WalkerId, at: Vec2, reach: f64) -> Option<Vec2> {
        let place = self.walkers.iter().find(|here| here.0 == walker)?.1;
        (place.distance_to(at) <= reach).then_some(place)
    }
    fn give_up_the_walker(&mut self, walker: WalkerId) -> Option<(Vec2, Color)> {
        let line = self.walkers.iter().position(|here| here.0 == walker)?;
        let (_, place, coat) = self.walkers.remove(line);
        Some((place, coat))
    }
}

impl CarsMakeWay for FakeCrowd {
    fn recycle_cars_on(&mut self, ground: Rect) {
        self.freed.push(ground);
    }
    fn hold_new_cars(&mut self, _on: Option<Vec<Rect>>) {
        self.cars_are_held = true;
    }
    fn let_cars_in(&mut self) {
        self.cars_are_held = false;
    }
}

impl Crowd for FakeCrowd {
    fn bodies(&self) -> &[LaneBodyNow] {
        &self.bodies
    }
    fn car_that_struck_her(&self) -> Option<CarId> {
        None
    }
}

impl HutLines for FakeCrowd {
    fn huts(&self) -> &[GateId] {
        &self.huts
    }
    fn stands_at(&self, hut: GateId) -> Vec2 {
        let line = self.huts.iter().position(|here| *here == hut);
        line.and_then(|line| self.huts_stand_at.get(line))
            .copied()
            .unwrap_or_default()
    }
    fn seen_from(&self, _hut: GateId) -> f64 {
        self.huts_seen_from
    }
    fn in_front_of(&self, hut: GateId, at: Vec2, way: Vec2, reach: f64) -> Option<f64> {
        let ahead = (self.stands_at(hut) - at).dot(way);
        (ahead >= 0.0 && ahead <= reach).then_some(ahead)
    }
    fn join(&mut self, hut: GateId, who: InLine) {
        if self.place_of(hut, who).is_none() {
            self.lines.push((hut, who));
        }
    }
    fn place_of(&self, hut: GateId, who: InLine) -> Option<u32> {
        let line = self.lines.iter().filter(|(at, _)| *at == hut);
        line.map(|(_, body)| *body)
            .position(|body| body == who)
            .and_then(|place| u32::try_from(place).ok())
    }
    fn admit(&mut self, hut: GateId, who: InLine) -> bool {
        let is_free = !self.inside.iter().any(|(at, _)| *at == hut);
        let goes_in = is_free && self.place_of(hut, who) == Some(0);
        if goes_in {
            self.lines.retain(|line| *line != (hut, who));
            self.inside.push((hut, who));
        }
        goes_in
    }
    fn leave(&mut self, hut: GateId, who: InLine) {
        self.lines.retain(|line| *line != (hut, who));
        self.inside.retain(|line| *line != (hut, who));
    }
}

/// An empty road with every light green: what is taken is written down, and held as long as it is not given back.
#[derive(Clone, Debug, Default)]
pub struct FakeTraffic {
    pub boxes: Vec<(Cell, u8)>,
    pub claimed: Vec<(LaneKey, f64)>,
    pub on_the_road: Vec<WalkOver>,
    pub waiting: Vec<WalkerId>,
    /// No walker finds a gap.
    pub is_full: bool,
    pub is_red: bool,
}

impl Traffic for FakeTraffic {
    fn rebuild(&mut self, _bodies: &[LaneBodyNow]) {
        self.boxes.clear();
        self.claimed.clear();
    }
    fn room_ahead(&self, lane: LaneKey, along: f64) -> Option<f64> {
        let ahead = self
            .claimed
            .iter()
            .filter(|(at, place)| *at == lane && *place > along);
        ahead.map(|(_, place)| place - along).min_by(f64::total_cmp)
    }
    fn hold_box(&mut self, junction: Cell, arms: u8) {
        self.boxes.push((junction, arms));
    }
    fn claim(&mut self, lane: LaneKey, along: f64) {
        self.claimed.push((lane, along));
    }
    fn has_a_gap(&self, _over: &WalkOver) -> bool {
        !self.is_full
    }
    fn sets_out(&mut self, over: &WalkOver) {
        self.on_the_road.push(*over);
    }
    fn leaves(&mut self, who: WalkerId) {
        self.on_the_road.retain(|over| over.who != who);
    }
    fn road_before(&self, _car: CarId) -> RoadBefore {
        RoadBefore {
            room: f64::INFINITY,
            waits_before_the_junction: false,
            is_free_but_for_people: true,
            is_red: self.is_red,
        }
    }
    fn is_held(&self, _at: Vec2) -> bool {
        false
    }
}

impl CurbLines for FakeTraffic {
    fn take(&mut self, who: WalkerId, over: &WalkOver) -> Vec2 {
        if !self.waiting.contains(&who) {
            self.waiting.push(who);
        }
        over.place
    }
    fn give_back(&mut self, who: WalkerId) {
        self.waiting.retain(|here| *here != who);
    }
    fn is_red(&self, _junction: Cell, _road_runs_up: bool) -> bool {
        self.is_red
    }
    fn empty(&mut self) {
        self.waiting.clear();
    }
}

/// She means the same to every car, and no vehicle turns.
#[derive(Clone, Copy, Debug)]
pub struct FakePastHer(pub PastHerAnswer);

impl Default for FakePastHer {
    /// She is nothing to anybody.
    fn default() -> Self {
        Self(PastHerAnswer::NOTHING)
    }
}

impl PastHer for FakePastHer {
    fn of(&self, _: &DrivenWay, _: Brakes, _: &HerOnTheStreet, _: f64) -> PastHerAnswer {
        self.0
    }
    fn may_set_off(&self, _: &DrivenWay, _: &HerOnTheStreet, _: f64) -> bool {
        self.0.may_set_off
    }
    fn berth_beside(&self, _asked: &BerthAsk) -> f64 {
        0.0
    }
}

impl Turns for FakePastHer {
    fn turn_into_an_arm(&self, _asked: &TurnAsk) -> Option<TurnNow> {
        None
    }
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        let share = if turn.length > 0.0 {
            covered / turn.length
        } else {
            1.0
        };
        (
            turn.entry.lerp(turn.exit, share),
            if share < 1.0 {
                turn.entry_heading
            } else {
                turn.exit_heading
            },
        )
    }
}

#[cfg(test)]
mod tests {
    use super::{FakeCrowd, HutLines, InLine};
    use crate::WalkerId;
    use facts::GateId;

    #[test]
    fn the_hut_of_a_test_takes_one_at_a_time_and_frees_only_when_they_leave() {
        let (hut, first, second) = (
            GateId(0),
            InLine::Walker(WalkerId(1)),
            InLine::Walker(WalkerId(2)),
        );
        let mut street = FakeCrowd::default();
        street.join(hut, first);
        street.join(hut, second);
        assert!(!street.admit(hut, second), "the second in the line waits");
        assert!(street.admit(hut, first));
        assert_eq!(street.place_of(hut, second), Some(0));
        assert!(!street.admit(hut, second), "somebody is inside");
        street.leave(hut, first);
        assert!(street.admit(hut, second));
    }
}
