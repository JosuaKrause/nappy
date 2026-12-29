//! A body of the crowd that stands where a test puts it, answers what the test sets and writes down, with the numbers it
//! was handed, what the keeper tells it.

use super::*;
use std::cell::RefCell;

pub(super) type Log = Rc<RefCell<Vec<String>>>;

#[derive(Clone)]
pub(super) struct Spy {
    pub body: FakeLaneBody,
    pub log: Log,
    /// Whether it goes on by a plan when it is asked to.
    pub quiet: bool,
    /// Whether it sounds its horn.
    pub horn: bool,
    /// Whether it is under a burst already.
    pub startled: bool,
    /// How far the road before it is free of the events' figures.
    pub room: f64,
    /// Whether being told of her took working out.
    pub asks: bool,
    /// Whether it finds room on a seat.
    pub seats: bool,
    /// What it gives wherever it is asked.
    pub gives: f64,
    /// What its picture covers, its place alone with `None`.
    pub picture: Option<Rect>,
    /// Whether it rolls on as it is told of her or of the people, as a car that answers does.
    pub then_moves: bool,
    /// Whether it waits for people once it has been told of its junction, as a car does that finds somebody there.
    pub then_waits: bool,
    /// Whether he goes at 60 px a second and stands for as long as the road says a car keeps him, once he hears of it.
    pub stands_as_told: bool,
}

impl Spy {
    pub fn new(body: FakeLaneBody) -> Self {
        Self {
            body,
            log: Log::default(),
            quiet: false,
            horn: false,
            startled: false,
            room: f64::INFINITY,
            asks: true,
            seats: true,
            gives: 0.0,
            picture: None,
            then_waits: false,
            then_moves: false,
            stands_as_told: false,
        }
    }
    fn move_if_told(&mut self) {
        if self.then_moves {
            self.body.now.speed += 7.0;
            self.body.now.place += Vec2::new(5.0, 0.0);
            self.body.now.along += 5.0;
        }
    }

    fn say(&self, what: String) {
        self.log.borrow_mut().push(what);
    }
}

/// What the log holds of one call, by its name.
pub(super) fn said(log: &Log, call: &str) -> Vec<String> {
    let lines = log.borrow();
    let its = lines
        .iter()
        .filter(|line| line.split(' ').next() == Some(call));
    its.cloned().collect()
}

impl Gives for Spy {
    fn gives_at(&self, _: &dyn WorldMap, _: Vec2, after: f64) -> f64 {
        self.say(format!("gives_at {after}"));
        self.gives
    }
    fn horizon(&self) -> f64 {
        0.0
    }
    fn strikes(&self, _: &dyn WorldMap, _: &HerGround) -> bool {
        false
    }
}

impl CrowdBody for Spy {
    fn now(&self) -> &LaneBodyNow {
        CrowdBody::now(&self.body)
    }
    fn seen(&self) -> &CrowdSeen {
        CrowdBody::seen(&self.body)
    }
    fn lane(&self) -> &LaneNow {
        CrowdBody::lane(&self.body)
    }
    fn shape(&self) -> GroundShape {
        CrowdBody::shape(&self.body)
    }
    fn picture_box(&self) -> Rect {
        let own = CrowdBody::picture_box(&self.body);
        self.picture.unwrap_or(own)
    }
    fn landed(&self) -> Landed {
        CrowdBody::landed(&self.body)
    }
    fn burst(&self) -> Option<ports::Burst> {
        CrowdBody::burst(&self.body)
    }
    fn past_her(&self) -> PastHerAnswer {
        PastHerAnswer::NOTHING
    }
    fn road_before_a_figure(&self, _: &Moves, reach: f64) -> f64 {
        self.say(format!("road_before_a_figure {reach}"));
        self.room
    }
    fn goes_on_quietly(&mut self, _: &mut Streets<'_>, delta: f64, inside: Rect) -> bool {
        self.say(format!("quiet {delta} {inside:?}"));
        self.quiet
    }
    fn step(&mut self, streets: &mut Streets<'_>, delta: f64) {
        self.say(format!("step {delta}"));
        CrowdBody::step(&mut self.body, streets, delta);
    }
    fn end_the_plan(&mut self) {
        self.say("end_the_plan".into());
    }
    fn hear_of_the_line(&mut self, _: &Streets<'_>) {
        self.say("hear_of_the_line".into());
    }
    fn hear_of_the_cars(&mut self, streets: &Streets<'_>) {
        self.say("hear_of_the_cars".into());
        if let CrowdId::Walker(who) = self.body.now.id
            && self.stands_as_told
        {
            let stands = streets.traffic.stands_before_a_car(who);
            self.body.now.velocity = if stands {
                Vec2::ZERO
            } else {
                self.body.now.heading * 60.0
            };
        }
    }
    fn mark(&mut self, _: CityNow<'_>, lands: Option<&AllThatLands>) {
        self.say(format!("mark {}", lands.map_or(0.0, |lands| lands.total)));
    }
    fn is_drawn_from_here(&mut self) {
        self.say("is_drawn_from_here".into());
    }
    fn nudge_back(&mut self, streets: &mut Streets<'_>, by: f64) {
        self.say(format!("nudge_back {by}"));
        CrowdBody::nudge_back(&mut self.body, streets, by);
    }
    fn follow(&mut self, ahead: Option<Leader>) {
        CrowdBody::follow(&mut self.body, ahead);
    }
    fn hold_at_a_junction(&mut self, after: f64) {
        CrowdBody::hold_at_a_junction(&mut self.body, after);
    }
    fn hold_at_a_gate(&mut self, after: f64) {
        CrowdBody::hold_at_a_gate(&mut self.body, after);
    }
    fn see_a_hut_ahead(&mut self, hut: Option<(GateId, f64)>) {
        self.say(format!("hut_ahead {hut:?}"));
    }
    fn keep_in_the_huts_line(&mut self, _: &mut Streets<'_>, delta: f64) {
        self.say(format!("keep_in_line {delta}"));
    }
    fn be_told_of_her(&mut self, _: &Streets<'_>, her: Option<&HerOnTheStreet>) -> bool {
        self.say(match her {
            Some(her) => format!("told_of_her {her:?}"),
            None => "told_of_nobody".into(),
        });
        self.move_if_told();
        self.asks && her.is_some()
    }
    fn be_told_of_the_people(&mut self, road: RoadBefore) {
        self.say(format!("told_of_people {road:?}"));
        self.move_if_told();
    }
    fn be_told_of_the_junction(&mut self, is_free_but_for_people: bool, is_red: bool) {
        self.say(format!("junction {is_free_but_for_people} {is_red}"));
        self.body.now.waits_for_people |= self.then_waits;
        self.move_if_told();
    }
    fn has_stood_its_time_already(&mut self) {
        self.say("has_stood".to_string());
    }
    fn make_way_for(&mut self, _: &mut Streets<'_>, her: Vec2, going: Vec2) {
        self.say(format!("make_way {her:?} {going:?}"));
    }
    fn be_pushed(&mut self, streets: &mut Streets<'_>, by: Vec2) {
        self.say(format!("pushed {by:?}"));
        CrowdBody::be_pushed(&mut self.body, streets, by);
    }
    fn step_aside(&mut self, _: &mut Streets<'_>, away: Vec2, distance: f64, seconds: f64) {
        self.say(format!("step_aside {away:?} {distance} {seconds}"));
    }
    fn is_touched(&self) -> bool {
        CrowdBody::is_touched(&self.body)
    }
    fn be_touched(&mut self, is_touched: bool) {
        CrowdBody::be_touched(&mut self.body, is_touched);
    }
    fn startle(&mut self, burst: Burst) {
        self.say(format!("startle {burst:?}"));
        self.startled = true;
    }
    fn is_startled(&self) -> bool {
        self.startled
    }
    fn sounds_its_horn_at(&mut self, her: Vec2, seconds: f64) -> bool {
        self.say(format!("horn {her:?} {seconds}"));
        self.horn
    }
    fn be_crashed_into(&mut self) {
        self.say("crashed".into());
    }
    fn take_what_landed(&mut self, points: f64) {
        self.say(format!("landed {points}"));
    }
    fn be_placed_anew(&mut self, _: &mut Streets<'_>, axis_roll: f64) {
        self.say(format!("placed_anew {axis_roll}"));
    }
    fn be_seated_on(&mut self, streets: &mut Streets<'_>, on: Seat) -> bool {
        self.say(format!("seated {}", on.is_under_a_cut));
        self.seats && CrowdBody::be_seated_on(&mut self.body, streets, on)
    }
    fn leave_if_unseen(&mut self, _: &mut Streets<'_>) {
        self.say("leave_if_unseen".into());
    }
    fn be_given_up(&mut self, _: &mut Streets<'_>) {
        self.say("given_up".into());
    }
    fn go_off_the_street(&mut self, streets: &mut Streets<'_>) {
        self.say("off_the_street".into());
        CrowdBody::go_off_the_street(&mut self.body, streets);
    }
    fn come_in_again(&mut self, streets: &mut Streets<'_>) {
        self.say("comes_in_again".into());
        CrowdBody::come_in_again(&mut self.body, streets);
    }
}
