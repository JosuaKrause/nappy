//! **What one of a park's people does when**: the blink, the turn of the head, the breath and the change of pose, each
//! after a wait drawn anew, so nobody in a park is a statue and no two of them move in step.
//!
//! **A clock of the person's own.** Every wait is drawn from the person's `roll` (worked out from the run's city and the
//! place they are in), and the clock is told the time and nothing else: where she is never reaches it, since a head that
//! turned as she came near, or a person who stirred, would be a warning. No pose lifts a hand over the elbow, and nothing
//! flashes.
//!
//! **The same roll is the same clock, however often it is asked.** The breath, the look and the pose each draw from a
//! stream of their own, so a person left alone for a minute and then run on to now is where they would have been had every
//! step asked ([`Clock::run_to`]): nothing is owed and nothing jumps.
//!
//! **Who swings and who pushes are one movement**: both take the time of the swing from one number of their own
//! (`together`), so the hands are at the back when the seat comes to them, while each blinks by themselves.
//!
//! Replaces `src/city/park_person_clock.gd`.

use crate::swing::{self, Held};
use base::hash::{Hashed, hash_list};
use base::{Random, Vec2};
use rows::park_person_clock::{
    BETWEEN_BLINKS, BETWEEN_TURNS, BLINK, BREATH, BREATH_IN_SHARE, HELD_TURN, ON_BOTH_LEGS,
    ON_ONE_LEG, Pose,
};
use std::collections::VecDeque;

/// The looks of a head, by the word their pictures carry: ahead, eyes shut, and turned a little to either side.
pub(crate) const AHEAD: &str = "open";
pub(crate) const EYES_SHUT: &str = "shut";
pub(crate) const TURNED: [&str; 2] = ["left", "right"];
/// Every look, in the order the pictures of a head are kept.
pub(crate) const LOOKS: [&str; 4] = [AHEAD, EYES_SHUT, "left", "right"];

/// How long after a turn of the head the next blink comes.
const AFTER_A_TURN: Vec2 = Vec2::new(0.6, 2.5);
/// How long one way of sitting is kept, and how long each of the three pictures on the way to another is shown.
const SEATED: Vec2 = Vec2::new(5.0, 10.0);
const SHIFTING: f64 = 0.15;
/// A child's rest between its strokes, how many strokes there are, and how much slower or faster than the strokes one
/// goes.
const CHILD_RESTS: Vec2 = Vec2::new(0.8, 2.6);
const STROKES_AT_ONCE: (i64, i64) = (2, 4);
const PACE: Vec2 = Vec2::new(0.9, 1.2);

/// The two ways a child plays in the sand: digging with a shovel, a pail beside it, and smoothing a heap with both hands.
pub(crate) const PLAYS: [&str; 2] = ["digs", "smooths"];
const DIGS: &[(&str, f64)] = &[
    ("digs_1", 0.45),
    ("digs_2", 0.3),
    ("digs_3", 0.35),
    ("digs_4", 0.5),
    ("digs_3", 0.25),
];
const SMOOTHS: &[(&str, f64)] = &[
    ("smooths_2", 0.5),
    ("smooths_1", 0.25),
    ("smooths_3", 0.5),
    ("smooths_1", 0.25),
];
/// The poses a child in the sand takes, by play.
pub(crate) const DIGGING: [&str; 4] = ["digs_1", "digs_2", "digs_3", "digs_4"];
pub(crate) const SMOOTHING: [&str; 3] = ["smooths_1", "smooths_2", "smooths_3"];

/// The three ways of sitting. Leaning forward and crossing the legs are each reached from resting against the back,
/// through three pictures.
const RESTS: &str = "rests";
const LEANS: &str = "leans";
const CROSSES: &str = "crosses";
const TO_LEAN: [&str; 3] = ["to_lean_1", "to_lean_2", "to_lean_3"];
const TO_CROSS: [&str; 3] = ["to_cross_1", "to_cross_2", "to_cross_3"];
/// Every pose of somebody who sits.
pub(crate) const SITTING_POSES: [&str; 9] = [
    RESTS,
    LEANS,
    CROSSES,
    TO_LEAN[0],
    TO_LEAN[1],
    TO_LEAN[2],
    TO_CROSS[0],
    TO_CROSS[1],
    TO_CROSS[2],
];
/// The stances of somebody standing: the weight on either leg, and on both between the two.
const ON_A_LEG: [&str; 2] = ["weight_left", "weight_right"];
const ON_BOTH: &str = "stands";
pub(crate) const STANDING_POSES: [&str; 3] = ["weight_left", "weight_right", "stands"];

/// Whether `pose` is one of the pictures between two ways of sitting.
pub(crate) fn is_on_the_way(pose: &str) -> bool {
    pose.starts_with("to_")
}

/// Which of the three ways of sitting has a picture and a shadow for `pose`: the pose itself, or the nearest there is.
pub(crate) fn nearest_seated(pose: &'static str) -> &'static str {
    if !is_on_the_way(pose) {
        pose
    } else if pose.starts_with("to_lean") {
        LEANS
    } else {
        RESTS
    }
}

/// The clock of one person.
#[derive(Clone, Debug)]
pub(crate) struct Clock {
    kind: Pose,
    play: &'static str,
    breath_chance: Random,
    look_chance: Random,
    pose_chance: Random,
    chest_up: bool,
    breath: f64,
    breath_changes: f64,
    look: &'static str,
    look_changes: f64,
    turn_due: f64,
    /// Which side the head turns to next, an index into [`TURNED`].
    side: usize,
    /// The pose now, the last one that was kept for a while, the one before it, and what comes next.
    pose: &'static str,
    settled: &'static str,
    settled_before: &'static str,
    pose_changes: f64,
    coming: VecDeque<Held>,
    /// One swing there and back of who swings or who pushes, empty for everybody else.
    round: Vec<Held>,
    next_change: f64,
}

impl Clock {
    /// The clock of somebody of `kind`, at the start of their day. `play` is which of [`PLAYS`] a child is at, and nobody
    /// else's; `together` is what who swings and who pushes share.
    pub(crate) fn new(kind: Pose, roll: i64, play: &'static str, together: i64) -> Self {
        let chance = |of: &str| Random::new(hash_list(&[Hashed::Whole(roll), Hashed::Text(of)]));
        let mut clock = Self {
            kind,
            play,
            breath_chance: chance("breath"),
            look_chance: chance("look"),
            pose_chance: chance("pose"),
            chest_up: false,
            breath: 0.0,
            breath_changes: f64::INFINITY,
            look: AHEAD,
            look_changes: 0.0,
            turn_due: 0.0,
            side: 0,
            pose: "",
            settled: "",
            settled_before: "",
            pose_changes: 0.0,
            coming: VecDeque::new(),
            round: Vec::new(),
            next_change: 0.0,
        };
        if matches!(kind, Pose::Sitting | Pose::Standing) {
            clock.breath = between(&mut clock.breath_chance, BREATH);
            clock.breath_changes = clock
                .breath_chance
                .randf_range(0.0, clock.breath * (1.0 - BREATH_IN_SHARE));
        }
        clock.look_changes = clock.look_chance.randf_range(0.0, BETWEEN_BLINKS.y());
        clock.turn_due = clock.look_chance.randf_range(0.0, BETWEEN_TURNS.y());
        clock.side = clock.look_chance.randi_range(0, 1) as usize;
        // Some way into the first pose already, so a park's people do not all begin one together.
        match kind {
            Pose::Sitting => {
                clock.settled =
                    [RESTS, LEANS, CROSSES][clock.pose_chance.randi_range(0, 2) as usize];
                clock.pose_changes = clock.pose_chance.randf_range(0.0, SEATED.y());
            }
            Pose::Standing => {
                clock.settled = ON_A_LEG[clock.pose_chance.randi_range(0, 1) as usize];
                clock.pose_changes = clock.pose_chance.randf_range(0.0, ON_ONE_LEG.y());
            }
            Pose::ChildSwinging | Pose::ChildPushing => {
                clock.pose_chance =
                    Random::new(hash_list(&[Hashed::Whole(together), Hashed::Text("swing")]));
                let pace = between(&mut clock.pose_chance, swing::PACE);
                clock.round = if kind == Pose::ChildSwinging {
                    swing::swinging(pace)
                } else {
                    swing::pushing(pace)
                };
                clock.pose_changes = -clock.pose_chance.randf() * swing::THERE_AND_BACK * pace;
                while clock.pose_changes <= 0.0 {
                    clock.pose_on();
                }
                clock.settled = clock.pose;
            }
            Pose::Child => {
                clock.settled = if play == PLAYS[0] {
                    "digs_2"
                } else {
                    "smooths_1"
                };
                clock.pose_changes = clock.pose_chance.randf_range(0.0, CHILD_RESTS.y());
            }
        }
        clock.pose = clock.settled;
        clock.mark_the_next_change();
        clock
    }

    /// How the person is held now: one of the poses their pictures are named by.
    pub(crate) fn pose(&self) -> &'static str {
        self.pose
    }

    /// Whether the chest is up. Not on the way between two ways of sitting, where no picture has it.
    pub(crate) fn breathes_in(&self) -> bool {
        self.chest_up && !is_on_the_way(self.pose)
    }

    /// What the head does now: [`AHEAD`], [`EYES_SHUT`] or one of [`TURNED`].
    pub(crate) fn look(&self) -> &'static str {
        self.look
    }

    /// The moment the next of the three changes, in the seconds [`Clock::run_to`] is told: until then nothing about the
    /// person does.
    pub(crate) fn next_change(&self) -> f64 {
        self.next_change
    }

    /// **The first moment from `from` on, in the seconds [`Clock::run_to`] is told, at which whoever it is may get up**:
    /// `from` itself for everybody but who swings, who sits on until the seat hangs straight down, less than half a swing
    /// more. It changes nothing.
    pub(crate) fn gets_up_at(&self, from: f64) -> f64 {
        if self.kind != Pose::ChildSwinging {
            return from;
        }
        let mut at_pose = self.pose;
        let mut starts = f64::NEG_INFINITY;
        let mut ends = self.pose_changes;
        let mut coming = self.coming.iter().chain(self.round.iter().cycle());
        while ends <= from || !swing::hangs_straight(at_pose) {
            let Some(held) = coming.next() else {
                break;
            };
            at_pose = held.pose;
            starts = ends;
            ends += held.seconds;
        }
        base::floats::maxf(from, starts)
    }

    /// Whoever it is gets up and goes: nothing of them changes any more, and what goes on is the seat of a swing, which
    /// swings out.
    pub(crate) fn get_up(&mut self) {
        self.breath_changes = f64::INFINITY;
        self.look_changes = f64::INFINITY;
        if self.kind == Pose::ChildSwinging {
            self.coming = swing::swinging_out(self.pose).into();
            self.pose_on();
        } else {
            self.pose_changes = f64::INFINITY;
        }
        self.mark_the_next_change();
    }

    /// Runs the clock on to `now`, seconds since it began, and answers whether the person looks different. A `now` the
    /// clock has already reached changes nothing.
    pub(crate) fn run_to(&mut self, now: f64) -> bool {
        if now < self.next_change {
            return false;
        }
        let before = (self.pose, self.breathes_in(), self.look);
        while self.breath_changes <= now {
            self.chest_up = !self.chest_up;
            self.breath_changes += self.breath
                * if self.chest_up {
                    BREATH_IN_SHARE
                } else {
                    1.0 - BREATH_IN_SHARE
                };
        }
        while self.look_changes <= now {
            self.look_on();
        }
        while self.pose_changes <= now {
            self.pose_on();
        }
        self.mark_the_next_change();
        before != (self.pose, self.breathes_in(), self.look)
    }

    fn mark_the_next_change(&mut self) {
        self.next_change = base::floats::minf(
            self.breath_changes,
            base::floats::minf(self.look_changes, self.pose_changes),
        );
    }

    /// The next change of the look: a blink or a turn begins, or the one that stands ends.
    fn look_on(&mut self) {
        if self.look == EYES_SHUT {
            self.look = AHEAD;
            self.look_changes += between(&mut self.look_chance, BETWEEN_BLINKS) - BLINK;
        } else if self.look != AHEAD {
            self.look = AHEAD;
            self.look_changes += between(&mut self.look_chance, AFTER_A_TURN);
            self.turn_due = self.look_changes + between(&mut self.look_chance, BETWEEN_TURNS);
        } else if self.look_changes >= self.turn_due {
            self.look = TURNED[self.side];
            self.side = 1 - self.side;
            self.look_changes += between(&mut self.look_chance, HELD_TURN);
        } else {
            self.look = EYES_SHUT;
            self.look_changes += BLINK;
        }
    }

    /// The next pose, worked out a stretch at a time.
    fn pose_on(&mut self) {
        if self.coming.is_empty() {
            match self.kind {
                Pose::Sitting => self.sit_another_way(),
                Pose::Standing => {
                    self.coming.push_back(Held {
                        pose: ON_BOTH,
                        seconds: ON_BOTH_LEGS,
                    });
                    let next = if self.settled == ON_A_LEG[0] { 1 } else { 0 };
                    self.settle_in(ON_A_LEG[next], ON_ONE_LEG);
                }
                Pose::ChildSwinging | Pose::ChildPushing => {
                    self.coming.extend(self.round.iter().copied());
                }
                Pose::Child => self.play_on(),
            }
        }
        let held = self
            .coming
            .pop_front()
            .expect("every kind of person has a next pose");
        self.pose = held.pose;
        self.pose_changes += held.seconds;
    }

    /// From resting against the back to leaning or to crossed legs, whichever it was not the last time, and from either
    /// back to resting.
    fn sit_another_way(&mut self) {
        let mut going_to = RESTS;
        let mut by = self.settled;
        let mut order = [2, 1, 0];
        if self.settled == RESTS {
            going_to = [LEANS, CROSSES][self.pose_chance.randi_range(0, 1) as usize];
            if !self.settled_before.is_empty() {
                going_to = if self.settled_before == LEANS {
                    CROSSES
                } else {
                    LEANS
                };
            }
            by = going_to;
            order = [0, 1, 2];
        }
        let way = if by == LEANS { TO_LEAN } else { TO_CROSS };
        for number in order {
            self.coming.push_back(Held {
                pose: way[number],
                seconds: SHIFTING,
            });
        }
        self.settle_in(going_to, SEATED);
    }

    fn settle_in(&mut self, pose: &'static str, seconds: Vec2) {
        self.settled_before = self.settled;
        self.settled = pose;
        let seconds = between(&mut self.pose_chance, seconds);
        self.coming.push_back(Held { pose, seconds });
    }

    /// A few strokes and a rest.
    fn play_on(&mut self) {
        let stroke = if self.play == PLAYS[0] { DIGS } else { SMOOTHS };
        for _ in 0..self
            .pose_chance
            .randi_range(STROKES_AT_ONCE.0, STROKES_AT_ONCE.1)
        {
            let pace = between(&mut self.pose_chance, PACE);
            for &(pose, held) in stroke {
                self.coming.push_back(Held {
                    pose,
                    seconds: held * pace,
                });
            }
        }
        let seconds = between(&mut self.pose_chance, CHILD_RESTS);
        self.coming.push_back(Held {
            pose: self.settled,
            seconds,
        });
    }
}

fn between(chance: &mut Random, ends: Vec2) -> f64 {
    chance.randf_range(ends.x(), ends.y())
}

#[cfg(test)]
mod tests;
