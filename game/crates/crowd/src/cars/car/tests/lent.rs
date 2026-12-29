//! A body that is only what a car is lent, and the street round it on the fakes of `ports`: what a car tells its body is
//! written down, and nothing is worked out.

use crate::cars::tests::a_crosswalk;
use base::{Cell, Random, Rect, Vec2};
use facts::{CityMap, CityNow, DrivenWay, MoveId, Moves, Today, TrafficSignals};
use ports::{
    BerthAsk, Brakes, CrowdId, CrowdView, FakeCrowd, FakeField, FakePastHer, FakeTraffic, FakeWays,
    HerCrossing, HerOnTheStreet, InALane, LaneBody, LaneBodyNow, LaneNow, PastHer, PastHerAnswer,
    Pockets, Streets, TurnNow,
};
use std::cell::RefCell;

/// The body: its lane, and what it was told.
#[derive(Clone)]
pub struct Lent {
    pub lane: LaneNow,
    pub now: LaneBodyNow,
    pub draws: Random,
    /// The speed it was last told to ease toward, and by how much in the step.
    pub wanted: Option<f64>,
    pub by: Option<f64>,
    pub stood_at: Vec<Vec2>,
    pub stood_along: Vec<f64>,
    pub drove_on: Vec<f64>,
    /// The box it says it holds, and the lane and speed, then the lane and line, it was last put on.
    pub box_held: Option<(Cell, u8, bool)>,
    pub entered: Option<(i64, f64)>,
    pub stepped_over: Option<(i64, f64)>,
    pub started: Option<InALane>,
}

impl Lent {
    pub fn new(lane: LaneNow) -> Self {
        let now = a_crosswalk::car(&a_crosswalk::streets(), 100.0, lane.speed);
        Self {
            lane,
            now,
            draws: Random::new(1),
            wanted: None,
            by: None,
            stood_at: Vec::new(),
            stood_along: Vec::new(),
            drove_on: Vec::new(),
            box_held: None,
            entered: None,
            stepped_over: None,
            started: None,
        }
    }
}

impl LaneBody for Lent {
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
        MoveId(0)
    }
    fn draws(&mut self) -> &mut Random {
        &mut self.draws
    }
    fn junction_ahead(&self) -> (Cell, f64) {
        (a_crosswalk::JUNCTION, 100.0)
    }
    fn box_held(&self) -> Option<(Cell, u8, bool)> {
        self.box_held
    }
    fn steps_on_this_ground(&self, _covered: f64) -> u32 {
        1
    }
    fn is_out_of_view(&self, _streets: &Streets<'_>) -> bool {
        false
    }
    fn stand_at(&mut self, at: Vec2, _streets: &mut Streets<'_>) {
        self.lane.place = at;
        self.stood_at.push(at);
    }
    fn stand_along(&mut self, along: f64, _streets: &mut Streets<'_>) {
        self.stood_along.push(along);
    }
    fn stand_on_its_line(&mut self, along: f64, _streets: &mut Streets<'_>) {
        self.stood_along.push(along);
    }
    fn drive_on(&mut self, by: f64, _streets: &mut Streets<'_>) {
        self.drove_on.push(by);
    }
    fn drive_the_run_up(&mut self, travel: f64, _delta: f64, _streets: &mut Streets<'_>) -> f64 {
        let on = travel.min(self.lane.run_up);
        self.lane.run_up -= on;
        travel - on
    }
    fn picture_goes_on(&mut self, _covered: Vec2) {}
    fn is_drawn_from_here(&mut self) {}
    fn start_in_a_lane(&mut self, lane: InALane) {
        self.started = Some(lane);
    }
    fn enter_a_lane(&mut self, lane: i64, speed: f64) {
        self.entered = Some((lane, speed));
    }
    fn step_over_to(&mut self, lane: i64, center: f64) {
        self.stepped_over = Some((lane, center));
    }
    fn turn_into(&mut self, lane: InALane, center: f64, _from_corridor: i64) {
        self.lane.runs_up = lane.runs_up;
        self.lane.corridor = lane.corridor;
        self.lane.lane = lane.lane;
        self.lane.direction = lane.direction;
        self.lane.center = center;
    }
    fn come_round_a_corner_in(&mut self, _junction: Cell) {}
    fn be_in_junction(&mut self, _corridor: Option<i64>) {}
    fn keep_off_its_line(&mut self, _by: f64) {}
    fn look_ahead_afresh(&mut self) {}
    fn ease_speed_toward(&mut self, wanted: f64, by: f64) {
        self.wanted = Some(wanted);
        self.by = Some(by);
    }
    fn limit_speed_to(&mut self, limit: f64) {
        self.lane.speed = limit;
    }
    fn take_the_turn(&mut self, turn: TurnNow, run_up: f64) {
        self.lane.turn = Some(turn);
        self.lane.run_up = run_up;
    }
    fn change_the_turn(&mut self, turn: TurnNow, run_up: f64) {
        self.lane.turn = Some(turn);
        self.lane.run_up = run_up;
    }
    fn drop_the_turn(&mut self) {
        self.lane.turn = None;
    }
    fn ask_to_turn_round(&mut self) {}
    fn ask_to_be_set_down_anew(&mut self) {}
}

/// Whether a place may lie in a pocket, and whether its tile does.
#[derive(Clone, Copy, Default)]
pub struct Pocket {
    pub may: bool,
    pub holds: bool,
}

impl Pockets for Pocket {
    fn may_hold(&self, _: Vec2) -> bool {
        self.may
    }
    fn holds(&self, _: Cell) -> bool {
        self.holds
    }
}

/// What she means to a car, as the test says it: the answer to its way, and apart from it whether it may set off.
#[derive(Clone)]
pub struct Says {
    pub of: PastHerAnswer,
    pub may_set_off: bool,
    /// How far over it is to keep, and what it was asked: the ways with how many crosswalks, the reaches, the curbs.
    pub over: f64,
    pub ways: RefCell<Vec<(String, usize)>>,
    pub reaches: RefCell<Vec<f64>>,
    /// The way handed with each of those.
    pub set_off_ways: RefCell<Vec<DrivenWay>>,
    pub curbs: RefCell<Vec<BerthAsk>>,
}

impl PastHer for Says {
    fn of(
        &self,
        _: &DrivenWay,
        brakes: Brakes,
        _: &HerOnTheStreet,
        near: &[HerCrossing],
    ) -> PastHerAnswer {
        self.ways
            .borrow_mut()
            .push((format!("{brakes:?}"), near.len()));
        self.of
    }
    fn may_set_off(&self, way: &DrivenWay, _: &HerOnTheStreet, reach: f64) -> bool {
        self.reaches.borrow_mut().push(reach);
        self.set_off_ways.borrow_mut().push(way.clone());
        self.may_set_off
    }
    fn berth_beside(&self, asked: &BerthAsk) -> f64 {
        self.curbs.borrow_mut().push(asked.clone());
        self.over
    }
}

/// What lies round the body: the city as it is drawn, what is shut in it, and the others' books.
#[derive(Clone)]
pub struct Round {
    pub map: CityMap,
    pub today: Today,
    pub traffic: FakeTraffic,
    /// What she means to the car it asks of; nothing until a test says so.
    pub says: Says,
    pub curbs: FakeTraffic,
    pub huts: FakeCrowd,
    /// Every lane round the body is one nobody gets out of, or may be.
    pub pocket: Pocket,
    pub moves: Moves,
    pub lights: TrafficSignals,
}

impl Round {
    pub fn new(map: CityMap) -> Self {
        Self {
            today: Today::new(&map),
            lights: TrafficSignals::new(&map),
            traffic: FakeTraffic::default(),
            says: Says {
                of: PastHerAnswer::NOTHING,
                may_set_off: true,
                over: 0.0,
                ways: RefCell::default(),
                reaches: RefCell::default(),
                set_off_ways: RefCell::default(),
                curbs: RefCell::default(),
            },
            curbs: FakeTraffic::default(),
            huts: FakeCrowd::default(),
            pocket: Pocket::default(),
            moves: Moves::default(),
            map,
        }
    }
    pub fn city(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }
    pub fn with<T>(&mut self, act: impl FnOnce(&mut Streets<'_>) -> T) -> T {
        let view = CrowdView::default();
        let (ways, turns) = (FakeWays::default(), FakePastHer::default());
        let field = FakeField(Rect::default());
        act(&mut Streets {
            traffic: &mut self.traffic,
            curbs: &mut self.curbs,
            huts: &mut self.huts,
            past_her: &self.says,
            turns: &turns,
            ways: &ways,
            field: &field,
            pockets: &self.pocket,
            clear: &field,
            view: &view,
            city: CityNow {
                map: &self.map,
                today: &self.today,
            },
            lights: &self.lights,
            moves: &mut self.moves,
        })
    }
}
