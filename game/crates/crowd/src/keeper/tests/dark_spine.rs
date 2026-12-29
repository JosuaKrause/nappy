//! A main road whose lights are out still carries its traffic (`tests/crowd_rig.gd`): right before left and "nothing
//! enters a box it cannot leave" hold the busiest street together without a light. Asked against the lit road of the
//! same day, on drawn streets.

use super::*;
use base::tuning;

const STEP: f64 = 1.0 / 60.0;
const MAIN: i64 = 5;

/// The mean speed of the cars on the main road and the share of them that stand, sampled twice a second over `steps` of
/// the last day, somebody standing on the sidewalk beside it.
fn traffic(is_powered: bool, steps: u32) -> (f64, f64) {
    let mut street = Street::on_a_main_road(MAIN);
    let beside = CrowdLanes::arterial_sidewalk(&street.map);
    let day = crate::DayOfTheCrowd {
        day: tuning::RUN_LENGTH_DAYS,
        focus: Some(beside),
        is_empty: false,
        is_city_view: false,
        walkers_uniformly: false,
        walkers_by: 1.0,
        cars_by: 1.0,
    };
    street.focus = Some(beside);
    let mut draws = base::Random::new(base::hash::hash_text("dark spine:4242:traffic"));
    street
        .keeper
        .start_day(&mut around!(street), None, &day, &mut draws);
    street.lights.use_power(is_powered);
    let her = HerNow::standing(beside, Vec2::UP);
    let (mut speed, mut stopped, mut samples) = (0.0, 0, 0);
    for step in 0..steps {
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        street.keeper.step(
            &mut around!(street),
            Some(&her),
            STEP,
            &mut orders,
            &mut told,
        );
        if step % 30 != 0 {
            continue;
        }
        let up = street.map.lattice().up();
        for body in &street.keeper.bodies {
            let now = body.now();
            let on_it = matches!(now.id, CrowdId::Car(_))
                && now.runs_up
                && now.place.x() >= up.start_px(MAIN)
                && now.place.x() < up.end_px(MAIN);
            if !on_it {
                continue;
            }
            samples += 1;
            speed += now.speed;
            stopped += i32::from(now.speed < tuning::CAR_STOPPED_SPEED);
        }
    }
    assert!(samples > 0, "there were cars on the main road to sample");
    let samples = f64::from(samples);
    (speed / samples, f64::from(stopped) / samples)
}

fn the_dark_road_keeps_moving(steps: u32) {
    let (lit, dark) = (traffic(true, steps), traffic(false, steps));
    assert!(dark.0 >= lit.0 * 0.8, "about as fast: {dark:?} and {lit:?}");
    assert!(dark.1 < 0.5, "most of it moving: {dark:?}");
}

#[test]
fn a_dark_main_road_keeps_moving() {
    the_dark_road_keeps_moving(900);
}

#[test]
#[ignore = "the large set, asked for by `-- --ignored large`"]
fn large_a_dark_main_road_keeps_moving_over_forty_seconds() {
    the_dark_road_keeps_moving(2400);
}
