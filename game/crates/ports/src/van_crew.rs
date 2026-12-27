//! What the person at a van is doing, from step to step: the ice cream seller's round and the repair crews'. A look keeps
//! nothing, so the event keeps this beside its other carried numbers ([`crate::Carried`]) and takes it on once a step.
//! Replaces `src/events/simulation/views/van_crew_clock.gd`.
//!
//! **The round is a function of the van's own clock**: it draws from a generator of its own, seeded by the van's number, so
//! that whoever asks at whatever moments is told the same.

use base::Random;
use base::hash::{Hashed, hash_list};
use rows::vehicle_kit::Beat;
use std::borrow::Cow;
use std::rc::Rc;

/// Nobody shows: the crew is below, or no step is meant.
const GONE: &str = "";
const STILL: &str = "still";
/// The steps of the seller's round and how long each may be held, in seconds.
const SELLS: [(&str, f64, f64); 11] = [
    ("rests", 1.0, 2.2),
    ("rests_briefly", 0.3, 0.6),
    ("back", 0.3, 0.5),
    ("blink", 0.17, 0.17),
    ("looks", 0.9, 1.6),
    ("holds_out", 1.4, 2.0),
    ("puts_away", 0.35, 0.45),
    ("digs_near", 0.26, 0.34),
    ("digs_far", 0.26, 0.34),
    ("lifts", 0.45, 0.6),
    ("fills", 0.4, 0.55),
];
/// The same for the man who comes up out of the sewer.
const WORKS: [(&str, f64, f64); 11] = [
    (STILL, 0.5, 0.9),
    ("brings", 0.18, 0.18),
    ("over", 0.18, 0.18),
    ("lays", 0.34, 0.44),
    ("lets_go", 0.18, 0.18),
    ("grips", 0.28, 0.38),
    ("pushes", 0.16, 0.16),
    ("rises", 0.16, 0.16),
    ("top", 0.5, 1.1),
    ("looks_left", 0.7, 1.3),
    ("looks_right", 0.7, 1.3),
];
/// The seller's steps that show him standing still.
const RESTING: [&str; 3] = ["rests", "rests_briefly", "back"];
/// How often the seller digs into his chest.
const DIGS: (i64, i64) = (2, 3);
/// The pictures of one climb up, each held a pull or a rest on a rung.
const CLIMBS: [&str; 13] = [
    "up_00", "up_01", "up_02", "up_03", "up_04", "up_05", "up_06", "up_07", "up_08", "up_09",
    "up_10", "up_11", "up_12",
];
const PULLS: (f64, f64) = (0.12, 0.12);
const RESTS_ON_A_RUNG: (f64, f64) = (0.26, 0.36);
/// How long he stays down.
const BELOW: (f64, f64) = (3.5, 6.0);
const LAYS_THE_WRENCH: [&str; 7] = [
    "brings", "over", "lays", "lets_go", "grips", "pushes", "rises",
];

/// See the module.
#[derive(Clone, Debug, PartialEq)]
pub struct VanCrew {
    /// The van's own number, its generator's seed.
    roll: i64,
    /// The seller, not a crew.
    sells: bool,
    /// The set round of the cable and the power crews, empty for those whose round is drawn anew.
    set_round: Rc<[Beat]>,
    /// The next beat of the set round, past the end for one that has to begin it again.
    at: usize,
    chance: Random,
    /// The steps of the round that are still to come, the next one last.
    coming: Vec<&'static str>,
    step: Cow<'static, str>,
    began: f64,
    changes: f64,
    begun: i64,
}

impl VanCrew {
    /// The crew of the van with this number, the seller where `sells`; a set round where the vehicle has one.
    pub fn new(sells: bool, roll: i64, set_round: Vec<Beat>) -> Self {
        let mut crew = Self {
            roll,
            sells,
            set_round: set_round.into(),
            at: 0,
            chance: Random::new(0),
            coming: Vec::new(),
            step: Cow::Borrowed(STILL),
            began: 0.0,
            changes: 0.0,
            begun: 0,
        };
        crew.begin();
        crew
    }

    /// The round brought to `now` seconds on the van's own clock; a clock that went back begins it again.
    pub fn go_on_to(&mut self, now: f64) {
        if now < self.began {
            self.begin();
        }
        while now >= self.changes {
            self.go_on();
        }
    }

    /// The word of the step he is at, empty while nobody shows.
    pub fn step(&self) -> &str {
        &self.step
    }

    /// How many steps have begun.
    pub fn begun(&self) -> i64 {
        self.begun
    }

    fn begin(&mut self) {
        self.begun = 0;
        let seed = hash_list(&[Hashed::Whole(self.roll), Hashed::Text("van_crew")]);
        self.chance = Random::new(seed);
        self.coming.clear();
        self.at = 0;
        self.changes = 0.0;
        if !self.set_round.is_empty() {
            let last = i64::try_from(self.set_round.len()).unwrap_or(1) - 1;
            self.at = usize::try_from(self.chance.randi_range(0, last)).unwrap_or(0);
        }
        self.go_on();
    }

    fn go_on(&mut self) {
        let held = if self.set_round.is_empty() {
            let next = self.next_of_the_round();
            let resting = RESTING.contains(&next);
            self.step = Cow::Borrowed(if resting { STILL } else { next });
            self.held_for(next)
        } else {
            if self.at >= self.set_round.len() {
                self.at = 0;
            }
            let beat = &self.set_round[self.at];
            self.at += 1;
            self.step = Cow::Owned(beat.step().to_owned());
            (beat.held().x(), beat.held().y())
        };
        self.began = self.changes;
        self.begun += 1;
        self.changes += self.chance.randf_range(held.0, held.1);
    }

    fn next_of_the_round(&mut self) -> &'static str {
        if self.coming.is_empty() {
            let mut round = if self.sells {
                self.a_sale()
            } else {
                self.a_look_out()
            };
            round.reverse();
            self.coming = round;
        }
        self.coming.pop().expect("a round has steps")
    }

    fn held_for(&self, step: &str) -> (f64, f64) {
        let of = |table: &[(&str, f64, f64)]| {
            let line = table.iter().find(|line| line.0 == step);
            line.map(|line| (line.1, line.2))
        };
        if self.sells {
            return of(&SELLS).expect("a step of the seller's round");
        }
        if step == GONE {
            return BELOW;
        }
        if let Some(rung) = CLIMBS.iter().position(|up| *up == step) {
            return if rung % 2 == 1 {
                PULLS
            } else {
                RESTS_ON_A_RUNG
            };
        }
        of(&WORKS).expect("a step of the crew's round")
    }

    fn a_sale(&mut self) -> Vec<&'static str> {
        let mut round = vec![
            "rests",
            "blink",
            "rests",
            "looks",
            "rests_briefly",
            "blink",
            "rests",
            "holds_out",
            "back",
            "puts_away",
        ];
        for _ in 0..self.chance.randi_range(DIGS.0, DIGS.1) {
            round.extend(["digs_near", "digs_far"]);
        }
        round.extend(["lifts", "fills"]);
        round
    }

    fn a_look_out(&mut self) -> Vec<&'static str> {
        let mut up: Vec<&'static str> = CLIMBS.to_vec();
        up.push(STILL);
        up.extend(LAYS_THE_WRENCH);
        let down: Vec<&'static str> = up.iter().rev().copied().collect();
        let mut looks = ["looks_left", "looks_right"];
        if self.chance.randi_range(0, 1) == 1 {
            looks.reverse();
        }
        let mut round = up;
        round.extend(["top", looks[0], "top", looks[1], "top"]);
        round.extend(down);
        round.push(GONE);
        round
    }
}

#[cfg(test)]
mod tests;
