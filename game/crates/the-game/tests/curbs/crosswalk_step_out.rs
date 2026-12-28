//! **No step off the curb of a crosswalk is into a car that drives**, while the traffic goes on past her: beside a car
//! setting off, and in front of one that came at full speed. The traffic has its turn only because a car passes her
//! there no faster than it can come to a stand from before she could touch it, and this holds it to that: at a walk and
//! a run, straight across and turned up to 45 degrees toward the car and along with it, from the curb's edge back to the
//! wall, anywhere along the crosswalk, her stroller over the curb or along it. No part of her is met by a front or a
//! side that moves. Replaces `tests/test_crosswalk_step_out.gd`.

use crate::rig::{MAIN_ROAD, is_the_large_set_asked_for, lattice};
use crate::step_out::{ANGLES, Goes, Lights, Met, Step, Way, stepped_out};
use base::floats::{fposmod, lerpf};
use base::tuning;
use std::collections::BTreeSet;

/// Where the car's middle is when she steps, in px short of her: from its braking way off to its tail beside her, which
/// is where a car that is too fast meets her.
const FROM: f64 = 110.0;
const TO: f64 = -45.0;
/// By how many ticks she steps out wherever the car is.
const UNTIL: u32 = 150;
/// How many moments each way of stepping is asked at, in front of the lane beside her.
const MOMENTS: u32 = 3;
const BACKS: [f64; 5] = [1.0, 10.0, 17.0, 24.0, 40.0];

/// Every way the case can be set, with whether the car's lane is the one beside the curb she stands at.
fn ways() -> Vec<(Way, bool)> {
    let lattice = lattice();
    let mut all = Vec::new();
    for vertical in [true, false] {
        let lanes = lattice.streets(vertical).road_lanes();
        for &lane in lanes {
            for curb in [-1.0, 1.0] {
                for comes_fast in [false, true] {
                    let beside = if curb < 0.0 {
                        lanes.iter().min()
                    } else {
                        lanes.iter().max()
                    };
                    let way = Way {
                        vertical,
                        lane,
                        curb,
                        comes_fast,
                        goes: Goes::Before,
                    };
                    all.push((way, beside == Some(&lane)));
                }
            }
        }
    }
    all
}

/// The cases of the sweep, each set apart from the one before in all of it, so that between them they lie everywhere.
fn cases() -> Vec<(Way, Step)> {
    let mut all = Vec::new();
    let mut case = 0_u32;
    for (way, beside) in ways() {
        for pace in [tuning::WALK_SPEED, tuning::RUN_SPEED] {
            for turned in ANGLES {
                for _ in 0..if beside { MOMENTS } else { 1 } {
                    case += 1;
                    let mut step = Step::new(pace, turned);
                    step.back_by = BACKS[case as usize % BACKS.len()];
                    step.along = fposmod(f64::from(case) * 0.382, 1.0);
                    step.faces_the_road = case % 4 < 2;
                    step.once_ahead = lerpf(TO, FROM, fposmod(f64::from(case) * 0.618, 1.0));
                    all.push((way, step));
                }
            }
        }
    }
    all
}

fn in_words(way: Way, step: Step, met: &Met) -> String {
    format!(
        "{way:?} {step:?}: {:.0} px short of her at {:.0} px/s, struck {}, touched at {:.0}",
        met.ahead, met.speed, met.struck, met.touched
    )
}

/// The cases of one share of four, and how often she stepped out close to a car that drives. Without `OLD_SWEEPS=all`
/// the first share alone is asked, a quarter of the cases. **Each four cases in a row give one to each share, at a place
/// in them that moves on**, so that a share has her facing both ways and at every distance behind the curb, which repeat
/// every four and every five cases.
fn sweep(share: usize) {
    if share > 0 && !is_the_large_set_asked_for() {
        return;
    }
    let mut met_a_car = Vec::new();
    let (mut close, mut asked) = (0, 0);
    let mut stands = BTreeSet::new();
    let of_the_share = cases().into_iter().enumerate();
    for (_, (way, step)) in of_the_share.filter(|(number, _)| (number + number / 4) % 4 == share) {
        stands.insert((step.faces_the_road, step.back_by.to_bits()));
        let met = stepped_out(MAIN_ROAD, way, UNTIL, step, Lights::AsTheyAre);
        asked += 1;
        close += u32::from(met.ahead.abs() < 90.0 && met.speed >= tuning::CAR_STRIKE_MIN_SPEED);
        if met.struck || met.touched > 0.0 {
            met_a_car.push(in_words(way, step, &met));
        }
    }
    assert_eq!(
        stands.len(),
        2 * BACKS.len(),
        "she stands turned both ways at every distance behind the curb"
    );
    assert!(
        met_a_car.is_empty(),
        "{} of {asked} steps off the curb meet her:\n{}",
        met_a_car.len(),
        met_a_car.join("\n")
    );
    // The old bound, 100 of all, asked of this share.
    assert!(
        close >= 25,
        "she stepped out close to a car that drives {close} of {asked} times"
    );
}

#[test]
fn no_step_off_the_curb_is_into_a_car_that_drives_first_share() {
    sweep(0);
}

#[test]
fn no_step_off_the_curb_is_into_a_car_that_drives_second_share() {
    sweep(1);
}

#[test]
fn no_step_off_the_curb_is_into_a_car_that_drives_third_share() {
    sweep(2);
}

#[test]
fn no_step_off_the_curb_is_into_a_car_that_drives_fourth_share() {
    sweep(3);
}

/// **She runs off the curb a little toward a car that came fast in the far lane and is still slowing down for her**: it
/// counts the way she comes along the road to meet it, so it is at a stand when they meet. The moments are few, so they
/// are asked closely.
#[test]
fn nor_running_to_meet_a_car_that_still_slows_down() {
    let mut met_a_car = Vec::new();
    for (way, beside) in ways() {
        if !way.comes_fast || beside {
            continue;
        }
        // How far behind the curb and along the crosswalk.
        for (back_by, along) in [(2.0, 0.76), (23.0, 0.2)] {
            for ahead in (76..92).step_by(2) {
                let mut step = Step::new(tuning::RUN_SPEED, 12.0);
                step.back_by = back_by;
                step.along = along;
                step.once_ahead = f64::from(ahead);
                let met = stepped_out(MAIN_ROAD, way, UNTIL, step, Lights::AsTheyAre);
                if met.struck || met.touched > 0.0 {
                    met_a_car.push(in_words(way, step, &met));
                }
            }
        }
    }
    assert!(met_a_car.is_empty(), "{}", met_a_car.join("\n"));
}
