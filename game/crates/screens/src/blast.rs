//! When the sky over the escape city lights up, and how brightly; and how near an explosion shakes her view.
//! Replaces `src/ui/flash_rhythm.gd` and `src/ui/blast_light.gd`.
//!
//! **Safe for viewers**: no flash begins within [`LEAST_GAP`] of the last one's start, so no second holds more
//! than three, and none is a strobe: each rises and dies away eased.

use base::Random;
use base::floats::{clampf, maxf, smoothstep};
use base::{Vec2, her_numbers};
use rows::distant_flash::distant_flash_wait;
use rows::{EventDef, event_catalogue};

/// How far a bang's flash lifts the light toward the blast's, and a far bomb's.
const NEAR_PEAK: f64 = 0.6;
const DISTANT_PEAK: f64 = 0.2;
const RISE_SECONDS: f64 = 0.05;
const FALL_SECONDS: f64 = 0.4;
const LEAST_GAP: f64 = 0.4;

#[derive(Clone, Debug)]
pub struct FlashRhythm {
    clock: f64,
    last_start: f64,
    /// The flashes still lit: each one's start and brightest, in the 32 bits the old game keeps them in.
    lit: Vec<Vec2>,
    is_a_bang_waiting: bool,
    /// The far flashes' draws and the seconds to the next, `None` while the night is not running.
    far: Option<(Random, f64)>,
}

impl Default for FlashRhythm {
    fn default() -> Self {
        Self {
            clock: 0.0,
            last_start: f64::NEG_INFINITY,
            lit: Vec::new(),
            is_a_bang_waiting: false,
            far: None,
        }
    }
}

impl FlashRhythm {
    /// Starts the far flashes: the same seed replays the same night.
    pub fn start_the_night(&mut self, seed: i64) {
        let mut draws = Random::new(seed);
        let wait = distant_flash_wait(draws.randf());
        self.far = Some((draws, wait));
    }

    /// Stops the far flashes; a bang still lights the sky.
    pub fn stop_the_night(&mut self) {
        self.far = None;
    }

    pub fn flash_for_a_bang(&mut self) {
        if self.may_begin() {
            self.begin(NEAR_PEAK);
        } else {
            self.is_a_bang_waiting = true;
        }
    }

    pub fn step(&mut self, delta: f64) {
        self.clock += delta;
        if let Some((_, wait)) = &mut self.far {
            *wait -= delta;
        }
        if self.is_a_bang_waiting && self.may_begin() {
            self.is_a_bang_waiting = false;
            self.begin(NEAR_PEAK);
        }
        let may = !self.is_a_bang_waiting && self.may_begin();
        if let Some((draws, wait)) = &mut self.far
            && *wait <= 0.0
            && may
        {
            *wait = distant_flash_wait(draws.randf());
            self.begin(DISTANT_PEAK);
        }
        let clock = self.clock;
        self.lit
            .retain(|flash| clock - flash.x() < RISE_SECONDS + FALL_SECONDS);
    }

    /// How lit the sky is, 0 to 1: the brightest of the flashes still lit.
    pub fn light(&self) -> f64 {
        self.lit.iter().fold(0.0, |level, flash| {
            maxf(level, flash.y() * shape(self.clock - flash.x()))
        })
    }

    fn may_begin(&self) -> bool {
        self.clock - self.last_start >= LEAST_GAP
    }

    fn begin(&mut self, peak: f64) {
        self.last_start = self.clock;
        self.lit.push(Vec2::new(self.clock, peak));
    }
}

fn shape(age: f64) -> f64 {
    if age < 0.0 {
        0.0
    } else if age < RISE_SECONDS {
        smoothstep(0.0, RISE_SECONDS, age)
    } else {
        let left = 1.0 - clampf((age - RISE_SECONDS) / FALL_SECONDS, 0.0, 1.0);
        left * left
    }
}

/// The light of the bombs on the escape city's streets. The root hands [`BlastLight::light`] to
/// [`paint::lit_by_a_blast`], so that the world alone is lit and no badge or button.
#[derive(Clone, Debug, Default)]
pub struct BlastLight {
    pub(crate) rhythm: FlashRhythm,
}

impl BlastLight {
    pub fn start_the_night(&mut self, seed: i64) {
        self.rhythm.start_the_night(seed);
    }

    /// Something went off at `place`. Answers by how much her view shakes, 0 to 1, felt further than it is
    /// heard; `None` for what does not light the sky.
    pub fn see_it_go_off(&mut self, row: &EventDef, place: Vec2, her: Option<Vec2>) -> Option<f64> {
        if !row.look().flashes_as_it_goes_off() {
            return None;
        }
        self.rhythm.flash_for_a_bang();
        her.map(|her| {
            let distance = her.distance_to(place);
            her_numbers::share_at(distance, event_catalogue::FINALE_EXPLOSION_FELT_WITHIN)
        })
    }

    pub fn step(&mut self, delta: f64) {
        self.rhythm.step(delta);
    }

    pub fn light(&self) -> f64 {
        self.rhythm.light()
    }
}

#[cfg(test)]
mod tests;
