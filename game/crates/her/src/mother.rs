//! She with her stroller: how she goes by the keys, what is done to her, and what others read of her. Replaces
//! `src/player/stroller.gd` but for its drawing, which `figures` does from [`HerSeen`].

use crate::camera::{Camera, Followed};
use base::floats::{angle_difference, clampf, fposmod, maxf, minf, signf, wrapf};
use base::her_ground::TURNS_AT;
use base::her_numbers::PRAM_BODY_RADIUS;
use base::{GroundShape, HerGround, Rect, UnshortenedGround, Vec2, rolling_wheels, tuning};
use facts::WorldMap;
use ports::{
    Alert, AlertSource, BabyCue, HerFigure, HerKeys, HerNow, HerOrder, HerPlaced, HerSeen, Slide,
    SolidNearHer, TakesHerPlace, TakesOrders,
};

/// How quickly a push runs out, in px a second each second: a bump moves her under 3 px.
const SHOVE_RUNS_OUT: f64 = 900.0;
/// The most her drawn step is told of her pace, of a walk.
const FASTEST_GAIT: f64 = 1.6;

/// What to ask of the keys for her to walk `heading` on the screen: the same way on the ground, as long. For a finger,
/// which she goes exactly where it points, and for whoever walks her toward a point.
pub fn press_for(world: &dyn WorldMap, heading: Vec2) -> Vec2 {
    world.ground_rule().travel().heading_of_seen(heading)
}

/// How she is made for a run.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HerMakeup {
    pub figure: HerFigure,
    /// How much quicker she steps than her legs ask, at a walk, sideways and up the screen.
    pub step_rate: Vec2,
    /// By how much the camera's lead may grow, across and down.
    pub lead_grows: Vec2,
}

/// The mark over her head: a level that is held, and not a switch somebody owns, since the traffic and the events both
/// watch the ground she stands on and neither may take down what the other has just put up.
#[derive(Clone, Copy, Debug, Default)]
struct Mark {
    level: Alert,
    left: f64,
    by: Option<AlertSource>,
    is_muted: bool,
}

impl Mark {
    fn raise(&mut self, level: Alert, seconds: f64, by: AlertSource) {
        let is_up = self.left > 0.0;
        if level == Alert::None || (is_up && level < self.level) {
            return;
        }
        let goes_on = is_up && level == self.level;
        self.left = maxf(if goes_on { self.left } else { 0.0 }, seconds);
        (self.level, self.by) = (level, Some(by));
    }
    fn stand_down(&mut self, by: AlertSource) {
        if self.left > 0.0 && self.by == Some(by) {
            (self.level, self.left) = (Alert::None, 0.0);
        }
    }
    fn pass(&mut self, delta: f64) {
        self.left = maxf(0.0, self.left - delta);
        if self.left <= 0.0 {
            self.level = Alert::None;
        }
    }
    fn shown(&self) -> Alert {
        if self.is_muted || self.left <= 0.0 {
            Alert::None
        } else {
            self.level
        }
    }
}

/// She and her stroller. The root owns one for a day.
#[derive(Clone, Debug)]
pub struct Her {
    makeup: HerMakeup,
    now: HerNow,
    /// How fast she goes over the ground, in px a second: her velocity with what the camera shortens given back.
    speed: f64,
    shove: Vec2,
    mark: Mark,
    camera: Camera,
    seen: HerSeen,
    /// The seconds of the last step.
    delta: f64,
}

impl Her {
    /// She as she stands at `place` turned to `facing`, the baby awake, before the first step.
    pub fn new(makeup: HerMakeup, place: Vec2, facing: Vec2) -> Self {
        let mut now = HerNow::standing(place, facing.normalized());
        now.is_carrying = makeup.figure.is_carrying;
        now.has_stepped = false;
        let seen = HerSeen {
            place_before: place,
            place,
            way: makeup.figure.way_after(None, now.facing),
            facing: now.facing,
            gait: 0.0,
            is_running: false,
            stride: 0.0,
            covered_last_step: 0.0,
            goes_in_a_cycle: Vec2::ZERO,
            rolled: 0.0,
            is_the_father: makeup.figure.is_the_father,
            is_carrying: makeup.figure.is_carrying,
            is_shown: true,
            cue: BabyCue::None,
            alert: Alert::None,
            alert_phase: 0.0,
            in_the_dark: 0.0,
            doorway: None,
        };
        let mut her = Self {
            makeup,
            now,
            speed: 0.0,
            shove: Vec2::ZERO,
            mark: Mark::default(),
            camera: Camera::new(place, makeup.lead_grows),
            seen,
            delta: a_step(),
        };
        her.refresh();
        her
    }

    /// One step of `delta` seconds by `keys`, along what is `solid` near her.
    pub fn step(
        &mut self,
        delta: f64,
        keys: &HerKeys,
        world: &dyn WorldMap,
        slide: &dyn Slide,
        solid: &SolidNearHer,
    ) -> HerNow {
        let travel = world.ground_rule().travel();
        let before = self.begin_the_step(delta);
        let (steering, top_speed) = self.steered(delta, keys, world);
        self.now.velocity = eased(travel, self.now.velocity, steering, top_speed, delta);
        if steering != Vec2::ZERO {
            self.now.facing = turned(self.now.facing, steering.normalized(), delta);
        }
        self.keep_her_way();

        let by = self.now.velocity * delta;
        let stroller = self.stroller_off();
        let is_led = self.now.hold.led.is_some();
        // Nothing solid stops one who is led: the escape's end walks her past the map's edge.
        let nothing = SolidNearHer::new();
        let solid = if is_led { &nothing } else { solid };
        let to = slide
            .slide(before, stroller, by, solid, world.goes_along_a_wall_from())
            .to;
        self.came_to(to, before, delta);
        // The push is moved apart from her velocity, so that what the baby asks of her is not answered for the crowd.
        if self.shove != Vec2::ZERO {
            let pushed = slide.push(self.now.place, stroller, self.shove * delta, solid);
            self.now.place = pushed.to;
            self.run_out_the_shove(delta);
        }
        self.end_her_own_step(delta, before, travel);
        self.camera.follow(&self.followed(), delta);
        self.refresh();
        self.now.clone()
    }

    /// How every step of hers begins: where she stood is kept for the picture between the two places.
    fn begin_the_step(&mut self, delta: f64) -> Vec2 {
        self.delta = delta;
        self.seen.place_before = self.now.place;
        self.now.place
    }

    fn keep_her_way(&mut self) {
        self.seen.way = self
            .makeup
            .figure
            .way_after(Some(self.seen.way), self.now.facing);
    }

    fn came_to(&mut self, to: Vec2, before: Vec2, delta: f64) {
        self.now.place = to;
        self.now.went = (to - before) / delta;
        // A step is a move her own steering made: not a turn against a wall, and not where somebody leads her.
        if self.now.steering != Vec2::ZERO
            && self.now.hold.led.is_none()
            && !to.is_equal_approx(before)
        {
            self.now.has_stepped = true;
        }
        self.come_through_the_doorway();
    }

    fn run_out_the_shove(&mut self, delta: f64) {
        self.shove = self.shove.move_toward(Vec2::ZERO, SHOVE_RUNS_OUT * delta);
    }

    /// What follows once her place of the step is there: her stride, and the clocks of the mark over her.
    fn end_her_own_step(&mut self, delta: f64, before: Vec2, travel: &UnshortenedGround) {
        self.speed = travel.length(self.now.velocity);
        self.stride(delta, self.now.place - before, travel);
        self.seen.alert_phase = wrapf(self.seen.alert_phase + delta, 0.0, 1.0);
        self.mark.pass(delta);
    }

    /// The way she is steered in this step, on the screen, and the pace she is to have.
    fn steered(&mut self, delta: f64, keys: &HerKeys, world: &dyn WorldMap) -> (Vec2, f64) {
        let mut way = world.ground_rule().travel().heading_seen(keys.way);
        self.now.keys = way;
        let hold = &mut self.now.hold;
        if hold.detained_for > 0.0 {
            hold.detained_for = maxf(0.0, hold.detained_for - delta);
            way = Vec2::ZERO;
        }
        way = along_a_flight(world.slope_dir_at(self.now.place), way);
        let (steering, top_speed) = match hold.led {
            Some(led) => led,
            None if keys.runs => (way, tuning::RUN_SPEED),
            None => (way, tuning::WALK_SPEED),
        };
        self.now.steering = steering;
        (steering, top_speed)
    }

    /// Her steps go by the ground her legs cover, so that they keep time at any pace, and she is drawn by the ground her
    /// body went: held by a wall or by somebody, in place.
    fn stride(&mut self, delta: f64, went: Vec2, travel: &UnshortenedGround) {
        let moved = self.now.velocity * delta;
        // Asked of her pace as a share of a walk, as everything drawn of her is.
        let runs = run_excess(self.speed / tuning::WALK_SPEED * tuning::WALK_SPEED) > 0.0;
        let paced = if runs {
            moved
        } else {
            moved * self.makeup.step_rate
        };
        let stepped = travel.length(paced) / self.makeup.figure.cycle(runs);
        if stepped > 0.0 {
            let gone = travel.length(went);
            self.seen.goes_in_a_cycle = if gone > 0.0 {
                went * minf(1.0, travel.length(moved) / gone) / stepped
            } else {
                Vec2::ZERO
            };
        }
        self.seen.stride += stepped;
        self.seen.covered_last_step = stepped;
        if !self.now.is_carrying {
            self.seen.rolled = fposmod(
                self.seen.rolled + travel.length(moved),
                rolling_wheels::CYCLE,
            );
        }
        self.seen.is_running = runs;
    }

    /// Lets her be seen like anybody in the street once both ends of the way she is drawn on are past the wall's foot.
    fn come_through_the_doorway(&mut self) {
        if let Some(doorway) = self.seen.doorway {
            let nearest = minf(self.seen.place_before.y(), self.now.place.y());
            if nearest > doorway.end().y() {
                self.seen.doorway = None;
            }
        }
    }

    /// She stands level with `y`, as she goes and faces, and the camera hears of it in her next step: who walks her down from
    /// her door sets her on the very place at its end.
    pub fn stand_level_with(&mut self, y: f64) {
        self.put_at(Vec2::new(self.now.place.x(), y));
        self.refresh();
    }

    /// The camera eases after her and its place is noted ([`ports::StepPart::CameraPlace`]).
    pub fn note_the_camera(&mut self) {
        self.camera.ease(self.delta);
        self.camera.note();
    }

    /// After every order of the step is carried out the camera eases once more, toward where she is now
    /// ([`ports::StepPart::CameraDrawnTo`]).
    pub fn end_the_step(&mut self) {
        self.camera.end_the_step(self.delta);
    }

    /// What the baby's step made of the baby.
    pub fn hear_of_the_baby(&mut self, is_awake: bool, cue: BabyCue) -> HerNow {
        self.now.baby_is_awake = is_awake;
        self.seen.cue = cue;
        self.now.clone()
    }

    pub fn now(&self) -> &HerNow {
        &self.now
    }

    /// What her look is drawn from.
    pub fn seen(&self) -> &HerSeen {
        &self.seen
    }

    pub fn camera(&self) -> &Camera {
        &self.camera
    }

    /// For the root alone: the window's size and an interior's walls.
    pub fn camera_mut(&mut self) -> &mut Camera {
        &mut self.camera
    }

    /// The camera's lead stands as in the middle of a walk, for a scene whose first picture is one.
    pub fn rest_the_look_ahead(&mut self) {
        self.now.has_stepped = true;
        let followed = self.followed();
        self.camera.rest_the_lead(&followed);
    }

    /// Where the stroller's circle is beside hers: on the edge of her own, so that she can stand close to a wall and the
    /// stroller still does not cut a corner. `None` with the baby on her arm.
    pub fn stroller_off(&self) -> Option<Vec2> {
        (!self.now.is_carrying).then_some(self.now.facing * tuning::PLAYER_BODY_RADIUS)
    }

    fn followed(&self) -> Followed {
        let is_led = self.now.hold.led.is_some();
        Followed {
            place: self.now.place,
            facing: self.now.facing,
            went: if is_led { Vec2::ZERO } else { self.now.went },
            has_stepped: self.now.has_stepped,
        }
    }

    /// Works out again what follows from her place, her way and her pace.
    fn refresh(&mut self) {
        let place = self.now.place;
        (self.now.ground, self.now.stroller) = match self.stroller_off() {
            Some(off) => (
                HerGround::with_stroller(place, place + off, PRAM_BODY_RADIUS),
                Some(GroundShape::point(PRAM_BODY_RADIUS)),
            ),
            None => (HerGround::new(place), None),
        };
        self.now.run_excess = run_excess(self.speed);
        self.now.alert = self.mark.shown();
        self.seen.place = place;
        self.seen.facing = self.now.facing;
        self.seen.gait = clampf(self.speed / tuning::WALK_SPEED, 0.0, FASTEST_GAIT);
        self.seen.alert = self.now.alert;
        self.seen.is_shown = !self.now.hold.is_hidden;
    }

    fn stop(&mut self) {
        (self.now.velocity, self.speed) = (Vec2::ZERO, 0.0);
    }

    /// Puts her somewhere at once. No picture glides there.
    fn put_at(&mut self, place: Vec2) {
        self.now.place = place;
        self.seen.place_before = place;
    }

    fn take(&mut self, order: &HerOrder) {
        match *order {
            HerOrder::Shove(push) => {
                if push.length() > self.shove.length() {
                    self.shove = push;
                }
            }
            HerOrder::Detain(seconds) => {
                let hold = &mut self.now.hold;
                hold.detained_for = maxf(hold.detained_for, seconds);
            }
            HerOrder::Lead(way, speed) => {
                self.now.hold.led = Some((way.normalized(), speed));
                if speed <= 0.0 {
                    self.stop();
                }
            }
            HerOrder::Release => {
                if self.now.hold.led.take().is_some() {
                    self.stop();
                }
            }
            HerOrder::TeleportTo(place) => {
                self.put_at(place);
                self.now.times_put_down += 1;
                if !self.now.hold.is_hidden {
                    self.camera.went_to(place, self.delta);
                }
                self.stop();
                self.shove = Vec2::ZERO;
            }
            HerOrder::ResetAt(place, facing) => self.reset_at(place, facing),
            HerOrder::ComeFromBehind { doorway, inside } => {
                self.put_at(inside);
                self.now.hold.is_hidden = false;
                self.camera.went_to(inside, self.delta);
                self.seen.doorway = Some(doorway).filter(|opening: &Rect| opening.has_area());
                self.come_through_the_doorway();
            }
            HerOrder::HideForInspection => self.now.hold.is_hidden = true,
            HerOrder::ShowAfterInspection => {
                self.now.hold.is_hidden = false;
                self.seen.place_before = self.now.place;
                self.camera.went_to(self.now.place, self.delta);
                self.stop();
            }
            HerOrder::FocusCameraOn(point) => self.camera.focus_on(point),
            HerOrder::ReleaseCameraFocus => self.camera.release(),
            HerOrder::ShakeTheView(share) => self.camera.shake(share),
            HerOrder::Warn(level, seconds, by) => self.mark.raise(level, seconds, by),
            HerOrder::StandDown(by) => self.mark.stand_down(by),
            HerOrder::MuteAlert(is_muted) => self.mark.is_muted = is_muted,
            HerOrder::GoIntoTheDark(share) => self.seen.in_the_dark = clampf(share, 0.0, 1.0),
        }
    }

    /// As a day begins: stopped, turned to `facing`, nothing held over from the day before but who leads her.
    fn reset_at(&mut self, place: Vec2, facing: Vec2) {
        self.put_at(place);
        self.now.times_put_down += 1;
        self.stop();
        self.shove = Vec2::ZERO;
        self.now.facing = facing.normalized();
        self.now.has_stepped = false;
        self.now.hold.detained_for = 0.0;
        self.now.hold.is_hidden = false;
        self.mark = Mark {
            is_muted: self.mark.is_muted,
            ..Mark::default()
        };
        self.seen.in_the_dark = 0.0;
        self.come_through_the_doorway();
        self.camera.put_down(place);
        self.seen.way = self.makeup.figure.way_after(None, self.now.facing);
        (self.seen.stride, self.seen.covered_last_step) = (0.0, 0.0);
        self.seen.rolled = 0.0;
    }
}

impl TakesOrders for Her {
    fn carry_out(&mut self, orders: &[HerOrder]) -> HerNow {
        for order in orders {
            self.take(order);
        }
        self.refresh();
        self.now.clone()
    }
}

impl TakesHerPlace for Her {
    fn step_to(
        &mut self,
        delta: f64,
        keys: &HerKeys,
        world: &dyn WorldMap,
        at: &HerPlaced,
    ) -> HerNow {
        let travel = world.ground_rule().travel();
        let before = self.begin_the_step(delta);
        self.steered(delta, keys, world);
        (self.now.velocity, self.now.facing) = (at.velocity, at.facing);
        self.keep_her_way();
        self.came_to(at.place, before, delta);
        self.run_out_the_shove(delta);
        self.end_her_own_step(delta, before, travel);
        self.seen.stride = at.stride;
        self.refresh();
        self.now.run_excess = at.run_excess;
        self.now.clone()
    }

    fn note_the_camera_at(&mut self, place: Vec2, margin: f64) {
        self.camera.note_at(place, margin);
    }
}

/// The seconds of a step before the first one has said how long it is.
fn a_step() -> f64 {
    1.0 / 30.0
}

/// Her velocity as seen, one step on from `from`: toward `heading` at `speed` px of ground a second, or toward standing. She
/// goes the way she is steered on the screen, and speeds up and slows over the ground, so up the screen she is seen to go
/// slower and takes as long to get there.
fn eased(travel: &UnshortenedGround, from: Vec2, heading: Vec2, speed: f64, delta: f64) -> Vec2 {
    let going = travel.of_seen(from);
    let speed = if heading == Vec2::ZERO { 0.0 } else { speed };
    let wanted = travel.of_seen(travel.step(heading, speed));
    travel.seen(going.move_toward(wanted, tuning::quickness(going, wanted) * delta))
}

/// She and the stroller turn toward `target` by as much as a step lets them.
fn turned(facing: Vec2, target: Vec2, delta: f64) -> Vec2 {
    let most = TURNS_AT * delta;
    let off = angle_difference(facing.angle(), target.angle());
    facing.rotated(clampf(off, -most, most)).normalized()
}

/// On a flight of stairs a press to the side walks the slope, down toward the side it goes down to and up the other way; a
/// press up or down alone moves nobody, since there is no floor beside the tread.
fn along_a_flight(slope: i64, way: Vec2) -> Vec2 {
    if slope == 0 {
        return way;
    }
    if way.x() == 0.0 {
        return Vec2::ZERO;
    }
    let slope = slope as f64;
    let down = if signf(way.x()) == signf(slope) {
        1.0
    } else {
        -1.0
    };
    Vec2::new(slope, 1.0).normalized() * down * way.length()
}

/// How much faster than a walk `speed` is: 0 at a walk, 1 at a full run. A walk is exactly 0 whichever way she goes,
/// though a slant leaves its speed a few millionths of a px to either side.
fn run_excess(speed: f64) -> f64 {
    if speed <= tuning::WALK_SPEED || base::floats::is_equal_approx(speed, tuning::WALK_SPEED) {
        return 0.0;
    }
    minf(
        (speed - tuning::WALK_SPEED) / (tuning::RUN_SPEED - tuning::WALK_SPEED),
        1.0,
    )
}

#[cfg(test)]
mod tests;
