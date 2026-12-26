//! Carries over `tests/test_rolling_wheels.gd`: which picture of the wheels a vehicle shows for the ground it has
//! covered, the bob read on the same steps, and the number its redraw key carries. What a car of the crowd draws of
//! it is the cars'.

use super::*;
use crate::{Vec2, floats, tuning};

/// The ticks of a second (`physics/common/physics_ticks_per_second` of the old game).
const TICKS: f64 = 30.0;

/// A sector seen from the side, whose wheels show what is inside them.
const EAST: i64 = 0;

/// The slowest creep, a car in a turn, the patrol's pace, and the crowd's slowest and fastest.
fn speeds() -> [f64; 5] {
    [
        4.0,
        tuning::CAR_TURN_SPEED,
        74.0,
        tuning::CAR_SPEED.x(),
        tuning::CAR_SPEED.y(),
    ]
}

/// Which of its pictures the wheel shows after `travelled` px, 0 as it starts.
fn shown(travelled: f64) -> i64 {
    let names = ["wheels", "wheels_1", "wheels_2"];
    let picture = picture("wheels", EAST, travelled);
    names.iter().position(|name| *name == picture).unwrap() as i64
}

/// The ground covered after each tick of ten seconds at `speed`.
fn road(speed: f64) -> Vec<f64> {
    (0..floats::roundi(10.0 * TICKS))
        .map(|tick| tick as f64 * speed / TICKS)
        .collect()
}

/// From one tick to the next a wheel stays or takes the next picture, never the one before or two at once: a spoke is
/// then always nearest to where the one behind it stood, which is what reads as rolling forward.
#[test]
fn the_wheels_roll_forward_at_every_speed() {
    for speed in speeds() {
        let mut previous = 0;
        let mut steps = 0;
        for travelled in road(speed) {
            let now = shown(travelled);
            if now != previous {
                assert_eq!(
                    now,
                    (previous + 1) % PICTURES,
                    "at {speed} px/s, {travelled}"
                );
                steps += 1;
            }
            previous = now;
        }
        assert!(steps >= 3, "at {speed} px/s: {steps} steps");
    }
}

/// No limp: at a steady speed the waits between two steps differ by one tick at the most.
#[test]
fn the_steps_come_evenly() {
    for speed in speeds() {
        let shows: Vec<i64> = road(speed).into_iter().map(shown).collect();
        let stepped: Vec<usize> = (1..shows.len())
            .filter(|at| shows[*at] != shows[at - 1])
            .collect();
        let waits: Vec<usize> = stepped.windows(2).map(|two| two[1] - two[0]).collect();
        let (least, most) = (waits.iter().min().unwrap(), waits.iter().max().unwrap());
        assert!(
            most - least <= 1,
            "at {speed} px/s: {least} to {most} ticks"
        );
    }
}

/// At a steady speed the key moves where the wheels take a step and nowhere else, and the bob with it.
#[test]
fn driving_on_asks_for_one_drawing_a_step() {
    for speed in speeds() {
        for two in road(speed).windows(2) {
            let stepped = shown(two[1]) != shown(two[0]);
            let asked = drawing(two[1], 1.0) != drawing(two[0], 1.0);
            assert_eq!(asked, stepped, "at {speed} px/s, {}", two[1]);
            if !stepped {
                assert_eq!(lift(two[1], 1.0), lift(two[0], 1.0), "at {speed} px/s");
            }
        }
    }
}

/// A caller wraps the ground it has covered at `CYCLE`: wheels, bob and key are there what they were at the start, and
/// the last step before it goes on to the first.
#[test]
fn every_pixel_of_the_cycle_is_the_same_a_cycle_later() {
    for pixel in 0..floats::roundi(CYCLE) {
        let on = pixel as f64 + 0.5;
        let again = on + CYCLE;
        assert_eq!(shown(on), shown(again), "{on}");
        assert_eq!(drawing(on, 1.0), drawing(again, 1.0), "{on}");
        assert!(
            floats::is_equal_approx(lift(on, 1.0), lift(again, 1.0)),
            "{on}"
        );
    }
    assert_eq!(shown(CYCLE - 0.5), PICTURES - 1);
    assert_eq!(shown(0.0), 0);
}

/// Between two steps the key still moves as the bob fades, which is how a car that brakes settles: two heights under
/// one key are never as much as a quarter of a pixel and a half apart.
#[test]
fn a_bob_that_settles_on_one_spot_is_drawn_as_it_settles() {
    let top = wheel_bob::WAVELENGTH * 0.5;
    let mut drawn = lift(top, 1.0);
    let mut key = drawing(top, 1.0);
    let mut furthest: f64 = 0.0;
    let mut drawings = 0;
    for hundredth in (0..=100).rev() {
        let amplitude = f64::from(hundredth) / 100.0;
        if drawing(top, amplitude) != key {
            key = drawing(top, amplitude);
            drawn = lift(top, amplitude);
            drawings += 1;
        }
        furthest = floats::maxf(furthest, (lift(top, amplitude) - drawn).abs());
    }
    assert!(
        drawings > 1 && furthest < 1.5 / SETTLING_STEPS_PER_PX,
        "{drawings}, {furthest}"
    );
    assert_eq!(lift(top, 0.0), 0.0, "and ends on the wheels");
}

/// From the front and from behind nothing of a wheel's inside shows, so those views name one picture all the way
/// round; every other view names each of them.
#[test]
fn only_a_wheel_whose_inside_shows_has_steps() {
    for sector in 0..8 {
        let mut named: Vec<String> = (0..PICTURES)
            .map(|step| picture("wheels", sector, step as f64 * STEP))
            .collect();
        named.sort();
        named.dedup();
        let way = Vec2::from_angle(floats::deg_to_rad(sector as f64 * 45.0));
        let from_an_end = way.x().abs() < 0.1;
        let expected = if from_an_end { 1 } else { PICTURES as usize };
        assert_eq!(named.len(), expected, "sector {sector}");
    }
}
