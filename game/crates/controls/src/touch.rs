//! Fingers, the mouse and the keys made into the way she walks. Replaces `src/ui/touch_controls.gd`, whose words on why each
//! number is what it is stand in the records.
//!
//! A press locks a way of length 1 until the next one, and a drag goes on turning it. **With the joystick** the title says
//! which half of the screen steers, and the other half runs, for the whole sitting: a press beyond the steering half's edge holds the
//! run and never steers, and a finger keeps the part its press gave it wherever it wanders. **With the tap** the way is measured from
//! herself. A second press soon after the first and near it runs. Any stop of the game lets go of all that is held.

use crate::glass::to_presented;
use crate::held::{Action, Held, WAYS};
use crate::{Glass, Side};
use base::screen::{DESIGN_SIZE, DOUBLE_TAP_SECONDS, FOCUS_LEFT, FOCUS_RIGHT, to_design_space};
use base::{
    Color, GroundRule, OrderedMap, Rect, Vec2, angles::TAU, floats, her_numbers::FIGURE_HEIGHT,
    palette,
};
use paint::{DrawList, Drawn, Layer, PictureId, Pictures, Shape};
use ports::{ControlsNow, HerKeys, HerNow, Key, Pointer, ScreenInput};
use rows::controls_mode::Mode;

/// How far the pause button is painted from its middle, in px of the layout.
const PAUSE_RADIUS: f64 = 26.0;
/// How far from it a press is caught, and how near it has to be let go to count: more than what is painted, for a thumb.
const PAUSE_CATCH: f64 = 46.0;
/// The upper right corner, 36 px clear of both edges, where a phone's glass is round and its own gestures begin. The marks
/// at the edge of the screen and the arrow home keep clear of it.
const PAUSE_MIDDLE: Vec2 = Vec2::new(1218.0, 62.0);
const PAUSE_PICTURE: &str = "ui/pause";
const RUN_PICTURE: &str = "ui/run";
/// How near the second press has to land to the first to be the same one doubled: a thumb never lands twice on one px.
const DOUBLE_TAP_DISTANCE: f64 = 60.0;
/// The ring's radius, and half the width of the band at the steering half's edge that stops her.
const RING_RADIUS: f64 = 48.0;
/// How near a press has to be to the middle of the joystick to stop her. It is not drawn, and it is no button: it has no
/// margin round it.
const DEAD_ZONE_RADIUS: f64 = 16.0;
/// How far the steering half reaches toward the run's middle.
const STEERING_REACH: f64 = 2.0 / 3.0;
/// How near a press has to be to her to stop her with the tap, in px of the ground: as much on the screen as the dead zone.
const TAP_STOP_RADIUS: f64 = DEAD_ZONE_RADIUS / 2.0;
/// How far over her feet the middle of that is, so that a press below her feet steers.
const TAP_STOP_LIFT: f64 = FIGURE_HEIGHT / 2.0;
const RING_WIDTH: f64 = 2.0;
/// The run's disc ends where the ring's line does.
const RUN_RADIUS: f64 = RING_RADIUS + RING_WIDTH * 0.5;
/// Of the 64 px from the middle of a button's picture to its edge so many are painted.
const PAINTED: f64 = 62.5;
const PICTURE_HALF: f64 = 64.0;
const KNOB_RADIUS: f64 = PAUSE_RADIUS / 3.0;
/// How far from the ring's middle the knob is while she walks; it has nothing to do with the dead zone.
const KNOB_OFFSET: f64 = 36.0;
const KNOB_RUNNING: f64 = 1.3;
/// Into how many points a disc and the ring are cut, the engine's `draw_circle()` and what the old code asks `draw_arc()` for.
const DISC_POINTS: u8 = 64;
const RING_POINTS: u8 = 48;

/// What the controls are lent when something comes in.
#[derive(Clone, Copy, Debug)]
pub struct Now {
    pub is_stopped: bool,
    /// The device's clock in milliseconds, since a double press belongs to the person and not to the world.
    pub milliseconds: f64,
    /// Which picture this is, counted from the page's start.
    pub picture: u64,
    /// Her feet; `None` while she is not there yet.
    pub her: Option<Vec2>,
    pub glass: Glass,
}

/// What a press asks for beside her way.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Asked {
    /// The pause button was let go over itself: the same as the key Escape.
    Pause,
}

/// The state of the keys, the fingers and the buttons.
#[derive(Clone, Debug)]
pub struct Controls {
    held: Held,
    /// Fingers steer, and the mouse is not heard, since a browser makes a click of every tap as well.
    has_touch: bool,
    is_turned: bool,
    mode: Mode,
    /// The middle of the joystick, [`FOCUS_LEFT`] or [`FOCUS_RIGHT`]; the run is at the other one.
    steering: Vec2,
    now: ControlsNow,
    /// The buttons are there: from the moment the game runs until it stops.
    is_shown: bool,
    was_stopped: bool,
    pause_finger: Option<Pointer>,
    /// Every finger on the run, so that one thumb can take over from the other.
    run_fingers: Vec<Pointer>,
    /// The way that is locked, zero for none.
    way: Vec2,
    /// The last press ran by itself, being a double one. The run is held while this or a finger on the run says so.
    runs: bool,
    last_press: Option<(f64, Vec2)>,
    /// The finger that goes on steering, and whether its press ran.
    drag: Option<Pointer>,
    drag_runs: bool,
    /// While her door holds the start of a day: the fingers that went down since, where they are and in which picture they came.
    at_her_door: Option<OrderedMap<Pointer, (Vec2, u64)>>,
    before_the_pause: (Vec2, bool),
    pictures: [Option<PictureId>; 2],
}

impl Controls {
    /// With the tap until [`Controls::set_mode`] says otherwise, and hidden until the game runs.
    pub fn new(has_touch: bool, pictures: &dyn Pictures) -> Self {
        Self {
            held: Held::default(),
            has_touch,
            is_turned: false,
            mode: Mode::Tap,
            steering: FOCUS_LEFT,
            now: controls_now(Mode::Tap, FOCUS_LEFT),
            is_shown: false,
            was_stopped: false,
            pause_finger: None,
            run_fingers: Vec::new(),
            way: Vec2::ZERO,
            runs: false,
            last_press: None,
            drag: None,
            drag_runs: false,
            at_her_door: None,
            before_the_pause: (Vec2::ZERO, false),
            pictures: [PAUSE_PICTURE, RUN_PICTURE].map(|name| pictures.find(name)),
        }
    }

    /// What the title or the page's address chose. A change lets go of all that is held.
    pub fn set_mode(&mut self, mode: Mode, side: Side) {
        let steering = match side {
            Side::Left => FOCUS_LEFT,
            Side::Right => FOCUS_RIGHT,
        };
        if mode != self.mode || steering != self.steering {
            self.release_all();
            self.before_the_pause = (Vec2::ZERO, false);
        }
        self.mode = mode;
        self.steering = steering;
        self.now = controls_now(mode, steering);
    }

    /// Whether the layout is turned a quarter: said at the start and whenever the window turns.
    pub fn turn(&mut self, is_turned: bool) {
        self.is_turned = is_turned;
    }

    /// The way of steering as the screens read it.
    pub fn now(&self) -> &ControlsNow {
        &self.now
    }

    /// What her next step is handed: the way that is held, which is one on the ground, as it is seen.
    pub fn her_keys(&self, ground: &GroundRule) -> HerKeys {
        HerKeys {
            way: ground.travel().heading_seen(self.held.way()),
            runs: self.held.is_pressed(Action::Run),
        }
    }

    /// One thing that came in. `is_heard` is what [`crate::ReturnWindow::hears`] says: where nothing is heard the keys that
    /// are held are followed all the same.
    pub fn take(
        &mut self,
        input: ScreenInput,
        is_heard: bool,
        now: &Now,
        ground: &GroundRule,
    ) -> Option<Asked> {
        match input {
            ScreenInput::Key { key, is_down, .. } => self.held.key(key, is_down),
            ScreenInput::KeysLost => self.held.release_all(),
            ScreenInput::Down(..)
            | ScreenInput::Moved(..)
            | ScreenInput::Hovered(..)
            | ScreenInput::Up(..)
            | ScreenInput::Hidden
            | ScreenInput::CameBack => {}
        }
        if !is_heard {
            return None;
        }
        match input {
            ScreenInput::Down(Pointer::Mouse, _)
            | ScreenInput::Moved(Pointer::Mouse, _)
            | ScreenInput::Up(Pointer::Mouse, _)
                if self.has_touch =>
            {
                None
            }
            ScreenInput::Down(who, at) => {
                self.go_down(who, at, now, ground);
                None
            }
            ScreenInput::Moved(who, at) => {
                self.go_on(who, at, now, ground);
                None
            }
            ScreenInput::Up(who, at) => self.go_up(who, at, now, ground),
            ScreenInput::Key {
                key,
                is_down: true,
                is_repeat: false,
                has_modifier: false,
            } => {
                self.yield_to(key, now);
                None
            }
            ScreenInput::Hovered(..)
            | ScreenInput::Key { .. }
            | ScreenInput::KeysLost
            | ScreenInput::Hidden
            | ScreenInput::CameBack => None,
        }
    }

    fn go_down(&mut self, who: Pointer, at: Vec2, now: &Now, ground: &GroundRule) {
        if now.is_stopped {
            // The press that closes a screen steers nothing, and neither does what the same finger does next.
            if let Some(waiting) = &mut self.at_her_door {
                waiting.insert(who, (at, now.picture));
            }
            return;
        }
        let on_the_layout = to_design_space(at, self.is_turned);
        if self.is_shown && self.pause_finger.is_none() && is_on_the_pause(on_the_layout) {
            // It acts when it is let go, so that a thumb that landed wrong can slide off.
            self.pause_finger = Some(who);
            return;
        }
        if self.mode == Mode::Joystick && is_on_the_runs_side(on_the_layout, self.steering) {
            if !self.run_fingers.contains(&who) {
                self.run_fingers.push(who);
                self.held.press(Action::Run, 1.0);
            }
            return;
        }
        self.press(at, now, ground);
        // Followed also where it stopped her: a drag out of the middle steers.
        self.drag = Some(who);
    }

    fn go_up(&mut self, who: Pointer, at: Vec2, now: &Now, ground: &GroundRule) -> Option<Asked> {
        if let Some(waiting) = &mut self.at_her_door {
            waiting.erase(&who);
        }
        if self.drag == Some(who) {
            if self.mode == Mode::Joystick {
                // A swipe can end before it was told where it went. With the tap this would stop her as she walks up
                // to a finger that is held still.
                self.go_on(who, at, now, ground);
            }
            self.drag = None;
        }
        if self.run_fingers.contains(&who) {
            self.run_fingers.retain(|finger| *finger != who);
            if self.run_fingers.is_empty() {
                self.let_go_of_the_run(true);
            }
        }
        if self.pause_finger != Some(who) {
            return None;
        }
        self.pause_finger = None;
        is_on_the_pause(to_design_space(at, self.is_turned)).then_some(Asked::Pause)
    }

    /// A press that steers.
    fn press(&mut self, at: Vec2, now: &Now, ground: &GroundRule) {
        let Some(her) = now.her else {
            return;
        };
        let seconds = now.milliseconds.trunc() / 1000.0;
        let is_double = self
            .last_press
            .is_some_and(|(before, there)| is_double_tap(seconds - before, at.distance_to(there)));
        self.last_press = Some((seconds, at));
        self.drag_runs = is_double;
        self.steer(at, her, now, ground);
    }

    /// The finger that steers is elsewhere: in and out of the middle and the band stops her and lets her go on.
    fn go_on(&mut self, who: Pointer, at: Vec2, now: &Now, ground: &GroundRule) {
        if let Some(waits) = self
            .at_her_door
            .as_mut()
            .and_then(|waiting| waiting.get_mut(&who))
        {
            waits.0 = at;
        }
        if self.drag != Some(who) || now.is_stopped {
            return;
        }
        if let Some(her) = now.her {
            self.steer(at, her, now, ground);
        }
    }

    fn steer(&mut self, at: Vec2, her: Vec2, now: &Now, ground: &GroundRule) {
        let target = now.glass.on_the_ground(at);
        let (is_a_stop, from) = match self.mode {
            Mode::Tap => {
                let middle = her - Vec2::new(0.0, TAP_STOP_LIFT);
                (target.distance_to(middle) <= TAP_STOP_RADIUS, her)
            }
            Mode::Joystick => {
                let on_the_layout = to_design_space(at, self.is_turned);
                let is_a_stop = is_in_the_dead_zone(on_the_layout, self.steering)
                    || is_in_the_stop_band(on_the_layout, self.steering);
                // Worked out anew each time: the ground under the ring goes on as the camera follows her.
                let ring = to_presented(self.steering, self.is_turned);
                (is_a_stop, now.glass.on_the_ground(ring))
            }
        };
        let way = heading_to(target, from);
        if is_a_stop || way == Vec2::ZERO {
            self.stop();
            return;
        }
        self.way = way;
        self.press_the_way(ground);
        self.runs = self.drag_runs;
        self.hold_the_run_or_not(self.runs || !self.run_fingers.is_empty());
    }

    /// The four actions are held as she has to press them to walk on the screen where the finger points.
    fn press_the_way(&mut self, ground: &GroundRule) {
        let press = ground.travel().heading_of_seen(self.way);
        self.held.press_axis(Action::Left, Action::Right, press.x());
        self.held.press_axis(Action::Up, Action::Down, press.y());
    }

    fn hold_the_run_or_not(&mut self, holds: bool) {
        if holds {
            self.held.press(Action::Run, 1.0);
        } else {
            self.held.release(Action::Run);
        }
    }

    fn stop(&mut self) {
        self.way = Vec2::ZERO;
        self.runs = false;
        self.held.release_all();
        if !self.run_fingers.is_empty() {
            self.held.press(Action::Run, 1.0);
        }
    }

    fn let_go_of_the_run(&mut self, was_held: bool) {
        self.run_fingers.clear();
        if was_held && !self.runs {
            self.held.release(Action::Run);
        }
    }

    /// **A key that moves her takes the place of what a finger locked**: both would add up, and she would drift. What the
    /// key itself holds stays.
    fn yield_to(&mut self, key: Key, now: &Now) {
        let Some(pressed) = WAYS.into_iter().find(|way| way.is_held_by(key)) else {
            return;
        };
        if now.is_stopped {
            return;
        }
        let ours = [
            axis(self.way.x(), Action::Left, Action::Right),
            axis(self.way.y(), Action::Up, Action::Down),
        ];
        for action in ours.into_iter().flatten().filter(|its| *its != pressed) {
            self.held.release(action);
        }
        if self.runs {
            if self.run_fingers.is_empty() {
                self.held.release(Action::Run);
            }
            self.runs = false;
        }
        self.drag = None;
        self.way = Vec2::ZERO;
    }

    fn release_all(&mut self) {
        self.pause_finger = None;
        self.run_fingers.clear();
        self.drag = None;
        self.way = Vec2::ZERO;
        self.runs = false;
        self.held.release_all();
    }

    /// The buttons are there while the game runs, and a stop lets go of everything. Called for every picture, and at once by
    /// whoever starts the game again, so that a press in the same picture meets them.
    pub fn match_the_pause(&mut self, is_stopped: bool) {
        self.is_shown = !is_stopped;
        if is_stopped && !self.was_stopped {
            self.release_all();
        }
        self.was_stopped = is_stopped;
    }

    /// Before the pause lets go of all: what she walks on with after it.
    pub fn remember_before_the_pause(&mut self) {
        self.before_the_pause = (self.way, self.runs);
    }

    /// The game runs again: she walks on as she did, and not where the press that closed the pause points.
    pub fn go_on_after_the_pause(&mut self, ground: &GroundRule) {
        let (way, runs) = self.before_the_pause;
        if way == Vec2::ZERO {
            return;
        }
        self.way = way;
        self.press_the_way(ground);
        self.runs = runs;
        self.hold_the_run_or_not(runs);
    }

    /// Her door holds the start of a day from now on. A finger that is already down is the press that closed a screen.
    pub fn wait_at_her_door(&mut self) {
        self.at_her_door = Some(OrderedMap::default());
    }

    /// Play begins: each finger that went down at her door and is still down presses now, where it is. One that came in this
    /// very picture is the press that cut the opening short.
    pub fn walk_with_the_held_finger(&mut self, now: &Now, ground: &GroundRule) {
        let waiting = self.at_her_door.take().unwrap_or_default();
        for (who, (at, came)) in waiting.iter() {
            if *came != now.picture {
                self.go_down(*who, *at, now, ground);
            }
        }
    }

    /// A gatehouse has let her out: she stands until the player chooses again, unless the finger is still down.
    pub fn stand_still_after_the_hold(&mut self) {
        if self.drag.is_none() && self.way != Vec2::ZERO {
            self.stop();
        }
    }

    /// The buttons, in px of the layout; the ring's knob stands where she walks, by the keys too. `share` is
    /// [`crate::SoftArrival::share`].
    pub fn draw(&self, her: Option<&HerNow>, ground: &GroundRule, share: f64, into: &mut DrawList) {
        if !self.is_shown {
            return;
        }
        let mut add = |tint: Color, what| {
            let tint = tint.faded_to(f64::from(tint.a) * share);
            into.add(Drawn::new(Layer::Screen, 0.0, what).tinted(tint));
        };
        let mut button = |picture: Option<PictureId>, middle: Vec2, radius: f64, is_held: bool| {
            if is_held {
                add(palette::BUTTON_PRESSED, disc(middle, radius));
            }
            let size = Vec2::ONE * radius * 2.0 * PICTURE_HALF / PAINTED;
            if let Some(picture) = picture {
                let on = Rect::at(middle - size * 0.5, size);
                add(
                    white(if is_held { 1.0 } else { 0.7 }),
                    Shape::picture(picture, on),
                );
            }
        };
        let [pause, run] = self.pictures;
        let is_paused = self.pause_finger.is_some();
        button(pause, PAUSE_MIDDLE, PAUSE_RADIUS, is_paused);
        if self.mode != Mode::Joystick {
            return;
        }
        let runs = !self.run_fingers.is_empty();
        button(run, other_focus(self.steering), RUN_RADIUS, runs);
        let is_running = self.held.is_pressed(Action::Run);
        let is_detained = her.is_some_and(|her| her.hold.detained_for > 0.0);
        let way = if is_detained {
            Vec2::ZERO
        } else {
            self.her_keys(ground).way.normalized()
        };
        let ring = circle(self.steering, RING_RADIUS, RING_POINTS, RING_POINTS - 1);
        add(white(0.35), Shape::Line(ring, RING_WIDTH));
        let larger = if is_running { KNOB_RUNNING } else { 1.0 };
        let knob = disc(self.steering + way * KNOB_OFFSET, KNOB_RADIUS * larger);
        add(white(if is_running { 1.0 } else { 0.8 }), knob);
    }
}

fn white(alpha: f64) -> Color {
    Color::with_alpha(1.0, 1.0, 1.0, alpha)
}

/// `points` places on a circle, `whole` of them once round.
fn circle(middle: Vec2, radius: f64, points: u8, whole: u8) -> Vec<Vec2> {
    let turn = |point: u8| f64::from(point) / f64::from(whole) * TAU;
    let points = (0..points).map(|point| middle + Vec2::from_angle(turn(point)) * radius);
    points.collect()
}

fn disc(middle: Vec2, radius: f64) -> Shape {
    Shape::Outline(circle(middle, radius, DISC_POINTS, DISC_POINTS))
}

/// The two lower corners the ring and the run's disc cover, each from its edge of the screen to the far edge of its disc;
/// what lies under them she cannot see. The same whichever side steers, and nothing with the tap.
fn controls_now(mode: Mode, steering: Vec2) -> ControlsNow {
    let is_a_joystick = mode == Mode::Joystick;
    let covered = || {
        let top = FOCUS_LEFT.y() - RUN_RADIUS;
        let (right, left) = (FOCUS_LEFT.x() + RUN_RADIUS, FOCUS_RIGHT.x() - RUN_RADIUS);
        let down = DESIGN_SIZE.y() - top;
        vec![
            Rect::new(0.0, top, right, down),
            Rect::new(left, top, DESIGN_SIZE.x() - left, down),
        ]
    };
    ControlsNow {
        is_a_joystick,
        is_left_handed: steering == FOCUS_LEFT,
        covered: if is_a_joystick { covered() } else { Vec::new() },
    }
}

fn axis(value: f64, less: Action, more: Action) -> Option<Action> {
    if value > 0.0 {
        Some(more)
    } else {
        (value < 0.0).then_some(less)
    }
}

/// The way of length 1 from one place to another, zero where there is none.
fn heading_to(target: Vec2, from: Vec2) -> Vec2 {
    let way = target - from;
    if way.length() > 0.001 {
        way.normalized()
    } else {
        Vec2::ZERO
    }
}

fn is_on_the_pause(at: Vec2) -> bool {
    at.distance_to(PAUSE_MIDDLE) <= PAUSE_CATCH
}

fn other_focus(steering: Vec2) -> Vec2 {
    if steering == FOCUS_RIGHT {
        FOCUS_LEFT
    } else {
        FOCUS_RIGHT
    }
}

/// Where the steering half ends.
fn steering_edge(steering: Vec2) -> f64 {
    floats::lerpf(steering.x(), other_focus(steering).x(), STEERING_REACH)
}

/// Beyond the steering half's edge; the edge itself still steers.
fn is_on_the_runs_side(at: Vec2, steering: Vec2) -> bool {
    let beyond = at.x() - steering_edge(steering);
    if other_focus(steering).x() > steering.x() {
        beyond > 0.0
    } else {
        beyond < 0.0
    }
}

fn is_in_the_dead_zone(at: Vec2, steering: Vec2) -> bool {
    at.distance_to(steering) <= DEAD_ZONE_RADIUS
}

/// The band at the steering half's edge, both sides of it, which keeps a finger that wanders there from flicking her back and
/// forth. A press on its far half is the run's.
fn is_in_the_stop_band(at: Vec2, steering: Vec2) -> bool {
    (at.x() - steering_edge(steering)).abs() <= RING_RADIUS
}

fn is_double_tap(seconds: f64, distance: f64) -> bool {
    seconds <= DOUBLE_TAP_SECONDS && distance <= DOUBLE_TAP_DISTANCE
}

#[cfg(test)]
mod tests;
