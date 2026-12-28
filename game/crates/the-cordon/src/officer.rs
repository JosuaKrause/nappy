//! One officer: his walk, down points laid before he sets off, and what is seen of him.
//!
//! Replaces the officer and his walking in `src/resistance/park_cordon.gd`, and what of `cordon_officer.gd` goes on from
//! step to step.

use crate::strung::{Arm, Ribbons};
use crate::trail::Trail;
use crate::walks::{Read, officer_walks};
use base::floats::signf;
use base::{Cell, CellRect, DrawnStep, Vec2, eight_direction, words};
use facts::{EventId, MoveId};
use ports::{CordonCarries, CordonHandSeen, StandingMotion};

/// How fast the officers walk in and away: a brisk walk, slower than hers, so they never read as coming after her.
pub(crate) const SPEED: f64 = 80.0;
/// How many steps in a row a walk may be cut short and laid again before he gives up and walks the rest straight.
pub(crate) const STUCK_STEPS: u32 = 30;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Job {
    Tape,
    Escort,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Phase {
    Waiting,
    Approach,
    Taping,
    Escorting,
    Leaving,
    Gone,
}

/// What is seen of him.
#[derive(Clone, Debug)]
pub(crate) struct Figure {
    pub(crate) stood_at: Vec2,
    pub(crate) stands_at: Vec2,
    pub(crate) heading: Vec2,
    pub(crate) sector: i64,
    /// The ground he has covered.
    pub(crate) step: DrawnStep,
    pub(crate) moving: bool,
    pub(crate) motion: StandingMotion,
    pub(crate) out_for: f64,
    /// The arm of one who carries the poles; none for one with free hands.
    pub(crate) arm: Option<Arm>,
}

impl Figure {
    pub fn new(at: Vec2, carries: bool) -> Self {
        Self {
            stood_at: at,
            stands_at: at,
            heading: Vec2::DOWN,
            sector: eight_direction::nearest(Vec2::DOWN),
            step: DrawnStep::default(),
            moving: false,
            motion: StandingMotion::of(base::hash::hash_vec2(at)),
            out_for: 0.0,
            arm: carries.then(Arm::default),
        }
    }

    /// The step's walk: where he stands now and the way he faces.
    pub fn walk(&mut self, to: Vec2, heading: Vec2, delta: f64) {
        let moved = self.stands_at.distance_to(to);
        self.stood_at = self.stands_at;
        self.stands_at = to;
        let was_moving = self.moving;
        self.moving = moved > 0.01;
        if self.moving {
            self.heading = heading;
            self.step.take(moved);
        }
        let sector = match self.arm {
            Some(_) => self.quarter(self.heading),
            None => eight_direction::update(self.sector, self.heading, 0.0),
        };
        if let Some(arm) = &mut self.arm {
            arm.follow(if self.moving { moved } else { 0.0 }, delta);
        }
        if self.moving || was_moving || sector != self.sector {
            self.sector = sector;
        }
        self.out_for += base::floats::maxf(delta, 0.0);
        self.motion.follow(!self.moving, self.out_for);
    }

    /// His hand as it is now, `None` for one with free hands. The line he tapes is at his right going one way round.
    pub fn hand(&self, is_right: bool) -> Option<CordonHandSeen> {
        let arm = self.arm.as_ref()?;
        Some(CordonHandSeen {
            place: self.stands_at,
            carries: CordonCarries {
                is_right,
                arm: u8::try_from(arm.state()).expect("one of seven"),
            },
            way: u8::try_from(self.sector).expect("one of eight"),
            walked: self.moving.then(|| self.step.at_the_tick()),
        })
    }

    /// The side he goes along: the one he is on while he goes nearly that way or half way to the next.
    fn quarter(&self, heading: Vec2) -> i64 {
        if self.sector % 2 == 0
            && heading.dot(eight_direction::way(self.sector)) > 0.6 * heading.length()
        {
            return self.sector;
        }
        let along = if heading.x().abs() > heading.y().abs() {
            Vec2::new(signf(heading.x()), 0.0)
        } else {
            Vec2::new(0.0, signf(heading.y()))
        };
        eight_direction::nearest(along)
    }
}

#[derive(Clone, Debug)]
pub(crate) struct Officer {
    pub(crate) job: Job,
    pub(crate) phase: Phase,
    /// Where his walk has come to. He stands there but for a taper at the last gap (`trail`).
    pub(crate) at: Vec2,
    pub(crate) heading: Vec2,
    pub(crate) path: Vec<Vec2>,
    pub(crate) trail: Trail,
    /// The tiles his walks never enter: the park's for a taper; none for an escort.
    pub(crate) avoid: CellRect,
    /// How long a waiting escort stands before he sets off.
    pub(crate) wait: f64,
    /// A taper's stretches, by their numbers in the line, in the order he tapes them, and which way he walks each.
    pub(crate) stretches: Vec<usize>,
    pub(crate) legs: Vec<Vec<Vec2>>,
    /// The tiles each leg steps on.
    pub(crate) leg_tiles: Vec<Vec<Cell>>,
    pub(crate) forward: bool,
    /// The legs he has walked, and of the stretches they passed how many are taped.
    pub(crate) next: usize,
    pub(crate) taped_upto: usize,
    pub(crate) holding: bool,
    pub(crate) stuck: u32,
    pub(crate) straight: bool,
    pub(crate) tape_speed: f64,
    pub(crate) top_speed: f64,
    /// An escort's person, and where they stood when his way up to them was laid (`Vec2::INF` on his way in).
    pub(crate) person: Option<EventId>,
    pub(crate) aim: Vec2,
    pub(crate) figure: Figure,
    pub(crate) ribbons: Ribbons,
    /// His move on the day's list, while he is out.
    pub(crate) on_the_list: Option<MoveId>,
}

impl Officer {
    pub fn new(job: Job, at: Vec2, forward: bool) -> Self {
        Self {
            job,
            phase: match job {
                Job::Tape => Phase::Approach,
                Job::Escort => Phase::Waiting,
            },
            at,
            heading: Vec2::DOWN,
            path: Vec::new(),
            trail: Trail::new(at),
            avoid: CellRect::default(),
            wait: 0.0,
            stretches: Vec::new(),
            legs: Vec::new(),
            leg_tiles: Vec::new(),
            forward,
            next: 0,
            taped_upto: 0,
            holding: false,
            stuck: 0,
            straight: false,
            tape_speed: 0.0,
            top_speed: f64::INFINITY,
            person: None,
            aim: Vec2::INF,
            figure: Figure::new(at, job == Job::Tape),
            ribbons: Ribbons::default(),
            on_the_list: None,
        }
    }

    /// A new walk in place of the one he was on; having given up on that one says nothing about this one.
    pub fn set_path(&mut self, path: Vec<Vec2>) {
        self.path = path;
        self.straight = false;
        self.stuck = 0;
    }

    /// How far he has still to walk to the end of the walk he is on.
    pub fn left_to_walk(&self) -> f64 {
        crate::walks::length_from(self.at, &self.path)
    }

    /// Walks `step` px down his path. What is left of `step` once the path is walked, `None` while it is not.
    ///
    /// A solid put down after the walk was laid cuts the step short; the rest of the walk is laid again and walked on in
    /// the same step. Cut short `STUCK_STEPS` steps in a row, he walks the rest straight and the log says so.
    pub fn walk_path(
        &mut self,
        step: f64,
        read: &Read<'_>,
        notes: &mut Vec<String>,
    ) -> Option<f64> {
        if self.straight {
            return self.walk_straight(step);
        }
        let (unwalked, travelled) = self.take_the_walk(step, read);
        if self.path.is_empty() || travelled >= step - 0.001 {
            self.stuck = 0;
            return self.path.is_empty().then_some(unwalked);
        }
        self.stuck += 1;
        if self.stuck >= STUCK_STEPS {
            self.straight = true;
            notes.push(format!(
                "an officer of the park's cordon at {} finds no way on round what stands in his way and walks the rest \
                 of his walk straight",
                words::vec2(self.at)
            ));
            return self.walk_straight(step - travelled);
        }
        self.path = read.lay(self.at, &self.path, self.avoid, false);
        let (unwalked, _) = self.take_the_walk(step - travelled, read);
        self.path.is_empty().then_some(unwalked)
    }

    /// One walk through the way-finder: what of `step` is left, and how far he came.
    fn take_the_walk(&mut self, step: f64, read: &Read<'_>) -> (f64, f64) {
        let walked = read
            .ways
            .walk(read.world, self.at, &self.path, step, officer_walks());
        self.at = walked.at;
        self.path = walked.left;
        if walked.toward != Vec2::ZERO {
            self.heading = walked.toward;
        }
        (walked.unwalked, walked.travelled)
    }

    /// `step` px straight down the walk, through whatever stands on it.
    fn walk_straight(&mut self, step: f64) -> Option<f64> {
        let mut left = step;
        let mut reached = 0;
        while left > 0.0 && reached < self.path.len() {
            let to = self.path[reached];
            let gap = self.at.distance_to(to);
            if gap > 0.001 {
                self.heading = (to - self.at) / gap;
            }
            if gap <= left {
                self.at = to;
                left -= gap;
                reached += 1;
            } else {
                self.at += self.heading * left;
                left = 0.0;
            }
        }
        self.path.drain(..reached);
        if !self.path.is_empty() {
            return None;
        }
        self.straight = false;
        self.stuck = 0;
        Some(left)
    }
}

#[cfg(test)]
mod tests;
