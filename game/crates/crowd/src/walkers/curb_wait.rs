//! Somebody on foot at a curb: whether he waits, where he stands, when he sets out. Replaces
//! `src/crowd/wait_at_the_curb.gd`.
//!
//! Between the curb and the far one he keeps his line and is on the road, which the cars are told
//! (`ports::Traffic::sets_out`). His place at the curb and his being on the road are kept under his number, so every way
//! out gives both back through [`WaitAtTheCurb::let_go`] or what it calls.

use super::curb_ground::{CurbGround, CurbGrounds};
use super::curbs::Curbs;
use base::{
    Vec2, crowd_numbers,
    floats::{clampf, floori, is_zero_approx, maxf, move_toward, snappedf},
    hash::hash_whole,
    tuning,
};
use ports::{Curb, CurbLines, CurbPlace, LaneBody, LaneNow, Streets, WalkOver, WalkerId};
use std::rc::Rc;

/// One pushed so far over the curb is on the road, though he stood.
const PUSHED_OVER: f64 = 14.0;
/// He looks for a gap at every so many steps, and keeps on over the road so many before he is asked again.
const LOOKS_EVERY: u32 = 6;
const KEEPS_ON_FOR: u32 = 5;
/// The most px anybody covers in a step, by which he counts the steps to the curb.
const A_STEP: f64 = 5.0;
/// How far beside his file's line one stands at the most, to either side.
pub(super) const APART: f64 = 4.0;
/// How he makes room for her at his place: so far from her, for so many seconds, no nearer the curb than that, nor than
/// so far behind the one before him.
const CLEAR_OF_THEM: f64 = 24.0;
const MAKES_ROOM_FOR: f64 = 0.8;
const NEAREST: f64 = 6.0;
const BEHIND_ANOTHER: f64 = 14.0;
const PAST_THE_ONE_BEHIND: f64 = 18.0;
const INSIDE_THE_EDGE: f64 = 7.0;
const THERE: f64 = 0.1;
const LOOKS_BEFORE: f64 = 12.0;
/// As good as for ever, for a count of steps.
const NOTHING_AHEAD: u32 = 1 << 20;

/// What a walker knows of the curb he comes to.
#[derive(Clone, Debug)]
pub struct WaitAtTheCurb {
    who: WalkerId,
    grounds: Rc<CurbGrounds>,
    /// He stands for a red light; how far beside the line of his file he stands; and which of six steps he looks on.
    heeds: bool,
    apart: f64,
    looks: u32,
    /// The road before him, and the street he came along: whether it runs up, its number, and his way.
    road: i64,
    runs_up: bool,
    street: i64,
    direction: f64,
    /// How long he has waited with the light his, in seconds, `None` before he has begun to.
    has_waited: Option<f64>,
    is_a_road: bool,
    asked_at: Option<(i64, i64, i64, bool)>,
    asks_in: u32,
    is_at_it: bool,
    curb: Option<Curb>,
    place: Option<CurbPlace>,
    stands: bool,
    has_set_out: bool,
    /// A car on the road cannot stop for him, as he was told before this step.
    stands_before_a_car: bool,
    steers: bool,
    has_settled: bool,
    turns: bool,
    line: f64,
    keeps_line: bool,
    aside_at: f64,
    aside_left: f64,
    goes: f64,
}

impl WaitAtTheCurb {
    pub fn new(who: WalkerId, grounds: &Rc<CurbGrounds>, seed: i64) -> Self {
        let roll = hash_whole(seed);
        Self {
            who,
            grounds: Rc::clone(grounds),
            heeds: (roll % 1000) as f64 / 1000.0 < tuning::CROWD_WAITS_AT_RED,
            apart: APART * (((roll >> 13) % 8) as f64 / 3.5 - 1.0),
            looks: u32::try_from((roll >> 16) % i64::from(LOOKS_EVERY)).unwrap_or(0),
            road: -1,
            runs_up: false,
            street: 0,
            direction: 1.0,
            has_waited: None,
            is_a_road: false,
            asked_at: None,
            asks_in: 0,
            is_at_it: false,
            curb: None,
            place: None,
            stands: false,
            has_set_out: false,
            stands_before_a_car: false,
            steers: false,
            has_settled: false,
            turns: false,
            line: 0.0,
            keeps_line: false,
            aside_at: 0.0,
            aside_left: 0.0,
            goes: 0.0,
        }
    }

    /// Whether a car keeps him where he is, as it was told since his last step. Asked before anything that reads
    /// [`WaitAtTheCurb::holds`].
    pub fn hear_of_the_cars(&mut self, streets: &Streets<'_>) {
        self.stands_before_a_car =
            self.has_set_out && streets.traffic.stands_before_a_car(self.who);
    }
    pub fn holds(&self) -> bool {
        self.stands || self.keeps_line && self.has_waited.is_some() && self.stands_before_a_car
    }
    /// Nothing of this step is left for him: he stands in his place and looks only at every third.
    pub fn rests(&self) -> bool {
        self.has_settled && self.stands && !self.asks_in.is_multiple_of(3)
    }
    /// The share of his pace he goes at while it holds him, below 0 backward.
    pub fn goes(&self) -> f64 {
        if self.stands { self.goes } else { 0.0 }
    }
    pub fn is_over(&self) -> bool {
        self.has_set_out
    }
    pub fn keeps_his_line(&self) -> bool {
        self.keeps_line
    }
    pub fn turns_to_the_road(&self) -> bool {
        self.turns
    }
    pub fn look_at_once(&mut self) {
        self.asks_in = 0;
    }
    pub fn let_steps_pass(&mut self, steps: u32) {
        self.asks_in = self.asks_in.saturating_sub(steps);
    }

    fn ground(&self) -> &CurbGround {
        self.grounds.along(self.runs_up)
    }
    fn to_the_curb(&self, along: f64, direction: f64) -> f64 {
        self.ground()
            .distance_to_the_curb(self.road, along, direction)
    }

    /// Somebody who set out and is not on the road yet stays after all.
    pub fn thinks_again(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) -> bool {
        let lane = body.lane();
        if !self.has_set_out || self.to_the_curb(lane.along(), lane.direction) < 0.0 {
            return false;
        }
        self.asks_in = 0;
        self.has_set_out = false;
        self.leave_the_road(streets);
        self.stop_steering(body);
        true
    }

    /// He makes room at his place for somebody who comes by at `along` his street, nearer the curb where that is free and
    /// else farther back. False where he does not stand there and has to do something else.
    pub fn makes_room(&mut self, lane: &LaneNow, curbs: &dyn CurbLines, along: f64) -> bool {
        if !self.is_at_it
            || self.has_set_out
            || self.keeps_line
            || !(self.stands || self.place.is_some())
        {
            return false;
        }
        let theirs = self.to_the_curb(along, lane.direction);
        let rests = self.rests_at();
        if (theirs - rests).abs() >= CLEAR_OF_THEM {
            return self.stands || rests > theirs;
        }
        let nearer = theirs - CLEAR_OF_THEM;
        let nearest = match (self.curb, self.place) {
            (Some(curb), Some(place)) if curbs.has_somebody_before(curb, place) => {
                let before = CurbPlace {
                    row: place.row - 1,
                    ..place
                };
                curbs.stops_before(curb, before) + BEHIND_ANOTHER
            }
            _ => NEAREST,
        };
        let is_free = nearer >= nearest && self.to_the_curb(lane.along(), lane.direction) < theirs;
        self.aside_at = if is_free {
            nearer
        } else {
            theirs + CLEAR_OF_THEM
        };
        self.aside_left = MAKES_ROOM_FOR;
        self.has_settled = false;
        self.asks_in = 0;
        true
    }

    /// For how many steps from the next one on all he does is to count one down.
    pub fn is_quiet_for(&self, lane: &LaneNow, streets: &Streets<'_>) -> u32 {
        if self.asks_in > 0 {
            let is_held = self.stands
                || self.keeps_line
                    && self.has_waited.is_some()
                    && streets.traffic.stands_before_a_car(self.who);
            return if is_held || self.place.is_some() {
                0
            } else {
                self.asks_in
            };
        }
        if self.is_at_it || self.is_a_road {
            return 0;
        }
        let where_he_is = (
            next_road(lane, streets),
            lane.corridor,
            lane.lane,
            lane.runs_up,
        );
        if self.asked_at == Some(where_he_is) {
            NOTHING_AHEAD
        } else {
            0
        }
    }

    /// He is nobody at a curb any more: the light's green, a turn round the corner, a recycle.
    pub fn let_go(&mut self, body: &mut dyn LaneBody, streets: &mut Streets<'_>) {
        self.asks_in = 0;
        if !self.is_at_it {
            return;
        }
        self.is_at_it = false;
        self.give_back(streets);
        self.leave_the_road(streets);
        self.road = -1;
        self.stands = false;
        self.has_set_out = false;
        self.turns = false;
        self.has_settled = false;
        self.aside_left = 0.0;
        self.goes = 0.0;
        self.stop_steering(body);
    }

    /// One step of it, before he moves. `may_steer` where no sidestep has his line, `is_at_his_pace` where he yields to
    /// nobody.
    pub fn advance(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        delta: f64,
        may_steer: bool,
        is_at_his_pace: bool,
    ) {
        if self.asks_in > 0 {
            self.asks_in -= 1;
            return;
        }
        let lane = body.lane().clone();
        if may_steer
            && self.has_settled
            && self.stands
            && self.aside_left <= 0.0
            && self.place.is_some()
        {
            self.turns = false;
            let is_red = self.has_red(&lane, streets);
            self.counts_his_wait(delta * f64::from(LOOKS_EVERY), is_red);
            self.asks_in = LOOKS_EVERY - 1;
            if is_at_his_pace {
                self.consider_setting_out(body, streets, is_red);
            }
            return;
        }
        let road = next_road_of(&lane, body.junction_ahead().0);
        if self.is_at_it && (road != self.road || lane.runs_up != self.runs_up) {
            self.let_go(body, streets);
        }
        self.runs_up = lane.runs_up;
        self.street = lane.corridor;
        self.direction = lane.direction;
        let grounds = Rc::clone(&self.grounds);
        let ground = grounds.along(self.runs_up);
        let ahead = ground.distance_to_the_curb(road, lane.along(), lane.direction);
        let sidewalk = ground.sidewalk_of(lane.lane);
        let far = ahead - Curbs::reach_of(ground);
        let Some(sidewalk) = sidewalk.filter(|_| far <= 0.0) else {
            self.let_go(body, streets);
            self.asks_in = u32::try_from(floori(maxf(0.0, far) / A_STEP)).unwrap_or(NOTHING_AHEAD);
            return;
        };
        let street = lane.corridor;
        self.road = road;
        let where_he_is = Some((road, street, lane.lane, lane.runs_up));
        if where_he_is != self.asked_at {
            self.asked_at = where_he_is;
            self.is_a_road = ground.leads_over_a_road(streets.city, road, street, lane.lane);
        }
        if !self.is_a_road {
            return;
        }
        self.is_at_it = true;
        let is_red = self.has_red(&lane, streets);
        if !self.has_set_out && (self.stands || self.place.is_some()) {
            self.counts_his_wait(delta, is_red);
        }
        if !may_steer {
            self.has_settled = false;
        }
        let file = u32::from(lane.lane != ground.first_lane(sidewalk));
        self.turns = false;
        let curb = |forward: bool| Curb {
            runs_up: lane.runs_up,
            road,
            street,
            forward,
            first_lane: ground.first_lane(sidewalk),
        };
        if ahead < if self.stands { -PUSHED_OVER } else { 0.0 } {
            self.give_back(streets);
            self.stands = false;
            if -ahead < ground.road_px() {
                if !self.has_set_out {
                    self.sets_out_from_here(&lane, streets);
                }
                if may_steer {
                    self.keep_the_line(body);
                    self.asks_in = KEEPS_ON_FOR;
                }
                return;
            }
            self.has_set_out = false;
            self.leave_the_road(streets);
            self.let_go_of_the_line(body);
            self.go_through(
                body,
                streets,
                curb(lane.direction < 0.0),
                file,
                sidewalk,
                may_steer,
            );
            return;
        }
        if self.has_set_out {
            if may_steer {
                self.keep_the_line(body);
                self.asks_in = KEEPS_ON_FOR;
            }
            return;
        }
        self.let_go_of_the_line(body);
        let curb = curb(lane.direction > 0.0);
        if self.place.is_none() {
            if !is_red || !self.heeds {
                let stops = Curbs::row_stops_before(ground, 0);
                let is_near = ahead <= stops + LOOKS_BEFORE;
                let is_somebody_there = streets.curbs.has_somebody_in(curb, file);
                if !is_red && !is_near && !is_somebody_there {
                    self.asks_in = u32::try_from(floori((ahead - stops) / A_STEP))
                        .unwrap_or(0)
                        .min(LOOKS_EVERY);
                    return;
                }
                if is_near
                    && is_at_his_pace
                    && may_steer
                    && !is_somebody_there
                    && self.is_there_a_gap(&lane, streets)
                {
                    self.sets_out_from_here(&lane, streets);
                    self.keep_the_line(body);
                    return;
                }
                if !is_red && ahead > stops && !is_somebody_there {
                    return;
                }
            }
            self.curb = Some(curb);
            self.place = streets.curbs.take(self.who, curb, file, ahead);
        }
        let rests = self.rests_at();
        let a_step = maxf(lane.speed * delta, THERE);
        if self.place.is_none() && ahead >= rests + a_step {
            self.stands = false;
            return;
        }
        self.aside_left = maxf(0.0, self.aside_left - delta);
        if may_steer && let Some(place) = self.place {
            let mut its_line = ground.line(street, sidewalk, place.file) + self.apart;
            if self.aside_left > 0.0
                && self.aside_at > rests
                && streets
                    .curbs
                    .has_somebody_behind(self.curb.unwrap_or(curb), place)
            {
                its_line = move_toward(
                    its_line,
                    ground.middle_line(street, sidewalk),
                    PAST_THE_ONE_BEHIND,
                );
            }
            self.steer_to(body, its_line, sidewalk);
        }
        self.stands = self.aside_left > 0.0 || ahead < rests + a_step;
        self.goes = if self.stands {
            let at = if self.aside_left > 0.0 {
                self.aside_at
            } else {
                rests
            };
            way_to(at, ahead, a_step)
        } else {
            0.0
        };
        if may_steer {
            self.face_the_road(body.lane());
        }
        let is_still = may_steer || self.goes == 0.0 && !is_steering(body.lane());
        self.looks = (self.looks + 1) % LOOKS_EVERY;
        if self.looks == 0 && (self.has_settled || !is_red && is_still) && is_at_his_pace {
            self.consider_setting_out(body, streets, is_red);
        }
    }

    fn has_red(&self, lane: &LaneNow, streets: &Streets<'_>) -> bool {
        let junction = self
            .grounds
            .along(lane.runs_up)
            .junction(self.road, lane.corridor);
        streets.curbs.is_red(junction, !lane.runs_up)
    }
    fn counts_his_wait(&mut self, delta: f64, is_red: bool) {
        self.has_waited = match self.has_waited {
            _ if is_red => None,
            None => Some(0.0),
            Some(waited) => Some(waited + delta),
        };
    }
    fn rests_at(&self) -> f64 {
        Curbs::row_stops_before(self.ground(), self.place.map_or(0, |place| place.row))
    }

    fn consider_setting_out(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &mut Streets<'_>,
        is_red: bool,
    ) {
        if is_red && self.heeds {
            return;
        }
        if let (Some(curb), Some(place)) = (self.curb, self.place)
            && streets.curbs.has_somebody_before(curb, place)
        {
            return;
        }
        let lane = body.lane().clone();
        if self.is_there_a_gap(&lane, streets) {
            self.sets_out_from_here(&lane, streets);
            self.keep_the_line(body);
        }
    }
    fn is_there_a_gap(&self, lane: &LaneNow, streets: &mut Streets<'_>) -> bool {
        let over = self.walks_over(lane, self.has_waited.unwrap_or(0.0));
        streets
            .traffic
            .has_a_gap(&over, streets.lights, &streets.moves.road)
    }
    /// The way over the road before him, from where he is.
    fn walks_over(&self, lane: &LaneNow, has_waited: f64) -> WalkOver {
        let ground = self.grounds.along(lane.runs_up);
        WalkOver {
            who: self.who,
            junction: ground.junction(self.road, lane.corridor),
            road: i32::try_from(self.road).expect("a city has few streets"),
            road_runs_up: !lane.runs_up,
            line: lane.across(),
            place: lane.place,
            going: crowd_numbers::world(lane.runs_up, lane.direction, 0.0),
            pace: lane.speed,
            goes: lane.speed,
            has_waited,
        }
    }
    fn sets_out_from_here(&mut self, lane: &LaneNow, streets: &mut Streets<'_>) {
        self.give_back(streets);
        self.stands = false;
        self.has_settled = false;
        self.leave_the_road(streets);
        self.has_set_out = true;
        self.has_waited = Some(0.0);
        streets.traffic.sets_out(&self.walks_over(lane, 0.0));
    }
    fn leave_the_road(&mut self, streets: &mut Streets<'_>) {
        if self.has_waited.take().is_some() {
            streets.traffic.leaves(self.who);
        }
        self.stands_before_a_car = false;
    }

    /// Off the road between those who stand at the far curb: past his own file where somebody is in it.
    fn go_through(
        &mut self,
        body: &mut dyn LaneBody,
        streets: &Streets<'_>,
        curb: Curb,
        file: u32,
        sidewalk: usize,
        may_steer: bool,
    ) {
        if !streets.curbs.has_somebody_in(curb, file) {
            self.stop_steering(body);
            self.asks_in = KEEPS_ON_FOR;
            return;
        }
        if !may_steer {
            return;
        }
        self.asks_in = KEEPS_ON_FOR;
        let ground = self.ground();
        let line = if streets.curbs.has_somebody_in(curb, 1 - file) {
            ground.middle_line(self.street, sidewalk)
        } else {
            ground.line(self.street, sidewalk, 1 - file)
        };
        self.steer_to(body, line, sidewalk);
    }

    fn keep_the_line(&mut self, body: &mut dyn LaneBody) {
        let lane = body.lane();
        let ground = self.grounds.along(lane.runs_up);
        let Some(sidewalk) = ground.sidewalk_of(lane.lane) else {
            return;
        };
        if !self.keeps_line {
            self.keeps_line = true;
            let band = ground.band(lane.corridor, sidewalk);
            self.line = clampf(
                lane.across(),
                band.x() + INSIDE_THE_EDGE,
                band.y() - INSIDE_THE_EDGE,
            );
        }
        self.steer_to(body, self.line, sidewalk);
    }
    fn let_go_of_the_line(&mut self, body: &mut dyn LaneBody) {
        if self.keeps_line {
            self.keeps_line = false;
            body.look_ahead_afresh();
        }
    }
    fn steer_to(&mut self, body: &mut dyn LaneBody, line: f64, sidewalk: usize) {
        let lane = body.lane();
        let band = self
            .grounds
            .along(lane.runs_up)
            .band(lane.corridor, sidewalk);
        keep_to_within(body, snappedf(line, 0.25), band);
        self.steers = true;
    }
    fn stop_steering(&mut self, body: &mut dyn LaneBody) {
        self.let_go_of_the_line(body);
        if self.steers {
            self.steers = false;
            body.keep_off_its_line(0.0);
        }
    }
    fn give_back(&mut self, streets: &mut Streets<'_>) {
        if self.place.take().is_some() {
            streets.curbs.give_back(self.who);
        }
    }
    fn face_the_road(&mut self, lane: &LaneNow) {
        let has_settled = self.stands && self.goes == 0.0 && !is_steering(lane);
        self.turns = has_settled && !self.has_settled;
        self.has_settled = has_settled;
    }
}

/// He walks across his lane to `line`, kept within `band`.
pub fn keep_to_within(body: &mut dyn LaneBody, line: f64, band: Vec2) {
    let center = body.lane().center;
    body.keep_off_its_line(clampf(line, band.x(), band.y()) - center);
}

/// What his steering does across his lane: the px to his line and any sidestep off it, 0 once he is there.
pub fn steers_by(lane: &LaneNow) -> f64 {
    let off = lane.center + lane.off_its_line - lane.across();
    if is_zero_approx(off) { 0.0 } else { off }
}
pub fn is_steering(lane: &LaneNow) -> bool {
    steers_by(lane) != 0.0
}

fn way_to(at: f64, ahead: f64, a_step: f64) -> f64 {
    if (ahead - at).abs() <= THERE {
        return 0.0;
    }
    clampf((ahead - at) / a_step, -1.0, 1.0)
}

/// The road he is on or comes to next, by its number among those that cross his street.
fn next_road_of(lane: &LaneNow, junction: base::Cell) -> i64 {
    i64::from(if lane.runs_up { junction.y } else { junction.x })
}
fn next_road(lane: &LaneNow, streets: &Streets<'_>) -> i64 {
    let crossing = streets.city.map.lattice().cross_streets(lane.runs_up);
    crowd_numbers::box_index(crossing, lane.along(), lane.direction)
}
