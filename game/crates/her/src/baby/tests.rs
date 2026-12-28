//! The two meters by their rules, with made-up sources. Carries the rules of `tests/test_meters.gd` and
//! `tests/test_baby_world.gd` that are the baby's own.

use super::*;
use base::{GroundRule, Vec2};
use facts::map::world_map::OpenGround;
use ports::{AllThatLands, Landed, SourceId};
use rows::EventDef;
use std::rc::Rc;

const STEP: f64 = 1.0 / 30.0;
const STREET: GroundForTheBaby = GroundForTheBaby::ORDINARY;
const CALM: GroundForTheBaby = GroundForTheBaby {
    quiets: 2.0,
    lulls: 1.5,
    is_an_alley: false,
};
const ALLEY: GroundForTheBaby = GroundForTheBaby {
    is_an_alley: true,
    ..STREET
};

/// Gives the same a second everywhere and writes down what landed.
#[derive(Default)]
struct Noise {
    gives: Vec<f64>,
    landed: Vec<f64>,
    holds_her: bool,
}

impl ExcitementSources for Noise {
    fn sources(&self) -> Vec<SourceId> {
        (0..self.gives.len() as u32).map(SourceId::Bump).collect()
    }
    fn sources_at(&self, _: &dyn WorldMap, _: Vec2) -> Vec<(SourceId, f64)> {
        self.sources().into_iter().zip(self.gives.clone()).collect()
    }
    fn holds_her_alone(&self, _: Vec2) -> bool {
        self.holds_her
    }
    fn take_what_landed(&mut self, _: SourceId, points: f64, _: &mut Vec<Told>) {
        self.landed.push(points);
    }
    fn expected_impact(
        &self,
        _: SourceId,
        _: &dyn WorldMap,
        _: Vec2,
        _: Option<&AllThatLands>,
    ) -> f64 {
        0.0
    }
    fn landed(&self, _: SourceId) -> Landed {
        Landed::default()
    }
    fn add_what_it_will_give(&self, _: SourceId, _: &dyn WorldMap, _: &HerNow, _: &mut [f64]) {}
    fn will_be_lethal(&self, _: SourceId, _: &dyn WorldMap, _: &HerNow) -> bool {
        false
    }
    fn row_of(&self, _: SourceId) -> Option<Rc<EventDef>> {
        None
    }
}

fn noise(gives: &[f64]) -> Noise {
    Noise {
        gives: gives.to_vec(),
        ..Noise::default()
    }
}

/// She at `speed` px a second across the screen, and as much faster than a walk as `run_excess` says.
fn her(speed: f64, run_excess: f64) -> HerNow {
    HerNow {
        velocity: Vec2::new(speed, 0.0),
        run_excess,
        ..HerNow::standing(Vec2::new(5.0, 5.0), Vec2::new(1.0, 0.0))
    }
}
fn walking() -> HerNow {
    her(tuning::WALK_SPEED, 0.0)
}
fn running() -> HerNow {
    her(tuning::RUN_SPEED, 1.0)
}

struct Rig {
    baby: Baby,
    told: Vec<Told>,
}

impl Rig {
    fn new() -> Self {
        Self {
            baby: Baby::new(0.0, false),
            told: Vec::new(),
        }
    }
    fn at(sleepiness: f64, excitement: f64) -> Self {
        let mut rig = Self::new();
        rig.baby.set_meters(sleepiness, excitement);
        rig
    }
    fn go(
        &mut self,
        seconds: f64,
        her: &HerNow,
        ground: &GroundForTheBaby,
        noise: &mut Noise,
    ) -> BabyNow {
        let world = OpenGround::new(GroundRule::shipped());
        for _ in 0..(seconds / STEP).round() as usize {
            let mut owners: [&mut dyn ExcitementSources; 1] = [noise];
            self.baby
                .step(STEP, her, &world, ground, &mut owners, &mut self.told);
        }
        self.baby.now().clone()
    }
}

#[test]
fn walking_fills_the_sleepiness_faster_on_calm_ground_and_running_never_does() {
    let gained = |her: &HerNow, ground| Rig::at(20.0, 0.0).go(1.0, her, ground, &mut noise(&[]));
    let street = gained(&walking(), &STREET).sleepiness - 20.0;
    assert!((street - tuning::SLEEPINESS_GAIN_WALKING).abs() < 1e-9);
    let calm = gained(&walking(), &CALM).sleepiness - 20.0;
    assert!((calm - street * 1.5).abs() < 1e-9);
    assert_eq!(gained(&running(), &CALM).sleepiness, 20.0);
}

#[test]
fn standing_makes_it_less_sleepy_and_calms_nobody() {
    let now = Rig::at(20.0, 30.0).go(1.0, &her(0.0, 0.0), &CALM, &mut noise(&[]));
    assert!((now.sleepiness - (20.0 - SLEEPINESS_DRAIN_IDLE)).abs() < 1e-9);
    assert_eq!((now.excitement, now.stall), (30.0, "standing still"));
}

/// Standing still is neither a free stop nor the end of a day: it costs more than the same time's walk gains, and less
/// than the same time in a park gives, so that stopping there stays a move.
#[test]
fn standing_still_costs_more_than_walking_gains_and_less_than_a_park_gives() {
    let change = |her: &HerNow, ground: &GroundForTheBaby| {
        Rig::at(20.0, 0.0)
            .go(1.0, her, ground, &mut noise(&[]))
            .sleepiness
            - 20.0
    };
    let zone = tuning::CALM_ZONE_BLOCKS * tuning::CALM_ZONE_BLOCKS;
    let park = GroundForTheBaby {
        lulls: tuning::sleepiness_calm_multiplier(zone),
        ..STREET
    };
    let lost = -change(&her(0.0, 0.0), &STREET);
    let walked = change(&walking(), &STREET);
    let given = change(&walking(), &park);
    assert!(
        lost > walked,
        "standing loses {lost}, walking gains {walked}"
    );
    assert!(lost < given, "standing loses {lost}, a park gives {given}");
}

#[test]
fn an_excited_baby_gets_neither_more_nor_less_sleepy() {
    for her in [walking(), her(0.0, 0.0)] {
        let excited = tuning::EXCITEMENT_CALM_THRESHOLD + 20.0;
        let now = Rig::at(20.0, excited).go(1.0, &her, &STREET, &mut noise(&[]));
        assert_eq!((now.sleepiness, now.stall), (20.0, "too excited"));
    }
}

/// At the threshold itself it is too excited already: what comes in and what goes out are the same here, so it stays there.
#[test]
fn at_the_calm_threshold_itself_it_gets_no_sleepier() {
    let brim = tuning::EXCITEMENT_CALM_THRESHOLD;
    let as_much = &mut noise(&[tuning::EXCITEMENT_DECAY_WALKING]);
    let now = Rig::at(20.0, brim).go(1.0, &walking(), &STREET, as_much);
    assert_eq!((now.excitement, now.sleepiness), (brim, 20.0));
    assert_eq!(now.stall, "too excited");
}

#[test]
fn walking_calms_by_what_the_ground_quiets_and_running_costs() {
    let left = |her: &HerNow, ground| {
        let rig = &mut Rig::at(0.0, 40.0);
        rig.go(STEP, her, ground, &mut noise(&[])).excitement - 40.0
    };
    let walked = -tuning::EXCITEMENT_DECAY_WALKING * STEP;
    assert!((left(&walking(), &STREET) - walked).abs() < 1e-9);
    assert!((left(&walking(), &CALM) - walked * 2.0).abs() < 1e-9);
    let ran = (FROM_RUNNING - DECAY_RUNNING) * STEP;
    assert!((left(&running(), &STREET) - ran).abs() < 1e-9);
    assert!((left(&walking(), &ALLEY) - (walked + FROM_ALLEY * STEP)).abs() < 1e-9);
}

#[test]
fn what_reaches_the_meter_is_told_to_each_source_and_a_sleeping_baby_feels_less() {
    let mut sources = noise(&[10.0, 20.0]);
    let now = Rig::new().go(STEP, &her(0.0, 0.0), &STREET, &mut sources);
    assert_eq!(sources.landed, [10.0 * STEP, 20.0 * STEP]);
    assert!((now.excitement - 30.0 * STEP).abs() < 1e-9);

    let (mut rig, mut sources) = (Rig::new(), noise(&[10.0]));
    rig.baby.fall_asleep(&mut rig.told);
    let now = rig.go(STEP, &her(0.0, 0.0), &STREET, &mut sources);
    assert_eq!(sources.landed, [10.0 * SLEEPING_SENSITIVITY * STEP]);
    assert_eq!(now.excitement, sources.landed[0]);
}

#[test]
fn an_owner_that_holds_her_alone_shuts_out_the_others() {
    let world = OpenGround::new(GroundRule::shipped());
    let (mut street, mut hut) = (noise(&[50.0]), noise(&[3.0]));
    hut.holds_her = true;
    let mut baby = Baby::new(0.0, false);
    let mut owners: [&mut dyn ExcitementSources; 2] = [&mut street, &mut hut];
    let still = her(0.0, 0.0);
    baby.step(STEP, &still, &world, &STREET, &mut owners, &mut Vec::new());
    assert_eq!(baby.now().incoming, 3.0);
    assert!(street.landed.is_empty());
}

#[test]
fn it_falls_asleep_once_full_and_the_way_home_begins() {
    let mut rig = Rig::at(tuning::METER_MAX - 0.01, 0.0);
    let now = rig.go(STEP, &walking(), &STREET, &mut noise(&[]));
    assert!(now.is_asleep && now.sensitivity == SLEEPING_SENSITIVITY);
    let slept = Told::BabyStateChanged(BabyState::Asleep);
    assert_eq!(rig.told, [slept, Told::ReturnBegan]);
    assert_eq!(rig.baby.cue(), BabyCue::Asleep);
}

#[test]
fn a_sleeping_baby_stirs_and_then_wakes_half_as_sleepy() {
    let mut rig = Rig::new();
    rig.baby.fall_asleep(&mut rig.told);
    let wakes = tuning::EXCITEMENT_WAKE_THRESHOLD;
    rig.baby.set_meters(tuning::METER_MAX, wakes - STIR_MARGIN);
    assert_eq!(rig.baby.cue(), BabyCue::Stirring);
    let now = rig.go(1.5, &her(0.0, 0.0), &STREET, &mut noise(&[40.0]));
    assert_eq!(now.state, BabyState::Awake);
    assert_eq!(now.sleepiness, SLEEPINESS_ONCE_WOKEN);
}

#[test]
fn a_full_meter_cries_only_after_so_much_more_within_so_many_seconds() {
    let full = || Rig::at(0.0, tuning::METER_MAX);
    let still = her(0.0, 0.0);
    // 5 points a second come to 9.5 within 3 s, 3 a second never do.
    let mut rig = full();
    let brim = rig.go(1.8, &still, &STREET, &mut noise(&[5.0]));
    assert_eq!(brim.state, BabyState::Awake);
    let cried = rig.go(0.3, &still, &STREET, &mut noise(&[5.0]));
    assert_eq!(cried.state, BabyState::Crying);
    assert_eq!(rig.baby.cue(), BabyCue::NearlyCrying);
    let never = full().go(20.0, &still, &STREET, &mut noise(&[3.0]));
    assert_eq!(never.state, BabyState::Awake);
}

/// What fills the meter is not yet more than it holds: only what comes after counts toward the cry.
#[test]
fn the_step_that_fills_the_meter_does_not_make_it_cry() {
    let mut rig = Rig::at(0.0, tuning::METER_MAX - 1.0);
    let still = her(0.0, 0.0);
    let now = rig.go(STEP, &still, &STREET, &mut noise(&[400.0]));
    assert_eq!(
        (now.excitement, now.state),
        (tuning::METER_MAX, BabyState::Awake)
    );
    let next = rig.go(STEP, &still, &STREET, &mut noise(&[400.0]));
    assert_eq!(next.state, BabyState::Crying);
}

#[test]
fn a_crying_baby_feels_nothing_more() {
    let mut rig = Rig::at(0.0, tuning::METER_MAX);
    rig.go(3.0, &her(0.0, 0.0), &STREET, &mut noise(&[50.0]));
    let mut sources = noise(&[50.0]);
    rig.go(1.0, &walking(), &CALM, &mut sources);
    assert!(sources.landed.is_empty());
}

#[test]
fn what_went_out_is_never_more_than_the_meter_held() {
    let now = Rig::new().go(1.0, &walking(), &STREET, &mut noise(&[1.0]));
    assert_eq!(now.excitement, 0.0);
    assert!((now.decay_lately - 1.0).abs() < 1e-9, "{now:?}");
    let ran = Rig::new().go(1.0, &running(), &STREET, &mut noise(&[]));
    assert!((ran.from_herself - FROM_RUNNING).abs() < 1e-9);
    assert_eq!(ran.incoming_from_herself, FROM_RUNNING);
}

/// The caret over a thing is as high as what it gives and nothing takes out again: what goes out a second, and what she puts
/// on the meter herself.
#[test]
fn what_goes_out_a_second_and_what_she_gives_are_there_for_the_carets() {
    let mut rig = Rig::at(0.0, 50.0);
    let now = rig.go(STEP, &walking(), &CALM, &mut noise(&[]));
    let gone = ports::decay_taken_over(&now, &[0.0, 0.0], 0.5);
    assert!((gone - tuning::EXCITEMENT_DECAY_WALKING * CALM.quiets).abs() < 1e-9);
    // Asleep it feels her own running less, as it does everything.
    rig.baby.fall_asleep(&mut rig.told);
    let ran = rig.go(STEP, &running(), &STREET, &mut noise(&[]));
    assert_eq!(
        ran.incoming_from_herself,
        FROM_RUNNING * SLEEPING_SENSITIVITY
    );
}

#[test]
fn what_it_put_on_the_meter_long_ago_is_forgotten() {
    let mut rig = Rig::new();
    rig.go(1.0, &running(), &STREET, &mut noise(&[]));
    let later = rig.go(LANDED_WINDOW + STEP, &walking(), &STREET, &mut noise(&[]));
    assert_eq!(later.from_herself, 0.0);
}

#[test]
fn the_mark_grows_with_the_excitement() {
    let marks = [0.0, tuning::EXCITEMENT_CALM_THRESHOLD, NEARLY_CRYING];
    let cues = marks.map(|excited| Rig::at(0.0, excited).baby.cue());
    let known = [BabyCue::None, BabyCue::Unsettled, BabyCue::NearlyCrying];
    assert_eq!(cues, known);
}

#[test]
fn a_new_day_begins_awake_and_empty_and_a_frozen_one_feels_nothing() {
    let mut rig = Rig::at(80.0, 80.0);
    rig.baby.fall_asleep(&mut rig.told);
    rig.told.clear();
    rig.baby.reset(&mut rig.told);
    assert_eq!(rig.told, [Told::BabyStateChanged(BabyState::Awake)]);
    let now = rig.baby.now();
    assert_eq!((now.excitement, now.sleepiness), (0.0, 0.0));

    rig.baby = Baby::new(0.0, true);
    let now = rig.go(1.0, &running(), &ALLEY, &mut noise(&[90.0]));
    assert_eq!(now.excitement, 0.0);
}

/// One calm stretch wins the day, and the street alone does not: how long each takes to fill the meter.
#[test]
fn calm_ground_puts_it_to_sleep_well_before_the_street_does() {
    let seconds = |ground: &GroundForTheBaby| {
        let (mut rig, mut steps) = (Rig::new(), 0);
        while !rig.go(1.0, &walking(), ground, &mut noise(&[])).is_asleep {
            steps += 1;
            assert!(steps < 1000);
        }
        steps
    };
    assert!(f64::from(seconds(&CALM)) < f64::from(seconds(&STREET)) * 0.7);
}
