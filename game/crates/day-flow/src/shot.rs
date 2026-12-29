//! Day 1's opening shot: the view cuts to the tutorial park, rests there, follows the tutorial route back at one speed
//! to her door, and her door opens; a press skips to the door, a second to play. It ends on what her own camera shows.
//! Replaces `src/day/opening_shot.gd`.
//!
//! What the shot has standing in the city (its events, its walkers and cars) is the root's to put there and to take
//! away again, from what is asked of the shot here.

use base::{
    Rect, StreetLattice, Vec2, angles,
    floats::{is_equal_approx, maxf, minf},
    tuning,
};
use facts::TutorialRoute;
use ports::{CameraWay, HeldGround};
use std::rc::Rc;

/// Seconds the view rests on the park once its picture is whole, before it starts back.
const REST_SECONDS: f64 = 2.0;
/// How fast it travels back, in px a second along the way, so a longer route takes longer.
const TRAVEL_SPEED: f64 = 300.0;
/// How wide a corner at a junction is taken, in px, and in how many straight pieces.
const CORNER_RADIUS: f64 = 120.0;
const CORNER_STEPS: u32 = 12;
/// The room kept beyond the ground a car can cover before the hand-over, in px.
const CAR_PATCH_ROOM: f64 = 64.0;
/// The room kept round the picture the shot ends on for a seated car's road not to lead to it.
const PICTURE_ROOM: f64 = 60.0;

/// The shot's line, the distance along it at each of its points, and how long the view stands before it moves.
#[derive(Debug, PartialEq)]
struct Path {
    line: Vec<Vec2>,
    reached: Vec<f64>,
    still_seconds: f64,
}

impl Path {
    fn length(&self) -> f64 {
        self.reached.last().copied().unwrap_or(0.0)
    }

    /// The seconds from the shot's first frame until the view has arrived at her door.
    fn arrives_at(&self) -> f64 {
        self.still_seconds + self.length() / TRAVEL_SPEED
    }

    fn point(&self, distance: f64) -> Vec2 {
        for i in 1..self.line.len() {
            if distance <= self.reached[i] {
                let length = self.reached[i] - self.reached[i - 1];
                if length <= 0.0 {
                    return self.line[i];
                }
                let share = (distance - self.reached[i - 1]) / length;
                return self.line[i - 1].lerp(self.line[i], share);
            }
        }
        self.line.last().copied().unwrap_or(Vec2::ZERO)
    }

    /// Where the view is `seconds` into the shot: still for the rest, then along its line.
    fn at(&self, seconds: f64) -> Vec2 {
        self.point(maxf(seconds - self.still_seconds, 0.0) * TRAVEL_SPEED)
    }
}

/// The patch of the city the shot keeps its cars out of: the picture it ends on, and every place within the farthest
/// the fastest car drives in `seconds_to_go`.
fn car_patch(picture: Rect, seconds_to_go: f64) -> HeldGround {
    HeldGround {
        area: picture,
        drive: tuning::CAR_SPEED.y() * maxf(seconds_to_go, 0.0) + CAR_PATCH_ROOM,
    }
}

#[derive(Clone, Debug, PartialEq)]
pub struct OpeningShot {
    path: Rc<Path>,
    elapsed: f64,
    /// Where it was a step ago, between which and now a picture is drawn.
    was_at: f64,
    /// The view the shot ends on, whose cars are kept out.
    picture: Rect,
    /// The next step leaves it where it is.
    stays: bool,
    /// One did.
    has_stayed: bool,
}

impl OpeningShot {
    /// The shot's way back for `route`, short of its end: the park, then the junctions the route passes from its far
    /// end back to the one it leaves the doorstep's street at. Every leg runs along one axis, down the middle of its
    /// street.
    pub fn line_for(route: &TutorialRoute, lattice: &StreetLattice) -> Vec<Vec2> {
        let grid = lattice.grid();
        let park = grid
            .rect_of(lattice.block_rect(route.park_block()))
            .center();
        let junctions = route.junctions();
        let boxes = junctions.iter().rev();
        let middles = boxes.map(|junction| grid.rect_of(lattice.box_rect(*junction)).center());
        line_from(park, middles)
    }

    /// Begins on `line`'s first point. The way ends on `her_view`, the middle of what her camera shows now, along her
    /// own street to her door and then straight to it. `whole_in` is the seconds until the shot's picture is whole,
    /// and `picture` the ground her camera shows.
    pub fn begin(line: &[Vec2], her_view: Vec2, whole_in: f64, picture: Rect) -> Self {
        let mut way = line.to_vec();
        if let Some(door) = line.last() {
            // A way that is level with her door already has no corner to make.
            if !is_equal_approx(door.x(), her_view.x()) {
                way.push(Vec2::new(her_view.x(), door.y()));
            }
        }
        way.push(her_view);
        let line = rounded(&way);
        let mut reached = vec![0.0];
        for pair in line.windows(2) {
            let so_far = reached.last().copied().unwrap_or(0.0);
            reached.push(so_far + pair[0].distance_to(pair[1]));
        }
        Self {
            path: Rc::new(Path {
                line,
                reached,
                still_seconds: whole_in + REST_SECONDS,
            }),
            elapsed: 0.0,
            was_at: 0.0,
            picture,
            stays: false,
            has_stayed: false,
        }
    }

    /// The middle of the shot's view, which the crowd's box goes with.
    pub fn looks_at(&self) -> Vec2 {
        self.path.at(self.elapsed)
    }

    /// The middle of the picture `between` the last two steps. The straight line from the one place to the other, also
    /// round a corner.
    pub fn drawn_from(&self, between: f64) -> Vec2 {
        self.path.at(self.was_at).lerp(self.looks_at(), between)
    }

    /// Whether the view still rests on the park and a step of `delta` seconds would be the first that moves it: the
    /// moment to wait in, for whoever is not ready for what the way back shows.
    pub fn starts_back_in(&self, delta: f64) -> bool {
        let rests = self.path.still_seconds;
        self.elapsed <= rests && self.elapsed + delta > rests
    }

    /// The next step leaves the view where it is, and what counts by the shot's time with it, while the city goes on: asked
    /// before each step for as long as somebody waits ([`OpeningShot::starts_back_in`]).
    pub fn stay_for_a_step(&mut self) {
        self.stays = true;
        self.has_stayed = true;
    }

    pub(crate) fn stays(&self) -> bool {
        self.stays
    }

    pub(crate) fn has_stayed(&self) -> bool {
        self.has_stayed
    }

    /// Whether the view is on her door, which opened as it came there.
    fn has_arrived(&self) -> bool {
        self.elapsed >= self.path.arrives_at()
    }

    /// Where the view is `lead` seconds from now, for the events that stand on its way.
    pub fn point_in(&self, lead: f64) -> Vec2 {
        self.path.at(self.elapsed + lead)
    }

    /// The ground to keep cars off as it stands, `None` where no picture was told.
    /// `door_takes` is what her door's sequence will take, read on the way back; `door_has_left` the rest of it,
    /// read with the view on her door.
    pub fn held_ground(&self, door_takes: f64, door_has_left: f64) -> Option<HeldGround> {
        let to_go = if self.has_arrived() {
            door_has_left
        } else {
            self.path.arrives_at() - self.elapsed + door_takes
        };
        self.picture
            .has_area()
            .then(|| car_patch(self.picture, to_go))
    }

    /// One step of `delta` seconds on the way back. Answers whether the view arrived in this step, when the door is
    /// to open.
    pub fn step(&mut self, delta: f64) -> bool {
        self.was_at = self.elapsed;
        if std::mem::take(&mut self.stays) || self.has_arrived() {
            return false;
        }
        self.elapsed += delta;
        self.has_arrived()
    }

    /// A press on the way back: the view is on her door at once. Answers whether it cut there, when everything that
    /// picture needs is put there and the door is to open; a press at the door is the door's
    /// ([`crate::door::DoorOpening::step_out_now`]).
    pub fn cut_to_her_door(&mut self) -> bool {
        if self.has_arrived() {
            return false;
        }
        self.elapsed = self.path.arrives_at();
        self.was_at = self.elapsed;
        true
    }

    /// The shot's way as the crowd is told of it, for the cars it seats along it, its moments the seconds since the
    /// shot's first frame. `takes` is the seconds her door's sequence will take
    /// ([`crate::Day::way_of_the_shot`]).
    pub fn way(&self, takes: f64) -> ShotWay {
        ShotWay {
            path: Rc::clone(&self.path),
            now: self.elapsed,
            picture: self.picture,
            takes,
        }
    }
}

/// The line out of the park: its middle, straight across to the street the route comes in by, then the junctions.
fn line_from(park: Vec2, junctions: impl Iterator<Item = Vec2>) -> Vec<Vec2> {
    let mut line = vec![park];
    line.extend(junctions);
    if let Some(&first) = line.get(1) {
        let runs_up = line
            .get(2)
            .is_none_or(|second| is_equal_approx(first.x(), second.x()));
        let corner = if runs_up {
            Vec2::new(first.x(), line[0].y())
        } else {
            Vec2::new(line[0].x(), first.y())
        };
        line.insert(1, corner);
    }
    line
}

/// `line` with each corner at a junction a quarter of a circle, so the view turns and does not jerk. The last corner,
/// from her street to her door, stays square.
fn rounded(line: &[Vec2]) -> Vec<Vec2> {
    let Some(&first) = line.first() else {
        return Vec::new();
    };
    let mut rounded = vec![first];
    for i in 1..line.len().saturating_sub(1) {
        let corner = line[i];
        let back = corner.direction_to(line[i - 1]);
        let on = corner.direction_to(line[i + 1]);
        let shorter = minf(
            corner.distance_to(line[i - 1]),
            corner.distance_to(line[i + 1]),
        );
        let radius = minf(CORNER_RADIUS, 0.5 * shorter);
        if i == line.len() - 2 || back.dot(on).abs() > 0.5 || radius <= 0.0 {
            rounded.push(corner);
            continue;
        }
        let middle = corner + (back + on) * radius;
        for step in 0..=CORNER_STEPS {
            let turned = std::f64::consts::PI * 0.5 * f64::from(step) / f64::from(CORNER_STEPS);
            rounded.push(
                middle - on * radius * angles::cos(turned) - back * radius * angles::sin(turned),
            );
        }
    }
    if line.len() > 1 {
        rounded.push(line[line.len() - 1]);
    }
    rounded
}

/// The way the shot's view takes, as a value of its own.
#[derive(Clone, Debug)]
pub struct ShotWay {
    path: Rc<Path>,
    now: f64,
    picture: Rect,
    takes: f64,
}

impl CameraWay for ShotWay {
    fn now(&self) -> f64 {
        self.now
    }

    fn point_at(&self, moment: f64) -> Vec2 {
        self.path.at(moment)
    }

    /// The view's arrival at her door: no car may be in that picture.
    fn ends_at(&self) -> f64 {
        self.path.arrives_at()
    }

    /// No, where its road leads to the picture the shot ends on in the time left, or the patch would park it before
    /// the view has it.
    fn lets_a_car_drive(&self, from: Vec2, velocity: Vec2, since: f64, until: f64) -> bool {
        let end = self.path.arrives_at() + self.takes;
        // Whatever it waits at on the way: the ground it can cover at the fastest a car goes.
        let ahead = velocity.normalized() * tuning::CAR_SPEED.y() * (end - since);
        let swept = Rect::at(from.min(from + ahead), ahead.abs()).grow(1.0);
        if self.picture.grow(PICTURE_ROOM).intersects(swept) {
            return false;
        }
        let mut moment = since;
        while moment <= until {
            let then = from + velocity * (moment - since);
            if then.distance_to(self.point_at(moment)) > tuning::OUT_OF_SIGHT
                && car_patch(self.picture, end - moment).covers(then)
            {
                return false;
            }
            moment += 0.25;
        }
        true
    }

    fn kept(&self) -> Box<dyn CameraWay> {
        Box::new(self.clone())
    }
}

#[cfg(test)]
mod tests;
