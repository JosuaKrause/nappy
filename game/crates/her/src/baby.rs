//! The baby's two meters: how excited and how sleepy it is, and what follows. Replaces `src/player/baby.gd`.

use base::floats::{clampf, minf};
use base::{BabyState, tuning};
use facts::WorldMap;
use ports::{BabyCue, BabyNow, ExcitementSources, GroundForTheBaby, HerNow, LANDED_WINDOW, Told};
use std::collections::VecDeque;

/// What goes out of the meter a second while she stands and while she runs. Standing calms nobody.
const DECAY_IDLE: f64 = 0.0;
const DECAY_RUNNING: f64 = 0.5;
/// What an alley and a full run put on it a second.
const FROM_ALLEY: f64 = 3.0;
const FROM_RUNNING: f64 = 14.0;
/// From here on the mark over the stroller is the loud one.
const NEARLY_CRYING: f64 = 80.0;
/// A full meter is not yet a cry: only this many points more, net, within these seconds.
const OVERFLOW_TO_CRY: f64 = 9.5;
const OVERFLOW_WINDOW: f64 = 3.0;
/// This far under waking a sleeping baby stirs.
const STIR_MARGIN: f64 = 12.0;
/// What goes out of the sleepiness a second while she stands.
const SLEEPINESS_DRAIN_IDLE: f64 = 1.0;
/// How much of what comes in reaches a sleeping baby, and how sleepy one is that was woken.
const SLEEPING_SENSITIVITY: f64 = 0.55;
const SLEEPINESS_ONCE_WOKEN: f64 = 50.0;

/// Points that came within a window of time, with when.
#[derive(Clone, Debug, Default)]
struct Lately(VecDeque<(f64, f64)>);

impl Lately {
    fn take(&mut self, clock: f64, window: f64, points: f64) {
        self.forget(clock - window);
        if points > 0.0 {
            self.0.push_back((clock, points));
        }
    }
    fn forget(&mut self, before: f64) {
        while self.0.front().is_some_and(|(when, _)| *when < before) {
            self.0.pop_front();
        }
    }
    fn sum(&self) -> f64 {
        self.0.iter().fold(0.0, |sum, (_, points)| sum + points)
    }
}

/// The baby and its meters.
#[derive(Clone, Debug)]
pub struct Baby {
    starts_at: f64,
    /// Nothing comes in, for a run that only looks at the city.
    is_frozen: bool,
    now: BabyNow,
    clock: f64,
    from_herself: Lately,
    went_out: Lately,
    overflow: Lately,
}

impl Baby {
    /// An awake one with an empty meter that is `starting_sleepiness` sleepy as a day begins.
    pub fn new(starting_sleepiness: f64, is_frozen: bool) -> Self {
        let mut now = BabyNow::awake();
        now.sleepiness = starting_sleepiness;
        Self {
            starts_at: starting_sleepiness,
            is_frozen,
            now,
            clock: 0.0,
            from_herself: Lately::default(),
            went_out: Lately::default(),
            overflow: Lately::default(),
        }
    }

    pub fn now(&self) -> &BabyNow {
        &self.now
    }

    /// As a day begins.
    pub fn reset(&mut self, told: &mut Vec<Told>) {
        let clock = self.clock;
        let state = self.now.state;
        *self = Self::new(self.starts_at, self.is_frozen);
        self.clock = clock;
        self.now.state = state;
        self.turn(BabyState::Awake, told);
    }

    /// Puts it to sleep at once.
    pub fn fall_asleep(&mut self, told: &mut Vec<Told>) {
        self.now.sleepiness = tuning::METER_MAX;
        self.turn(BabyState::Asleep, told);
        told.push(Told::ReturnBegan);
    }

    /// The two meters as a scene has them.
    pub fn set_meters(&mut self, sleepiness: f64, excitement: f64) {
        (self.now.sleepiness, self.now.excitement) = (sleepiness, excitement);
    }

    /// One step of `delta` seconds where she is now, over what every owner of `owners` puts on her there, in their order.
    /// A baby that cries feels nothing more.
    pub fn step(
        &mut self,
        delta: f64,
        her: &HerNow,
        world: &dyn WorldMap,
        ground: &GroundForTheBaby,
        owners: &mut [&mut dyn ExcitementSources],
        told: &mut Vec<Told>,
    ) {
        if self.now.state == BabyState::Crying {
            return;
        }
        let idle = is_idle(her, world);
        let runs = her.run_excess > 0.0;
        self.excite(delta, (her, idle, runs), world, ground, owners, told);
        self.lull(delta, idle, runs, ground.lulls);
        self.change_its_state(told);
        self.now.sensitivity = sensitivity(self.now.state);
        self.now.is_asleep = self.now.state == BabyState::Asleep;
        self.now.stall = self.stall(idle, runs);
    }

    fn excite(
        &mut self,
        delta: f64,
        (her, idle, runs): (&HerNow, bool, bool),
        world: &dyn WorldMap,
        ground: &GroundForTheBaby,
        owners: &mut [&mut dyn ExcitementSources],
        told: &mut Vec<Told>,
    ) {
        self.clock += delta;
        let felt = sensitivity(self.now.state);
        let (mut incoming, mut from_herself) = (0.0, 0.0);
        if !self.is_frozen {
            incoming = self.charge(delta, felt, her, world, owners, told);
            // One term at a time: the two summed first would round otherwise.
            from_herself = FROM_RUNNING * her.run_excess;
            incoming += from_herself;
            if ground.is_an_alley {
                incoming += FROM_ALLEY;
                from_herself += FROM_ALLEY;
            }
        }
        incoming *= felt;
        self.from_herself
            .take(self.clock, LANDED_WINDOW, from_herself * felt * delta);
        let decay = decay_rate(idle, runs) * ground.quiets;
        let before = self.now.excitement;
        // What goes out is at most what the meter holds with what has just come in.
        let went_out = minf(decay * delta, before + incoming * delta);
        self.went_out.take(self.clock, LANDED_WINDOW, went_out);
        let net = incoming - decay;
        self.now.excitement = clampf(before + net * delta, 0.0, tuning::METER_MAX);
        // Only at the full meter does more coming in mean anything the meter does not show.
        if before >= tuning::METER_MAX && net > 0.0 {
            self.overflow.take(self.clock, OVERFLOW_WINDOW, net * delta);
        }
        self.now.incoming = incoming;
        self.now.decay = decay;
        self.now.decay_rate = decay;
        self.now.incoming_from_herself = from_herself * felt;
        self.now.from_herself = self.from_herself.sum();
        self.now.decay_lately = self.went_out.sum();
    }

    /// What everything round her gives a second, added in the order of its owners, each told what of it reached the meter.
    fn charge(
        &self,
        delta: f64,
        felt: f64,
        her: &HerNow,
        world: &dyn WorldMap,
        owners: &mut [&mut dyn ExcitementSources],
        told: &mut Vec<Told>,
    ) -> f64 {
        let alone = owners
            .iter()
            .position(|owner| owner.holds_her_alone(her.place));
        let mut sum = 0.0;
        for (index, owner) in owners.iter_mut().enumerate() {
            if alone.is_some_and(|alone| alone != index) {
                continue;
            }
            for (source, gives) in owner.sources_at(world, her.place) {
                sum += gives;
                owner.take_what_landed(source, gives * felt * delta, told);
            }
        }
        sum
    }

    fn lull(&mut self, delta: f64, idle: bool, runs: bool, lulls: f64) {
        if self.now.state == BabyState::Asleep {
            return;
        }
        // Too interested in the world to settle, or shaken by a run, it gets neither more nor less sleepy.
        if self.now.excitement < tuning::EXCITEMENT_CALM_THRESHOLD {
            if idle {
                self.now.sleepiness -= SLEEPINESS_DRAIN_IDLE * delta;
            } else if !runs {
                self.now.sleepiness += tuning::SLEEPINESS_GAIN_WALKING * lulls * delta;
            }
        }
        self.now.sleepiness = clampf(self.now.sleepiness, 0.0, tuning::METER_MAX);
    }

    fn change_its_state(&mut self, told: &mut Vec<Told>) {
        self.overflow.forget(self.clock - OVERFLOW_WINDOW);
        if self.now.excitement >= tuning::METER_MAX && self.overflow.sum() >= OVERFLOW_TO_CRY {
            self.turn(BabyState::Crying, told);
            return;
        }
        match self.now.state {
            BabyState::Awake if self.now.sleepiness >= tuning::METER_MAX => {
                self.turn(BabyState::Asleep, told);
                told.push(Told::ReturnBegan);
            }
            BabyState::Asleep if self.now.excitement >= tuning::EXCITEMENT_WAKE_THRESHOLD => {
                self.now.sleepiness = SLEEPINESS_ONCE_WOKEN;
                self.turn(BabyState::Awake, told);
            }
            BabyState::Awake | BabyState::Asleep | BabyState::Crying => {}
        }
    }

    fn turn(&mut self, next: BabyState, told: &mut Vec<Told>) {
        if self.now.state != next {
            self.now.state = next;
            told.push(Told::BabyStateChanged(next));
        }
        self.now.is_asleep = next == BabyState::Asleep;
        self.now.sensitivity = sensitivity(next);
    }

    fn stall(&self, idle: bool, runs: bool) -> &'static str {
        if self.now.state == BabyState::Asleep {
            ""
        } else if self.now.excitement >= tuning::EXCITEMENT_CALM_THRESHOLD {
            "too excited"
        } else if idle {
            "standing still"
        } else if runs {
            "running"
        } else {
            ""
        }
    }

    /// The mark over the stroller.
    pub fn cue(&self) -> BabyCue {
        let excitement = self.now.excitement;
        match self.now.state {
            BabyState::Crying => BabyCue::NearlyCrying,
            BabyState::Asleep if excitement >= tuning::EXCITEMENT_WAKE_THRESHOLD - STIR_MARGIN => {
                BabyCue::Stirring
            }
            BabyState::Asleep => BabyCue::Asleep,
            BabyState::Awake if excitement >= NEARLY_CRYING => BabyCue::NearlyCrying,
            BabyState::Awake if excitement >= tuning::EXCITEMENT_CALM_THRESHOLD => {
                BabyCue::Unsettled
            }
            BabyState::Awake => BabyCue::None,
        }
    }
}

fn sensitivity(state: BabyState) -> f64 {
    if state == BabyState::Asleep {
        SLEEPING_SENSITIVITY
    } else {
        1.0
    }
}

fn is_idle(her: &HerNow, world: &dyn WorldMap) -> bool {
    world.ground_rule().travel().length(her.velocity) < tuning::IDLE_SPEED_THRESHOLD
}

fn decay_rate(idle: bool, runs: bool) -> f64 {
    if idle {
        DECAY_IDLE
    } else if runs {
        DECAY_RUNNING
    } else {
        tuning::EXCITEMENT_DECAY_WALKING
    }
}

#[cfg(test)]
mod tests;
