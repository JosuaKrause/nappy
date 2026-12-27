//! The lamps of a vehicle on a call: which of its pictures of lamps shine at a moment of its clock, and how strongly.
//! They say only that it is on a call. Replaces `src/events/simulation/views/vehicle_lamps.gd`.
//!
//! A row of lamps takes turns, one lit fully and the ones lit before it fading; the rows go by their own lengths.

use base::floats::floori;
use rows::event_def::Look;

/// The most lamps any vehicle shows at once.
const MOST: usize = 24;

/// One row of lamps that takes turns.
struct Row {
    turns: &'static [&'static str],
    /// How long one turn lasts, in seconds.
    seconds: f64,
    /// The steps a turn is told in, and the steps a lamp goes on shining in after its turn, fading.
    steps: i64,
    fades_in: i64,
}

const POLICE_CAR: &[Row] = &[
    Row {
        turns: &[
            "bar_3_red",
            "bar_2_white",
            "bar_4_white",
            "bar_1_blue",
            "bar_5_blue",
            "bar_3_red",
            "bar_2_red",
            "bar_4_red",
            "bar_1_white",
            "bar_5_white",
        ],
        seconds: 0.1,
        steps: 2,
        // The steps from a lighting of a lamp to its next, less those of its turn.
        fades_in: 8,
    },
    Row {
        turns: &["grille_left", "grille_right"],
        seconds: 0.35,
        steps: 1,
        fades_in: 0,
    },
];

/// A pair of the fire truck's lamps that answer each other.
const fn pair(turns: &'static [&'static str]) -> Row {
    Row {
        turns,
        seconds: 0.3,
        steps: 6,
        fades_in: 6,
    }
}

const FIRE_TRUCK: &[Row] = &[
    Row {
        turns: &[
            "lamp_5", "lamp_7", "lamp_4", "lamp_2", "lamp_6", "lamp_8", "lamp_3", "lamp_1",
        ],
        seconds: 0.1,
        steps: 2,
        fades_in: 14,
    },
    pair(&["lamp_m_left", "lamp_m_right"]),
    pair(&["lamp_front_left", "lamp_front_right"]),
    pair(&["lamp_rear_red", "lamp_rear_blue"]),
];

/// The lamps that shine, each once, in the order they were first named, with its brightness from 0 to 1.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Shining {
    lamps: [(&'static str, f64); MOST],
    count: usize,
}

impl Shining {
    fn set(&mut self, name: &'static str, brightness: f64) {
        match self.lamps[..self.count].iter_mut().find(|l| l.0 == name) {
            Some(lamp) => lamp.1 = brightness,
            None => {
                if let Some(free) = self.lamps.get_mut(self.count) {
                    *free = (name, brightness);
                    self.count += 1;
                }
            }
        }
    }

    pub(crate) fn lamps(&self) -> &[(&'static str, f64)] {
        &self.lamps[..self.count]
    }
}

/// The lamps of a vehicle drawn as `look` that shine `seconds` into its call, `None` for a vehicle with none.
pub(crate) fn shining(look: Look, seconds: f64) -> Option<Shining> {
    let rows = match look {
        Look::PoliceCar => POLICE_CAR,
        Look::FireEngine => FIRE_TRUCK,
        _ => return None,
    };
    let mut shining = Shining {
        lamps: [("", 0.0); MOST],
        count: 0,
    };
    for row in rows {
        row.shine(seconds, &mut shining);
    }
    Some(shining)
}

impl Row {
    fn all_steps(&self) -> i64 {
        self.turns.len() as i64 * self.steps
    }

    fn step_at(&self, seconds: f64) -> i64 {
        let begun = floori(seconds * self.steps as f64 / self.seconds + 0.0001);
        begun.rem_euclid(self.all_steps())
    }

    fn lamp(&self, turn: i64) -> &'static str {
        self.turns[turn.rem_euclid(self.turns.len() as i64) as usize]
    }

    /// The lamps that still fade first, the oldest first, then the lit one, so that a lamp named twice is as bright
    /// as its latest turn.
    fn shine(&self, seconds: f64, shining: &mut Shining) {
        let step = self.step_at(seconds);
        let turn = |steps: i64| floori(steps as f64 / self.steps as f64);
        for since in (0..self.fades_in).rev() {
            let after = 1.0 - (since + 1) as f64 / self.fades_in as f64;
            if after > 0.0 && since % self.steps == step % self.steps {
                shining.set(self.lamp(turn(step) - turn(since) - 1), after);
            }
        }
        shining.set(self.lamp(turn(step)), 1.0);
    }
}

#[cfg(test)]
mod tests;
