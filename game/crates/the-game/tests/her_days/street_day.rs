//! The two halves of the day's pitch by the meter alone: the street cannot finish a day and one calm stretch can, on
//! the friendliest day there is, with nobody out and nothing making a sound. Carries the day rules of
//! `test_meters.gd`, whose world was a fake: here the ground is a real city's, asked as the root asks it.

use crate::rig;
use base::{BabyState, Cell, Vec2, tuning};
use facts::CityNow;
use her::Baby;
use ports::{ExcitementSources, GroundForTheBaby, HerNow};

const CITY: i64 = 4242;
const STEP: f64 = 1.0 / 15.0;
/// How long the walk out to a park is taken to be, in seconds, as the old suite's.
const WALK_OUT: f64 = 45.0;

/// `seconds` of her walking at `place` with nothing to hear; the baby after them.
fn walk(baby: &mut Baby, city: CityNow<'_>, place: Vec2, seconds: f64) {
    let mut her = HerNow::standing(place, Vec2::RIGHT);
    her.velocity = Vec2::new(tuning::WALK_SPEED, 0.0);
    let ground = GroundForTheBaby::of_the_city(city, place, false);
    let mut told = Vec::new();
    for _ in 0..(seconds / STEP).round() as u32 {
        let nobody: &mut [&mut dyn ExcitementSources] = &mut [];
        baby.step(STEP, &her, &city, &ground, nobody, &mut told);
    }
}

/// The sidewalk before her door, the plainest ground there is.
fn her_sidewalk(city: CityNow<'_>) -> Vec2 {
    city.map.doorstep_world_position()
}

/// The guarantee has to be arithmetic and no hope about how loud the streets are: a quiet back street never freezes
/// the meter, so nothing else stops a player who walks in circles all day.
#[test]
fn a_day_is_not_won_on_the_street_alone() {
    for day in 1..=tuning::RUN_LENGTH_DAYS {
        let whole_day = tuning::SLEEPINESS_GAIN_WALKING * tuning::day_length(day);
        assert!(whole_day < tuning::METER_MAX, "day {day}: {whole_day}");
        assert!(
            whole_day > tuning::METER_MAX * 0.5,
            "day {day} still makes progress: {whole_day}"
        );
    }
    let made = rig::made();
    let city = rig::city(CITY, &made);
    let mut baby = Baby::new(0.0, false);
    walk(
        &mut baby,
        city.now(),
        her_sidewalk(city.now()),
        tuning::day_length(1),
    );
    assert_eq!(baby.now().state, BabyState::Awake);
    assert!(
        baby.now().sleepiness < tuning::METER_MAX,
        "{}",
        baby.now().sleepiness
    );
    assert!(
        baby.now().sleepiness > tuning::METER_MAX * 0.5,
        "{}",
        baby.now().sleepiness
    );
}

/// Calm ground finishes a day comfortably and not barely, measured against the shortest day: from any calm area of
/// the city, after a walk out, she sleeps with a quarter of the day left for the way home.
#[test]
fn one_calm_stretch_wins_a_day() {
    let stretch = tuning::METER_MAX / tuning::sleepiness_gain_calm(1.0);
    let short_day = tuning::day_length(tuning::RUN_LENGTH_DAYS);
    assert!(
        stretch < short_day * 0.6,
        "a calm stretch takes {stretch} s of {short_day}"
    );

    let made = rig::made();
    let play = rig::begin(CITY, rig::run(2, 1), "", &made);
    let city = play.city().now();
    let blocks: Vec<Cell> = city.today.calm_blocks_now().to_vec();
    let spots: Vec<Vec2> = blocks
        .iter()
        .filter_map(|&block| rig::calm_spot(city, block))
        .collect();
    assert!(spots.len() > 1, "the city has calm areas");
    for spot in spots {
        let mut baby = Baby::new(0.0, false);
        walk(&mut baby, city, her_sidewalk(city), WALK_OUT);
        let mut elapsed = WALK_OUT;
        while baby.now().state != BabyState::Asleep && elapsed < short_day {
            walk(&mut baby, city, spot, 1.0);
            elapsed += 1.0;
        }
        assert_eq!(baby.now().state, BabyState::Asleep, "at {spot:?}");
        assert!(
            elapsed < short_day * 0.75,
            "she sleeps after {elapsed} s at {spot:?}"
        );
    }
}
