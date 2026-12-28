//! **No step off the curb is into a car that drives at the crosswalk past a junction either**: a car that goes straight
//! over the junction, and one that turns onto her crosswalk out of another street, at the corner it comes to first and
//! at the other. While she is still waited for it holds before the junction, and in the traffic's turn it takes its arc
//! no faster than it can stand from. **A car is made to turn by shutting the junction's other arms**, which is how the
//! game turns one. Replaces `tests/test_crosswalk_step_out_past_a_junction.gd`.

use crate::rig::{MAIN_ROAD, is_the_large_set_asked_for, lattice};
use crate::step_out::{ANGLES, Goes, Lights, Met, Step, Way, stepped_out};
use base::floats::{fposmod, lerpf};
use base::tuning;
use facts::CrowdLanes;
use std::collections::BTreeSet;

const BACKS: [f64; 3] = [1.0, 10.0, 17.0];
/// The street up the screen that is the main road where a car turns onto it.
const THE_MAIN_ROAD_AT_THE_JUNCTION: i64 = 2;

/// Every way a car comes over the junction first: whether its street runs up the screen, which curb of the crosswalk
/// she stands at, whether the traffic has its turn by then or she is still waited for as it comes, and how it goes.
fn ways() -> Vec<Way> {
    let lattice = lattice();
    let mut all = Vec::new();
    for vertical in [true, false] {
        let lane = CrowdLanes::road_lane(lattice.streets(vertical), 1.0);
        for goes in [Goes::Past, Goes::TurnsLow, Goes::TurnsHigh] {
            for curb in [-1.0, 1.0] {
                for comes_fast in [false, true] {
                    all.push(Way {
                        vertical,
                        lane,
                        curb,
                        comes_fast,
                        goes,
                    });
                }
            }
        }
    }
    all
}

fn in_words(way: Way, step: Step, after: u32, met: &Met) -> String {
    format!(
        "{way:?} {after} ticks in {step:?}: at {:.0} px/s, struck {}, touched at {:.0}",
        met.speed, met.struck, met.touched
    )
}

/// The sweep over the ways whose car comes up the screen's `vertical` street. Without `OLD_SWEEPS=all` one case of each
/// three in a row is asked, at a place in them that moves on, so that she stands at every distance behind the curb, which
/// repeats every three cases.
fn sweep(vertical: bool) {
    let each = if is_the_large_set_asked_for() { 1 } else { 3 };
    let mut met_a_car = Vec::new();
    let (mut case, mut close, mut asked) = (0_u32, 0, 0);
    let (mut turning, mut turned_to_her) = (0, 0);
    let mut stands = BTreeSet::new();
    for way in ways() {
        for pace in [tuning::WALK_SPEED, tuning::RUN_SPEED] {
            for turned in ANGLES {
                case += 1;
                if way.vertical != vertical || (case + case / each) % each != 0 {
                    continue;
                }
                let mut step = Step::new(pace, turned);
                step.back_by = BACKS[case as usize % BACKS.len()];
                step.along = fposmod(f64::from(case) * 0.382, 1.0);
                step.faces_the_road = case % 4 < 2;
                stands.insert((step.faces_the_road, step.back_by.to_bits()));
                let after = lerpf(8.0, 120.0, fposmod(f64::from(case) * 0.618, 1.0)).round() as u32;
                let met = stepped_out(MAIN_ROAD, way, after, step, Lights::AsTheyAre);
                asked += 1;
                turning += u32::from(way.goes != Goes::Past);
                turned_to_her += u32::from(met.turned_to_her);
                close += u32::from(met.speed >= tuning::CAR_STRIKE_MIN_SPEED);
                if met.struck || met.touched > 0.0 {
                    met_a_car.push(in_words(way, step, after, &met));
                }
            }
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
    // A case that shut the wrong arms would pass with its car gone another way.
    // Not every case runs long enough for the car to come to where it takes its turn.
    assert!(
        turned_to_her * 4 >= turning * 3,
        "a car that turns took its turn toward her in {turned_to_her} of {turning} cases"
    );
    // The old bound, 100 of all, asked of this half, and of the share of it that is asked.
    assert!(
        close >= 50 / each,
        "she stepped out with it driving {close} of {asked} times"
    );
}

#[test]
fn no_step_is_into_a_car_that_came_over_the_junction_up_the_screen() {
    sweep(true);
}

#[test]
fn no_step_is_into_a_car_that_came_over_the_junction_across_it() {
    sweep(false);
}

/// **The green of a side street is the green she crosses the main road on**, so a car that turns onto the main road on
/// it meets her on no step off the curb either.
#[test]
fn no_step_is_into_a_car_that_turns_onto_the_main_road() {
    let mut met_a_car = Vec::new();
    let (mut case, mut close) = (0_u32, 0);
    for way in ways() {
        if way.vertical || way.goes == Goes::Past || way.comes_fast {
            continue;
        }
        for turned in ANGLES {
            for running in [false, true] {
                case += 1;
                let pace = if running {
                    tuning::RUN_SPEED
                } else {
                    tuning::WALK_SPEED
                };
                let mut step = Step::new(pace, turned);
                step.back_by = BACKS[case as usize % BACKS.len()];
                step.along = fposmod(f64::from(case) * 0.382, 1.0);
                let after = lerpf(10.0, 80.0, fposmod(f64::from(case) * 0.618, 1.0)).round() as u32;
                let met = stepped_out(
                    THE_MAIN_ROAD_AT_THE_JUNCTION,
                    way,
                    after,
                    step,
                    Lights::TheSideStreetsGreen,
                );
                close += u32::from(met.speed >= tuning::CAR_STRIKE_MIN_SPEED);
                if met.struck || met.touched > 0.0 {
                    met_a_car.push(in_words(way, step, after, &met));
                }
            }
        }
    }
    assert!(met_a_car.is_empty(), "{}", met_a_car.join("\n"));
    assert!(
        close >= 25,
        "she stepped out with it driving {close} of {case} times"
    );
}
