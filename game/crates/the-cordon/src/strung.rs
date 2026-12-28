//! What a taper carries and leaves behind him: the arm that drops the poles and fetches the next, the poles he lets go,
//! and the loose tape he pulls along. **Pictures only**: nothing the cordon decides about the close asks anything here.
//!
//! Replaces `src/resistance/dropping_arm.gd`, `cordon_stringer.gd`, and what of `cordon_pole.gd` and
//! `cordon_ribbon.gd` goes on from step to step.

use base::floats::{clampf, maxf, move_toward, roundi};
use base::{Vec2, polygons};
use ports::CordonHandSeen;

/// How far he has walked after letting a pole go when the hand sets off for the next, is at the bundle, leaves it, and
/// is out at his side again, in px.
const SETS_OFF: f64 = 3.5;
const AT_THE_BUNDLE: f64 = 11.9;
const LEAVES_IT: f64 = 14.7;
const OUT_AGAIN: f64 = 23.1;
/// The least pace it fetches at, in px of his walk a second, whatever he does himself.
const PACE: f64 = 70.0;
/// The arm's state with nothing in the hand out at his side, and with the next pole there.
pub(crate) const EMPTY: i64 = 0;
pub(crate) const HOLDING: i64 = 6;

/// How far before a pole's place he lets it go, in px of his walk, and the longest it falls.
const LETS_GO_BEFORE: f64 = 14.0;
const FALLS_AT_MOST: f64 = 0.3;
/// How long a pole falls that he could not let go on the way.
const FALLS_LATE: f64 = 0.15;
/// How far from the barrier's line he may be to have a pole for it or its tape in his hand.
pub(crate) const BESIDE: f64 = crate::line::OFFICER_OUTSIDE * 1.5;
/// How long a pole bounces where it lands.
const BOUNCES_FOR: f64 = 0.1;

/// The arm of an officer who puts up the barrier.
#[derive(Clone, Debug)]
pub(crate) struct Arm {
    since: f64,
    has_another: bool,
}

impl Default for Arm {
    fn default() -> Self {
        Self {
            since: f64::INFINITY,
            has_another: true,
        }
    }
}

impl Arm {
    /// Takes it on by one step: `moved` px of his walk in `delta` seconds.
    pub fn follow(&mut self, moved: f64, delta: f64) {
        self.since += maxf(moved, PACE * delta);
    }

    /// The hand opens. It fetches the next pole where there `is_another` to drop, and stays out empty otherwise.
    pub fn let_go(&mut self, is_another: bool) {
        self.since = 0.0;
        self.has_another = is_another;
    }

    pub fn is_ready(&self) -> bool {
        self.state() == HOLDING
    }

    /// Which of the arm's seven pictures it is in.
    pub fn state(&self) -> i64 {
        if self.has_another && self.since >= LEAVES_IT {
            let back = clampf((self.since - LEAVES_IT) / (OUT_AGAIN - LEAVES_IT), 0.0, 1.0);
            return HOLDING - 3 + roundi(back * 3.0);
        }
        if !self.has_another {
            return EMPTY;
        }
        let there = (self.since - SETS_OFF) / (AT_THE_BUNDLE - SETS_OFF);
        roundi(clampf(there, 0.0, 1.0) * 3.0)
    }
}

/// One pole of the barrier, standing or on its way to its place.
#[derive(Clone, Debug)]
pub(crate) struct Pole {
    pub(crate) place: Vec2,
    pub(crate) falls_for: f64,
    pub(crate) fallen: f64,
    /// The hand it was let go from, `None` for one simply put there.
    pub(crate) from: Option<CordonHandSeen>,
}

impl Pole {
    pub(crate) fn is_falling(&self) -> bool {
        self.fallen < self.falls_for + BOUNCES_FOR
    }

    pub fn step(&mut self, delta: f64) {
        if self.is_falling() {
            self.fallen += delta;
        }
    }
}

/// The poles by where they stand, the one list both officers share.
#[derive(Clone, Debug, Default)]
pub(crate) struct Poles(pub Vec<Pole>);

impl Poles {
    /// The pole at `place`, standing or on its way there.
    pub fn at(&self, place: Vec2) -> Option<usize> {
        self.0
            .iter()
            .position(|pole| pole.place.distance_to(place) < 1.0)
    }

    fn put(&mut self, place: Vec2, falls_for: f64, fallen: f64, from: Option<CordonHandSeen>) {
        self.0.push(Pole {
            place,
            falls_for,
            fallen,
            from,
        });
    }

    /// He comes toward `place`, `left` px of his walk away at `pace`: lets its pole go in time for it to stand when he
    /// is there. `another` says whether there is one more after it.
    pub fn come_toward(
        &mut self,
        arm: &mut Arm,
        hand: CordonHandSeen,
        place: Vec2,
        left: f64,
        pace: f64,
        another: bool,
    ) {
        if left > LETS_GO_BEFORE || pace <= 0.0 || left / pace > FALLS_AT_MOST {
            return;
        }
        if self.at(place).is_none() && arm.is_ready() {
            self.put(place, maxf(left / pace, 0.001), 0.0, Some(hand));
            arm.let_go(another);
        }
    }

    /// The pole at `place` stands from now: the one let go on the way, one that falls from his hand where he is beside
    /// it with one, and otherwise simply there.
    pub fn plant(&mut self, arm: &mut Arm, hand: CordonHandSeen, place: Vec2, another: bool) {
        if self.at(place).is_some() {
            return;
        }
        if arm.is_ready() && hand.place.distance_to(place) <= BESIDE {
            self.put(place, FALLS_LATE, 0.0, Some(hand));
            arm.let_go(another);
        } else {
            self.put(place, 0.0, f64::INFINITY, None);
        }
    }
}

/// How long the loose tape takes to sink to the ground or come up, to run out from its pole or back, and to be handed
/// across the open gap, in seconds.
const SINKS_FOR: f64 = 0.15;
const RUNS_OUT_FOR: f64 = 0.12;
const HANDED_ACROSS_FOR: f64 = 0.3;

/// Where a ribbon's far end is.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub(crate) enum End {
    #[default]
    Nowhere,
    Pole(usize),
    Hand,
}

/// The tape while it is still loose.
#[derive(Clone, Debug)]
pub(crate) struct Ribbon {
    pub(crate) from: Option<usize>,
    pub(crate) to: End,
    pub(crate) crossed: bool,
    pub(crate) is_across: bool,
    pub(crate) sunk: f64,
    pub(crate) out: f64,
    pub(crate) runs: bool,
    pub(crate) lies: bool,
}

/// One that is nowhere yet, across the screen as the old one starts.
impl Default for Ribbon {
    fn default() -> Self {
        Self {
            from: None,
            to: End::Nowhere,
            crossed: false,
            is_across: true,
            sunk: 0.0,
            out: 0.0,
            runs: false,
            lies: false,
        }
    }
}

impl Ribbon {
    fn run(&mut self, pole: Option<usize>, crossed: bool) {
        self.lies = false;
        self.from = pole;
        self.crossed = crossed;
        self.runs = true;
    }

    /// From `pole` to his hand, along a stretch that goes across the screen or up it.
    fn run_to_hand(&mut self, pole: usize, is_across: bool, crossed: bool) {
        self.run(Some(pole), crossed);
        self.is_across = is_across;
        self.to = End::Hand;
    }

    /// From `pole` to `other`, whole at once, since he has pulled it there.
    fn run_to_pole(&mut self, pole: usize, other: usize, crossed: bool) {
        self.run(Some(pole), crossed);
        self.to = End::Pole(other);
        self.out = 1.0;
    }

    /// On the ground across the open gap, once it has been handed over.
    fn lie_across(&mut self, pole: Option<usize>, other: Option<usize>) {
        if !self.lies {
            self.out = 0.0;
        }
        self.run(pole, true);
        self.sunk = 1.0;
        self.to = other.map_or(End::Nowhere, End::Pole);
        self.lies = true;
    }

    fn take_in(&mut self) {
        self.runs = false;
        self.lies = false;
        if matches!(self.to, End::Pole(_)) {
            self.out = 0.0;
        }
    }

    pub fn step(&mut self, delta: f64) {
        let lasts = if self.lies {
            HANDED_ACROSS_FOR
        } else {
            RUNS_OUT_FOR
        };
        self.out = move_toward(self.out, if self.runs { 1.0 } else { 0.0 }, delta / lasts);
        let down = if self.crossed { 1.0 } else { 0.0 };
        self.sunk = move_toward(self.sunk, down, delta / SINKS_FOR);
    }

    pub fn is_shown(&self) -> bool {
        self.out > 0.0 && self.from.is_some() && self.to != End::Nowhere
    }
}

/// One stretch as he goes along it.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Reach {
    pub(crate) from: Vec2,
    pub(crate) to: Vec2,
    pub(crate) gets_tape: bool,
    pub(crate) is_crossed: bool,
}

impl Reach {
    fn goes_across(&self) -> bool {
        (self.to.x() - self.from.x()).abs() >= (self.to.y() - self.from.y()).abs()
    }

    fn away(&self, point: Vec2) -> f64 {
        polygons::closest_on_segment(point, self.from, self.to).distance_to(point)
    }
}

/// The two ribbons of one taper: the tape to his hand, and the tape between the last two poles until its stretch is
/// closed.
#[derive(Clone, Debug, Default)]
pub(crate) struct Ribbons {
    pub(crate) loose: Ribbon,
    pub(crate) pulled: Ribbon,
}

impl Ribbons {
    /// The tape he pulls along `now`, the stretch he is on, and `next`, the one after it. Both none where he has none in
    /// hand.
    pub fn pull(&mut self, poles: &Poles, officer: Vec2, now: Option<Reach>, next: Option<Reach>) {
        let start = now.and_then(|reach| poles.at(reach.from));
        let end = now.and_then(|reach| poles.at(reach.to));
        match (start, end, now) {
            (Some(start), Some(end), Some(now)) if now.gets_tape => {
                self.pulled.run_to_pole(start, end, now.is_crossed);
            }
            _ => self.pulled.take_in(),
        }
        let on = if end.is_some() { next } else { now };
        match (on, end.or(start)) {
            (Some(on), Some(pole)) if on.gets_tape && on.away(officer) <= BESIDE => {
                if end.is_some() && self.loose.runs && self.loose.from == start {
                    self.pulled.sunk = self.loose.sunk;
                }
                self.loose
                    .run_to_hand(pole, on.goes_across(), on.is_crossed);
            }
            _ => self.loose.take_in(),
        }
    }

    /// The tape lies on the ground from the pole at `from` across to the one at `to`, until it is pulled taut.
    pub fn lay_across(&mut self, poles: &Poles, from: Vec2, to: Vec2) {
        self.loose.take_in();
        self.pulled.lie_across(poles.at(from), poles.at(to));
    }
}

#[cfg(test)]
mod tests;
